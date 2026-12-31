-- ============================================================================
-- Migration: dedup_log_merge_origin
-- Purpose: Add merge_origin column to insight_dedup_log, backfill existing
--          rows as 'first_pass', and extend merge_insights() to accept and
--          record the origin.
-- ============================================================================

-- Step 1: Add column (nullable first so backfill can run)
ALTER TABLE insight_dedup_log
  ADD COLUMN merge_origin text;

-- Step 2: Backfill — all rows before shadow mode are first_pass
UPDATE insight_dedup_log SET merge_origin = 'first_pass' WHERE merge_origin IS NULL;

-- Step 3: Enforce NOT NULL + DEFAULT + CHECK constraint
ALTER TABLE insight_dedup_log
  ALTER COLUMN merge_origin SET NOT NULL,
  ALTER COLUMN merge_origin SET DEFAULT 'first_pass',
  ADD CONSTRAINT insight_dedup_log_merge_origin_check
    CHECK (merge_origin IN ('first_pass', 'second_pass', 'user_merge', 'continuation'));

COMMENT ON COLUMN insight_dedup_log.merge_origin IS
  'Which code path produced this merge. Enables Phase 2 evidence gate (zero second_pass merges for 14 days).';

-- Step 4: Extend merge_insights() to accept p_merge_origin and log to
--         insight_dedup_log. Preserves all existing logic verbatim from
--         20250303000001_soft_delete_merge_and_orphan_audit.sql.
--
-- No parameter defaults on this 5-arg overload. The original 3-arg
-- `merge_insights(uuid, uuid, uuid)` from 20250101000007_functions.sql is
-- kept for legacy callers (`insightClusterRepository.merge`,
-- `merge_insights_smart`, old pgTAP tests). If this 5-arg version had
-- defaults, `merge_insights(uuid, uuid, uuid)` would match BOTH overloads
-- and raise `function ... is not unique` — silently breaking every legacy
-- caller. Callers of this 5-arg form (`mergeEngine.invokeMergeInsights`,
-- the dedup_log_merge_origin pgTAP) already pass all five positional args.
CREATE OR REPLACE FUNCTION merge_insights(
  p_target_id uuid,
  p_source_id uuid,
  p_company_id uuid,
  p_signals jsonb,
  p_merge_origin text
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
    LEAST(p_source_id::text, p_target_id::text) ||
    GREATEST(p_source_id::text, p_target_id::text)
  );
  PERFORM pg_advisory_xact_lock(v_lock_key);

  SELECT company_id INTO v_source_company_id FROM insights WHERE id = p_source_id;
  SELECT company_id INTO v_target_company_id FROM insights WHERE id = p_target_id;

  IF v_source_company_id IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_id;
  END IF;
  IF v_target_company_id IS NULL THEN
    RAISE EXCEPTION 'Target insight not found: %', p_target_id;
  END IF;
  IF v_source_company_id != p_company_id OR v_target_company_id != p_company_id THEN
    RAISE EXCEPTION 'Insight company mismatch';
  END IF;

  -- Reassign all evidence from source to target
  UPDATE evidence
  SET insight_id = p_target_id, updated_at = now()
  WHERE insight_id = p_source_id AND company_id = p_company_id;

  -- SOFT DELETE: Mark source as merged instead of hard deleting.
  -- The source insight row is preserved for audit trail and undo capability.
  -- insight_dedup_log.merged_insight_id FK reference remains intact.
  UPDATE insights
  SET status = 'merged',
      merged_into_id = p_target_id,
      pending_dedup = false,
      updated_at = now()
  WHERE id = p_source_id AND company_id = p_company_id;

  -- Update target insight metrics (evidence counts, frequency_score, etc.)
  PERFORM update_insight_metrics(p_target_id);

  -- Audit trail: log the merge with origin
  INSERT INTO insight_dedup_log (
    company_id,
    kept_insight_id,
    merged_insight_id,
    similarity_score,
    decision_basis,
    decision,
    signals,
    merge_origin
  ) VALUES (
    p_company_id,
    p_target_id,
    p_source_id,
    COALESCE((p_signals ->> 'similarity_score')::float, 0.0),
    'threshold',
    'merged',
    COALESCE(p_signals, '{}'::jsonb),
    p_merge_origin
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION merge_insights(uuid, uuid, uuid, jsonb, text) IS
  'Merge source insight into target: reassigns evidence, soft-deletes source '
  '(status=merged, merged_into_id), updates metrics, and logs to insight_dedup_log. '
  'Uses advisory locks with LEAST/GREATEST key ordering for deadlock prevention. '
  'p_merge_origin records which code path triggered the merge. Requires worker context.';

-- Step 5: Grant EXECUTE on the 5-arg overload. In PostgreSQL, function
--         identity is (name, argtypes), so the existing grant on the
--         3-arg merge_insights(uuid, uuid, uuid) does NOT cover this
--         new signature. Without this grant, Trigger.dev workers calling
--         the 5-arg form as service_role hit "permission denied for
--         function merge_insights" at runtime.
GRANT EXECUTE ON FUNCTION merge_insights(uuid, uuid, uuid, jsonb, text) TO service_role;
