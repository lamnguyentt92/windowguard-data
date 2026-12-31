-- ============================================================================
-- Migration: User-facing merge & unmerge RPCs for insights
-- ============================================================================
-- Enables authenticated dashboard users to manually merge two insights and
-- undo the merge within a short time window.
--
-- merge_insights_user  — SECURITY DEFINER RPC callable by authenticated role
-- unmerge_insights_user — SECURITY DEFINER RPC callable by authenticated role
--
-- Both validate auth.uid() + JWT company_id() (no worker context needed).
-- SECURITY DEFINER grants write access to the service-role-only
-- insight_dedup_log table for audit trail.
--
-- Uses per-insight advisory locks in deterministic order to prevent deadlocks
-- and serializes concurrent operations sharing any insight.
-- ============================================================================


-- ============================================================================
-- PART 1: merge_insights_user
-- ============================================================================

CREATE OR REPLACE FUNCTION merge_insights_user(
  p_source_insight_id UUID,
  p_target_insight_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_source RECORD;
  v_target RECORD;
  v_moved_evidence_ids UUID[];
BEGIN
  -- SECURITY: Validate caller identity via JWT
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  v_company_id := public.company_id();
  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not found in JWT';
  END IF;

  IF p_source_insight_id = p_target_insight_id THEN
    RAISE EXCEPTION 'Cannot merge an insight into itself';
  END IF;

  -- Per-insight advisory locks in deterministic order to prevent deadlocks.
  -- Using two separate locks ensures operations sharing ANY insight are serialized.
  IF p_source_insight_id < p_target_insight_id THEN
    PERFORM pg_advisory_xact_lock(hashtext(p_source_insight_id::text));
    PERFORM pg_advisory_xact_lock(hashtext(p_target_insight_id::text));
  ELSE
    PERFORM pg_advisory_xact_lock(hashtext(p_target_insight_id::text));
    PERFORM pg_advisory_xact_lock(hashtext(p_source_insight_id::text));
  END IF;

  -- Re-validate AFTER acquiring locks to catch races
  SELECT id, company_id, evidence_count, status
  INTO v_source
  FROM insights
  WHERE id = p_source_insight_id;

  SELECT id, company_id, evidence_count, status
  INTO v_target
  FROM insights
  WHERE id = p_target_insight_id;

  IF v_source.id IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_insight_id;
  END IF;
  IF v_target.id IS NULL THEN
    RAISE EXCEPTION 'Target insight not found: %', p_target_insight_id;
  END IF;
  IF v_source.company_id != v_company_id OR v_target.company_id != v_company_id THEN
    RAISE EXCEPTION 'Access denied: insights do not belong to your company';
  END IF;
  IF v_source.status != 'active' THEN
    RAISE EXCEPTION 'Source insight is not active: %', p_source_insight_id;
  END IF;
  IF v_target.status != 'active' THEN
    RAISE EXCEPTION 'Target insight is not active: %', p_target_insight_id;
  END IF;

  -- Collect evidence IDs being moved (for undo support)
  SELECT array_agg(id) INTO v_moved_evidence_ids
  FROM evidence
  WHERE insight_id = p_source_insight_id AND company_id = v_company_id;

  -- Reassign all evidence from source to target
  UPDATE evidence
  SET insight_id = p_target_insight_id, updated_at = now()
  WHERE insight_id = p_source_insight_id AND company_id = v_company_id;

  -- Soft-delete source (same pattern as merge_insights)
  UPDATE insights
  SET status = 'merged',
      merged_into_id = p_target_insight_id,
      pending_dedup = false,
      updated_at = now()
  WHERE id = p_source_insight_id AND company_id = v_company_id;

  -- Set worker context so update_insight_metrics() can validate company_id.
  -- This is safe: we already verified company ownership above, and SET LOCAL
  -- scopes the setting to the current transaction only.
  PERFORM set_config('app.worker_company_id', v_company_id::text, true);

  -- Update target insight metrics
  PERFORM update_insight_metrics(p_target_insight_id);

  -- Audit trail: log to insight_dedup_log with decision_basis='manual'
  INSERT INTO insight_dedup_log (
    company_id, kept_insight_id, merged_insight_id,
    similarity_score, decision_basis, decision, signals
  ) VALUES (
    v_company_id, p_target_insight_id, p_source_insight_id,
    1.0, 'manual', 'merged',
    jsonb_build_object(
      'initiated_by', auth.uid()::text,
      'source_evidence_count', v_source.evidence_count,
      'target_evidence_count', v_target.evidence_count,
      'moved_evidence_ids', COALESCE(to_jsonb(v_moved_evidence_ids), '[]'::jsonb)
    )
  );

  -- Return updated target metrics for the frontend
  RETURN (
    SELECT json_build_object(
      'target_id', id,
      'evidence_count', evidence_count,
      'frequency_score', frequency_score,
      'call_count', call_count,
      'account_count', account_count
    )
    FROM insights WHERE id = p_target_insight_id
  );
END;
$$;

COMMENT ON FUNCTION merge_insights_user(UUID, UUID) IS
  'User-facing insight merge: validates auth.uid() + JWT company_id(), '
  'reassigns evidence, soft-deletes source, logs to insight_dedup_log with decision_basis=manual. '
  'Stores moved_evidence_ids in signals for undo support.';

GRANT EXECUTE ON FUNCTION merge_insights_user(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION merge_insights_user(UUID, UUID) TO service_role;


-- ============================================================================
-- PART 2: unmerge_insights_user
-- ============================================================================

CREATE OR REPLACE FUNCTION unmerge_insights_user(
  p_source_insight_id UUID,
  p_target_insight_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_source_status TEXT;
  v_source_company_id UUID;
  v_source_merged_into UUID;
  v_moved_evidence_ids UUID[];
BEGIN
  -- SECURITY: Validate caller identity via JWT
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  v_company_id := public.company_id();
  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not found in JWT';
  END IF;

  -- Per-insight advisory locks in deterministic order
  IF p_source_insight_id < p_target_insight_id THEN
    PERFORM pg_advisory_xact_lock(hashtext(p_source_insight_id::text));
    PERFORM pg_advisory_xact_lock(hashtext(p_target_insight_id::text));
  ELSE
    PERFORM pg_advisory_xact_lock(hashtext(p_target_insight_id::text));
    PERFORM pg_advisory_xact_lock(hashtext(p_source_insight_id::text));
  END IF;

  -- Re-validate AFTER acquiring locks
  SELECT status, company_id, merged_into_id
  INTO v_source_status, v_source_company_id, v_source_merged_into
  FROM insights
  WHERE id = p_source_insight_id;

  IF v_source_status IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_insight_id;
  END IF;
  IF v_source_company_id != v_company_id THEN
    RAISE EXCEPTION 'Access denied: insight does not belong to your company';
  END IF;
  IF v_source_status != 'merged' THEN
    RAISE EXCEPTION 'Source insight is not in merged state';
  END IF;
  IF v_source_merged_into IS NULL OR v_source_merged_into != p_target_insight_id THEN
    RAISE EXCEPTION 'Source insight was not merged into the specified target';
  END IF;

  -- Defense-in-depth: validate target insight also belongs to caller's company
  IF NOT EXISTS (
    SELECT 1 FROM insights WHERE id = p_target_insight_id AND company_id = v_company_id
  ) THEN
    RAISE EXCEPTION 'Target insight not found or does not belong to your company';
  END IF;

  -- Look up the moved evidence IDs from the dedup log
  SELECT ARRAY(
    SELECT jsonb_array_elements_text(sub.signals->'moved_evidence_ids')::uuid
  )
  INTO v_moved_evidence_ids
  FROM (
    SELECT signals
    FROM insight_dedup_log
    WHERE kept_insight_id = p_target_insight_id
      AND merged_insight_id = p_source_insight_id
      AND decision_basis = 'manual'
      AND company_id = v_company_id
    ORDER BY created_at DESC
    LIMIT 1
  ) sub;

  -- Move evidence back to source (only the ones that were originally moved)
  IF v_moved_evidence_ids IS NOT NULL AND array_length(v_moved_evidence_ids, 1) > 0 THEN
    UPDATE evidence
    SET insight_id = p_source_insight_id, updated_at = now()
    WHERE id = ANY(v_moved_evidence_ids)
      AND insight_id = p_target_insight_id
      AND company_id = v_company_id;
  END IF;

  -- Restore source insight to active
  UPDATE insights
  SET status = 'active',
      merged_into_id = NULL,
      updated_at = now()
  WHERE id = p_source_insight_id AND company_id = v_company_id;

  -- Set worker context so update_insight_metrics() can validate company_id.
  -- This is safe: we already verified company ownership above, and SET LOCAL
  -- scopes the setting to the current transaction only.
  PERFORM set_config('app.worker_company_id', v_company_id::text, true);

  -- Update metrics on both insights
  PERFORM update_insight_metrics(p_source_insight_id);
  PERFORM update_insight_metrics(p_target_insight_id);

  RETURN json_build_object('success', true);
END;
$$;

COMMENT ON FUNCTION unmerge_insights_user(UUID, UUID) IS
  'Undo a manual insight merge: restores source to active, moves evidence back '
  'using moved_evidence_ids from insight_dedup_log signals, recalculates metrics on both.';

GRANT EXECUTE ON FUNCTION unmerge_insights_user(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION unmerge_insights_user(UUID, UUID) TO service_role;
