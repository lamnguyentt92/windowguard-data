-- ============================================================================
-- Migration: Fix frequency_score computation & orphan insight prevention
-- ============================================================================
-- Addresses two bugs visible on disconnect/reconnect:
--
-- 1. frequency_score never updated by batch metrics functions
--    - update_insight_metrics, update_insight_metrics_batch, update_all_insight_metrics
--      all update evidence_count/call_count/account_count but NOT frequency_score.
--    - The only thing that computes frequency_score is the per-row trigger
--      (update_insight_frequency), which is disabled during batch operations.
--    - Result: new insights always have frequency_score = 0.
--
-- 2. Orphan insights (0 evidence) persist visibly on dashboard
--    - When Google Sheets / Tally integrations are disconnected, evidence is
--      explicitly deleted but insight rows survive with evidence_count = 0.
--    - These are still visible (pending_dedup = false) and show "0 frequency".
-- ============================================================================


-- ============================================================================
-- 1. Fix update_insight_metrics (single insight)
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

  -- Validate worker context is set (required for security)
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
    -- Compute frequency_score from updated component fields
    frequency_score = (
      (SELECT COUNT(*) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id) * 1.0 +
      (SELECT COUNT(DISTINCT call_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id) * 2.0 +
      (SELECT COUNT(DISTINCT crm_account_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND crm_account_id IS NOT NULL) * 3.0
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
  'Updates insight metrics (including frequency_score) from associated evidence. '
  'Uses first() for embedding since pgvector lacks AVG.';


-- ============================================================================
-- 2. Fix update_insight_metrics_batch (batch by ID array)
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
  -- Security: Validate worker context
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- Delete insights that have no evidence (orphaned after reassignment)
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

  -- Update metrics for insights that still have evidence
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
      -- Compute frequency_score from updated component fields
      frequency_score = (
        im.evidence_count * 1.0 +
        im.call_count * 2.0 +
        im.account_count * 3.0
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
  'Batch updates metrics (including frequency_score) for specific insights by ID array. '
  'Used after clustering to update only affected insights rather than all insights in a company. '
  'Validates worker context for security. Returns (updated_count, deleted_count).';


-- ============================================================================
-- 3. Fix update_all_insight_metrics (company-wide)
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
      -- Compute frequency_score from updated component fields
      frequency_score = (
        im.evidence_count * 1.0 +
        im.call_count * 2.0 +
        im.account_count * 3.0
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
  'Batch updates metrics (including frequency_score) for all insights in a company. '
  'Uses first() for embedding since pgvector lacks AVG.';

-- Restore statement timeout
ALTER FUNCTION update_all_insight_metrics(uuid)
  SET statement_timeout = '30s';


-- ============================================================================
-- 4. Backfill frequency_score for existing insights
-- ============================================================================
-- All existing insights likely have frequency_score = 0 due to the bug.
-- Recompute from the evidence_count/call_count/account_count already on the rows.
-- ============================================================================

UPDATE insights
SET frequency_score = (
  COALESCE(evidence_count, 0) * 1.0 +
  COALESCE(call_count, 0) * 2.0 +
  COALESCE(account_count, 0) * 3.0
)
WHERE status = 'active'
  AND frequency_score = 0
  AND evidence_count > 0;


-- ============================================================================
-- 5. Clean up orphan insights (0 evidence, already visible)
-- ============================================================================
-- Remove insights with no evidence that have already been made visible
-- (pending_dedup = false). These are orphans from evidence deletion during
-- integration disconnect.
-- ============================================================================

DELETE FROM insights
WHERE status = 'active'
  AND pending_dedup = false
  AND evidence_count = 0
  AND NOT EXISTS (
    SELECT 1 FROM evidence e
    WHERE e.insight_id = insights.id
  );
