-- ============================================================================
-- Migration: Centralise frequency_score formula into a helper function
-- ============================================================================
-- The same formula (evidence * 1.0 + calls * 2.0 + accounts * 3.0) is
-- duplicated across:
--   • update_insight_frequency  (per-row trigger)
--   • update_insight_metrics     (single insight batch)
--   • update_insight_metrics_batch (batch by ID array)
--   • update_all_insight_metrics   (company-wide batch)
--
-- This centralises it so weight changes are made in one place.
-- ============================================================================

-- Helper: compute frequency_score from raw counts
CREATE OR REPLACE FUNCTION compute_frequency_score(
  p_evidence_count BIGINT,
  p_call_count     BIGINT,
  p_account_count  BIGINT
)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
AS $$
  SELECT p_evidence_count * 1.0
       + p_call_count     * 2.0
       + p_account_count  * 3.0;
$$;

COMMENT ON FUNCTION compute_frequency_score(BIGINT, BIGINT, BIGINT) IS
  'Single source of truth for the frequency_score weighting formula. '
  'Used by both the per-row trigger (update_insight_frequency) and the '
  'batch functions (update_insight_metrics, update_insight_metrics_batch, '
  'update_all_insight_metrics).';


-- ============================================================================
-- 1. Rewrite update_insight_frequency trigger to use helper
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_frequency()
RETURNS TRIGGER
SET search_path = public
AS $$
DECLARE
  v_insight_id uuid;
  v_company_id uuid;
BEGIN
  -- Debounce: skip when batch operations handle metrics externally
  IF current_setting('app.skip_evidence_trigger', true) = 'true' THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  IF TG_OP = 'DELETE' THEN
    v_insight_id := OLD.insight_id;
    v_company_id := OLD.company_id;
  ELSE
    v_insight_id := NEW.insight_id;
    v_company_id := NEW.company_id;
  END IF;

  IF v_insight_id IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  WITH metrics AS (
    SELECT
      COUNT(*) as evidence_cnt,
      COUNT(DISTINCT call_id) as call_cnt,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) as account_cnt,
      MAX(created_at) as last_seen
    FROM evidence
    WHERE insight_id = v_insight_id AND company_id = v_company_id
  )
  UPDATE insights SET
    evidence_count = (SELECT evidence_cnt FROM metrics),
    call_count = (SELECT call_cnt FROM metrics),
    account_count = (SELECT account_cnt FROM metrics),
    frequency_score = compute_frequency_score(
      (SELECT evidence_cnt FROM metrics),
      (SELECT call_cnt FROM metrics),
      (SELECT account_cnt FROM metrics)
    ),
    last_seen_at = COALESCE((SELECT last_seen FROM metrics), last_seen_at),
    updated_at = NOW()
  WHERE id = v_insight_id;

  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ============================================================================
-- 2. Rewrite update_insight_metrics (single insight) to use helper
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_metrics(insight_uuid UUID)
RETURNS void
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_insight_company_id UUID;
  v_worker_context TEXT;
  v_last_seen TIMESTAMPTZ;
