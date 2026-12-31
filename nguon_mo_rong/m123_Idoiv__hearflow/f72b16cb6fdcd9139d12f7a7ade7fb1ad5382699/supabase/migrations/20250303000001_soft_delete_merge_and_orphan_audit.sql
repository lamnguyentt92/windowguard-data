-- ============================================================================
-- Migration: Soft-delete for merge_insights + Audit logging for orphan deletion
-- ============================================================================
-- R3: merge_insights now soft-deletes source insight (status='merged')
--     instead of hard deleting. Adds merged_into_id column for merge tracking.
-- R2: update_all_insight_metrics and update_insight_metrics_batch now archive
--     orphan insights (status='archived') instead of hard deleting, and log
--     the action to worker_audit_log.
-- ============================================================================


-- ============================================================================
-- PART 1: Schema changes (R3)
-- ============================================================================

-- 1a. Add merged_into_id column for tracking merge chains
ALTER TABLE insights
  ADD COLUMN IF NOT EXISTS merged_into_id UUID REFERENCES insights(id) ON DELETE SET NULL;

COMMENT ON COLUMN insights.merged_into_id IS
  'For merged insights: the target insight this was merged into. '
  'SET NULL if the target is later deleted. Non-null only when status = merged.';

-- 1b. Index for querying merge chains and finding merged insights
CREATE INDEX IF NOT EXISTS idx_insights_merged_into
  ON insights(merged_into_id)
  WHERE merged_into_id IS NOT NULL;

-- 1c. Update status CHECK constraint to include 'merged'
ALTER TABLE insights
  DROP CONSTRAINT IF EXISTS valid_status;

ALTER TABLE insights
  ADD CONSTRAINT valid_status
  CHECK (status IN ('active', 'archived', 'merged'));


-- ============================================================================
-- PART 2: Rewrite merge_insights (R3 — soft delete instead of hard delete)
-- ============================================================================
-- Changes:
--   - DELETE FROM insights → UPDATE insights SET status = 'merged', merged_into_id = ...
--   - Source insight remains in DB for audit trail and undo capability
--   - insight_dedup_log.merged_insight_id FK reference is preserved (no cascade)
-- ============================================================================

