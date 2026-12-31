-- ============================================================================
-- Migration: merge_insights_active_status_check
-- Purpose: Prevent circular merged_into_id pointers caused by concurrent
--          merge_insights() calls.
--
-- The advisory lock at the top of merge_insights() serialises concurrent
-- merges of the same insight pair, but it does NOT prevent a second merge
-- from running on a now-merged source. Without an explicit status='active'
-- guard inside the locked section, two concurrent dedup runs can produce
-- a 2-cycle of merged_into_id pointers and orphan all evidence on a
-- soft-deleted insight:
--
--   Run 1 lock acquired: merges A → B  (A.status='merged', merged_into_id=B)
--   Run 2 lock acquired: merges B → A  (B.status='merged', merged_into_id=A)
--   → A.merged_into_id = B and B.merged_into_id = A (cycle)
--   → Evidence sits on whichever side was soft-deleted second.
--
-- Fix: re-check the source/target status AFTER the advisory lock and exit
-- early if either side has already been merged or hard-deleted.
-- ============================================================================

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
  v_source_status text;
  v_target_status text;
  v_lock_key bigint;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  -- Deterministic key ordering keeps lock acquisition deadlock-free.
  v_lock_key := hashtext(
    LEAST(p_source_id::text, p_target_id::text) ||
    GREATEST(p_source_id::text, p_target_id::text)
  );
  PERFORM pg_advisory_xact_lock(v_lock_key);

  -- Re-read company AND status under the lock. The status check is the
  -- defence against circular merged_into_id pointers — without it a
  -- B → A merge that lost the lock race against A → B would still execute,
  -- soft-deleting B with merged_into_id = A while A is itself merged.
  SELECT company_id, status INTO v_source_company_id, v_source_status
  FROM insights WHERE id = p_source_id;
  SELECT company_id, status INTO v_target_company_id, v_target_status
  FROM insights WHERE id = p_target_id;

  IF v_source_company_id IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_id;
  END IF;
  IF v_target_company_id IS NULL THEN
    RAISE EXCEPTION 'Target insight not found: %', p_target_id;
  END IF;
  IF v_source_company_id != p_company_id OR v_target_company_id != p_company_id THEN
    RAISE EXCEPTION 'Insight company mismatch';
  END IF;

  IF v_source_status IS DISTINCT FROM 'active' THEN
    RAISE NOTICE 'merge_insights: source % is no longer active (status=%) — skipping merge', p_source_id, v_source_status;
    RETURN;
  END IF;

  IF v_target_status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'merge_insights: target % is not active (status=%) — refusing to merge into a non-active insight', p_target_id, v_target_status;
  END IF;

  -- Reassign all evidence from source to target
  UPDATE evidence
  SET insight_id = p_target_id, updated_at = now()
  WHERE insight_id = p_source_id AND company_id = p_company_id;

  -- SOFT DELETE: Mark source as merged instead of hard deleting.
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
  'Re-checks source/target status under the lock to prevent circular merged_into_id '
  'pointers from concurrent (A→B, B→A) races. p_merge_origin records which code '
  'path triggered the merge. Requires worker context.';

GRANT EXECUTE ON FUNCTION merge_insights(uuid, uuid, uuid, jsonb, text) TO service_role;