BEGIN
  SELECT company_id INTO v_insight_company_id FROM insights WHERE id = insight_uuid;
  
  IF v_insight_company_id IS NULL THEN
    RAISE EXCEPTION 'Insight not found: %', insight_uuid;
  END IF;

  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != v_insight_company_id THEN
    RAISE EXCEPTION 'Access denied: Insight belongs to different company';
  END IF;

  SELECT MAX(created_at) INTO v_last_seen 
  FROM evidence 
  WHERE insight_id = insight_uuid AND company_id = v_insight_company_id;

  UPDATE insights
  SET
    evidence_count = (SELECT COUNT(*) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
    call_count = (SELECT COUNT(DISTINCT call_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
    account_count = (SELECT COUNT(DISTINCT crm_account_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND crm_account_id IS NOT NULL),
    total_arr = COALESCE((SELECT SUM(account_arr) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id), 0),
    frequency_score = compute_frequency_score(
      (SELECT COUNT(*) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
      (SELECT COUNT(DISTINCT call_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
      (SELECT COUNT(DISTINCT crm_account_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND crm_account_id IS NOT NULL)
    ),
    embedding = COALESCE(
      (SELECT first(embedding) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND embedding IS NOT NULL),
      embedding
    ),
    last_seen_at = COALESCE(v_last_seen, last_seen_at, now()),
    updated_at = now()
  WHERE id = insight_uuid;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_insight_metrics(UUID) IS
  'Updates insight metrics (including frequency_score via compute_frequency_score) '
  'from associated evidence. Uses first() for embedding since pgvector lacks AVG.';


-- ============================================================================
-- 3. Rewrite update_insight_metrics_batch to use helper
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_metrics_batch(
  p_insight_ids uuid[],
  p_company_id uuid
)
RETURNS TABLE(updated_count integer, deleted_count integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_updated integer;
  v_deleted integer;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  WITH deleted_insights AS (
    DELETE FROM insights i
    WHERE i.id = ANY(p_insight_ids)
      AND i.company_id = p_company_id
      AND i.status = 'active'
      AND NOT EXISTS (
        SELECT 1 FROM evidence e
        WHERE e.insight_id = i.id
          AND e.company_id = p_company_id
      )
    RETURNING id
  )
  SELECT COUNT(*) INTO v_deleted FROM deleted_insights;

  WITH insight_metrics AS (
    SELECT
      e.insight_id,
      COUNT(*) as evidence_count,
      COUNT(DISTINCT e.call_id) as call_count,
      COUNT(DISTINCT e.crm_account_id) FILTER (WHERE e.crm_account_id IS NOT NULL) as account_count,
      COALESCE(SUM(e.account_arr), 0) as total_arr,
      first(e.embedding) as representative_embedding,
      MAX(e.created_at) as last_seen
    FROM evidence e
    WHERE e.company_id = p_company_id
      AND e.insight_id = ANY(p_insight_ids)
    GROUP BY e.insight_id
  ),
  updated_insights AS (
    UPDATE insights i
    SET
      evidence_count = im.evidence_count,
      call_count = im.call_count,
      account_count = im.account_count,
      total_arr = im.total_arr,
      frequency_score = compute_frequency_score(
        im.evidence_count,
        im.call_count,
        im.account_count
      ),
      embedding = COALESCE(im.representative_embedding, i.embedding),
      last_seen_at = im.last_seen,
      updated_at = now()
    FROM insight_metrics im
    WHERE i.id = im.insight_id
      AND i.company_id = p_company_id
    RETURNING i.id
  )
  SELECT COUNT(*) INTO v_updated FROM updated_insights;

  RETURN QUERY SELECT v_updated, v_deleted;
END;
$$;

COMMENT ON FUNCTION update_insight_metrics_batch(uuid[], uuid) IS
  'Batch updates metrics (including frequency_score via compute_frequency_score) '
  'for specific insights by ID array. Validates worker context for security. '
  'Returns (updated_count, deleted_count).';


-- ============================================================================
-- 4. Rewrite update_all_insight_metrics to use helper
-- ============================================================================

CREATE OR REPLACE FUNCTION update_all_insight_metrics(p_company_id uuid)
RETURNS TABLE(updated_count integer, deleted_count integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_updated integer;
  v_deleted integer;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  WITH deleted_insights AS (
    DELETE FROM insights i
    WHERE i.company_id = p_company_id
      AND i.status = 'active'
      AND NOT EXISTS (
        SELECT 1 FROM evidence e
        WHERE e.insight_id = i.id
          AND e.company_id = p_company_id
      )
    RETURNING id
  )
  SELECT COUNT(*) INTO v_deleted FROM deleted_insights;

  WITH insight_metrics AS (
    SELECT
      insight_id,
      COUNT(*) as evidence_count,
      COUNT(DISTINCT call_id) as call_count,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) as account_count,
      COALESCE(SUM(account_arr), 0) as total_arr,
      first(embedding) as representative_embedding,
      MAX(created_at) as last_seen
    FROM evidence
    WHERE company_id = p_company_id
      AND insight_id IS NOT NULL
    GROUP BY insight_id
  ),
  updated_insights AS (
    UPDATE insights i
    SET
      evidence_count = im.evidence_count,
      call_count = im.call_count,
      account_count = im.account_count,
      total_arr = im.total_arr,
      frequency_score = compute_frequency_score(
        im.evidence_count,
        im.call_count,
        im.account_count
      ),
      embedding = COALESCE(im.representative_embedding, i.embedding),
      last_seen_at = im.last_seen,
      updated_at = now()
    FROM insight_metrics im
    WHERE i.id = im.insight_id
      AND i.company_id = p_company_id
    RETURNING i.id
  )
  SELECT COUNT(*) INTO v_updated FROM updated_insights;

  RETURN QUERY SELECT v_updated, v_deleted;
END;
$$;

COMMENT ON FUNCTION update_all_insight_metrics(uuid) IS
  'Batch updates metrics (including frequency_score via compute_frequency_score) '
  'for all insights in a company. Uses first() for embedding since pgvector lacks AVG.';

ALTER FUNCTION update_all_insight_metrics(uuid)
  SET statement_timeout = '30s';