CREATE OR REPLACE FUNCTION merge_insights(
  p_company_id uuid,
  p_source_insight_id uuid,
  p_target_insight_id uuid
)
RETURNS void
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_source_company_id uuid;
  v_target_company_id uuid;
  v_lock_key bigint;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  -- ADVISORY LOCK STRATEGY:
  -- Uses pg_advisory_xact_lock (transaction-scoped) to prevent concurrent merges of the same insight pair.
  --
  -- Why advisory locks:
  -- - Row-level locks (SELECT FOR UPDATE) would deadlock when two tasks try to merge A->B and B->A
  -- - Advisory locks with deterministic key ordering prevent deadlocks
  --
  -- Lock key derivation:
  -- - Uses LEAST/GREATEST to ensure same key regardless of merge direction (A->B same as B->A)
  -- - hashtext() converts the concatenated UUIDs to a bigint for pg_advisory_xact_lock
  --
  -- Lock contention behavior:
  -- - If lock cannot be acquired immediately, the function blocks until the lock is available
  -- - Lock is automatically released when the transaction commits or rolls back
  -- - Typical lock hold time: <100ms (evidence update + soft-delete + metrics update)
  --
  -- Monitoring lock contention:
  -- - SELECT * FROM pg_stat_activity WHERE wait_event_type = 'Lock' AND wait_event = 'advisory';
  v_lock_key := hashtext(
    LEAST(p_source_insight_id::text, p_target_insight_id::text) ||
    GREATEST(p_source_insight_id::text, p_target_insight_id::text)
  );
  PERFORM pg_advisory_xact_lock(v_lock_key);

  SELECT company_id INTO v_source_company_id FROM insights WHERE id = p_source_insight_id;
  SELECT company_id INTO v_target_company_id FROM insights WHERE id = p_target_insight_id;

  IF v_source_company_id IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_insight_id;
  END IF;
  IF v_target_company_id IS NULL THEN
    RAISE EXCEPTION 'Target insight not found: %', p_target_insight_id;
  END IF;
  IF v_source_company_id != p_company_id OR v_target_company_id != p_company_id THEN
    RAISE EXCEPTION 'Insight company mismatch';
  END IF;

  -- Reassign all evidence from source to target
  UPDATE evidence
  SET insight_id = p_target_insight_id, updated_at = now()
  WHERE insight_id = p_source_insight_id AND company_id = p_company_id;

  -- SOFT DELETE: Mark source as merged instead of hard deleting.
  -- The source insight row is preserved for audit trail and undo capability.
  -- insight_dedup_log.merged_insight_id FK reference remains intact.
  UPDATE insights
  SET status = 'merged',
      merged_into_id = p_target_insight_id,
      pending_dedup = false,
      updated_at = now()
  WHERE id = p_source_insight_id AND company_id = p_company_id;

  -- Update target insight metrics (evidence counts, frequency_score, etc.)
  PERFORM update_insight_metrics(p_target_insight_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION merge_insights(uuid, uuid, uuid) IS
  'Merge source insight into target: reassigns evidence and soft-deletes source '
  'by setting status=merged and merged_into_id. Uses advisory locks with '
  'LEAST/GREATEST key ordering for deadlock prevention. Requires worker context.';


-- ============================================================================
-- PART 3: Rewrite update_insight_metrics_batch (R2 — orphan archival + audit)
-- ============================================================================
-- Changes:
--   - DELETE orphan insights → UPDATE SET status = 'archived'
--   - After archiving, log to worker_audit_log with archived insight IDs
--   - Return type unchanged: (updated_count, deleted_count) for backward compat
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
  v_archived integer;
  v_archived_ids uuid[];
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- Archive orphan insights instead of hard deleting.
  -- Only targets 'active' insights — already-archived or merged insights are left alone.
  WITH archived_insights AS (
    UPDATE insights i
    SET status = 'archived',
        updated_at = now()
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
  SELECT COUNT(*)::integer, array_agg(id)
  INTO v_archived, v_archived_ids
  FROM archived_insights;

  -- Audit log: record archived orphans for traceability
  IF v_archived > 0 AND v_archived_ids IS NOT NULL THEN
    INSERT INTO worker_audit_log (company_id, worker_id, operation, table_name, metadata)
    VALUES (
      p_company_id,
      'system:metrics_batch',
      'delete',
      'insights',
      jsonb_build_object(
        'action', 'orphan_archive',
        'archived_count', v_archived,
        'insight_ids', to_jsonb(v_archived_ids),
        'reason', 'Active insight with zero evidence archived during batch metrics update'
      )
    );
  END IF;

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
  SELECT COUNT(*)::integer INTO v_updated FROM updated_insights;

  -- Return archived count as deleted_count for backward compatibility
  RETURN QUERY SELECT v_updated, v_archived;
END;
$$;

COMMENT ON FUNCTION update_insight_metrics_batch(uuid[], uuid) IS
  'Batch updates metrics for specific insights. Archives orphan insights '
  '(zero evidence) instead of deleting, with audit trail in worker_audit_log. '
  'Uses compute_frequency_score() for formula centralization. '
  'Returns (updated_count, archived_count as deleted_count for backward compat).';


-- ============================================================================
-- PART 4: Rewrite update_all_insight_metrics (R2 — orphan archival + audit)
-- ============================================================================
-- Same changes as PART 3 but for the company-wide version.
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
  v_archived integer;
  v_archived_ids uuid[];
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- Archive orphan insights instead of hard deleting.
  -- Only targets 'active' insights — already-archived or merged insights are left alone.
  WITH archived_insights AS (
    UPDATE insights i
    SET status = 'archived',
        updated_at = now()
    WHERE i.company_id = p_company_id
      AND i.status = 'active'
      AND NOT EXISTS (
        SELECT 1 FROM evidence e
        WHERE e.insight_id = i.id
          AND e.company_id = p_company_id
      )
    RETURNING id
  )
  SELECT COUNT(*)::integer, array_agg(id)
  INTO v_archived, v_archived_ids
  FROM archived_insights;

  -- Audit log: record archived orphans for traceability
  IF v_archived > 0 AND v_archived_ids IS NOT NULL THEN
    INSERT INTO worker_audit_log (company_id, worker_id, operation, table_name, metadata)
    VALUES (
      p_company_id,
      'system:metrics_all',
      'delete',
      'insights',
      jsonb_build_object(
        'action', 'orphan_archive',
        'archived_count', v_archived,
        'insight_ids', to_jsonb(v_archived_ids),
        'reason', 'Active insight with zero evidence archived during full metrics update'
      )
    );
  END IF;

  -- Update metrics for all insights with evidence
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
  SELECT COUNT(*)::integer INTO v_updated FROM updated_insights;

  -- Return archived count as deleted_count for backward compatibility
  RETURN QUERY SELECT v_updated, v_archived;
END;
$$;

ALTER FUNCTION update_all_insight_metrics(uuid)
  SET statement_timeout = '30s';

COMMENT ON FUNCTION update_all_insight_metrics(uuid) IS
  'Company-wide metrics update. Archives orphan insights (zero evidence) '
  'instead of deleting, with audit trail in worker_audit_log. '
  'Uses compute_frequency_score() for formula centralization.';
