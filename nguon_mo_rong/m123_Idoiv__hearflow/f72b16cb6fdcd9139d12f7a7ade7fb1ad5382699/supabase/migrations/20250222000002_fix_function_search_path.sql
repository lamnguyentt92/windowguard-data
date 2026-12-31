-- Fix function_search_path_mutable linter warnings
-- Sets search_path = '' on functions that were missing it to prevent
-- search_path hijacking attacks (Supabase lint 0011).
--
-- The `first` aggregate's state function `first_agg` already has
-- SET search_path = '' (added in 20250101000007). The aggregate itself
-- does not support the SET clause, so the linter warning is a false positive.

-- 1. batch_update_insights
-- NOTE: This definition still uses the COALESCE pattern, which silently no-ops
-- when a nullable field (e.g. product_area_id) is explicitly set to NULL.
-- Migration 20250223000001_fix_batch_update_null_clearing.sql replaces this with
-- a JSON key-presence check that correctly handles NULL clearing.
CREATE OR REPLACE FUNCTION batch_update_insights(
  p_updates jsonb,
  p_company_id uuid
) RETURNS TABLE(
  insight_id uuid,
  success boolean,
  error_message text
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_update record;
BEGIN
  -- Validate inputs
  IF p_updates IS NULL OR jsonb_array_length(p_updates) = 0 THEN
    RETURN;
  END IF;

  -- Process each update in the batch
  FOR v_update IN
    SELECT
      (item->>'id')::uuid as id,
      item->>'title' as title,
      item->>'description' as description,
      item->>'status' as status,
      (item->>'product_area_id')::uuid as product_area_id,
      (item->>'needs_review')::boolean as needs_review,
      item->>'review_reason' as review_reason
    FROM jsonb_array_elements(p_updates) as item
  LOOP
    BEGIN
      UPDATE public.insights
      SET
        title = COALESCE(v_update.title, title),
        description = COALESCE(v_update.description, description),
        status = COALESCE(v_update.status::text, status),
        product_area_id = COALESCE(v_update.product_area_id, product_area_id),
        needs_review = COALESCE(v_update.needs_review, needs_review),
        review_reason = COALESCE(v_update.review_reason, review_reason),
        updated_at = now()
      WHERE id = v_update.id
        AND company_id = p_company_id;

      IF FOUND THEN
        insight_id := v_update.id;
        success := true;
        error_message := NULL;
        RETURN NEXT;
      ELSE
        insight_id := v_update.id;
        success := false;
        error_message := 'Not found or access denied';
        RETURN NEXT;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      insight_id := v_update.id;
      success := false;
      error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;

-- 2. batch_assign_insights_optimized
CREATE OR REPLACE FUNCTION batch_assign_insights_optimized(
  p_assignments jsonb,
  p_company_id uuid
) RETURNS TABLE(
  evidence_id uuid,
  insight_id uuid,
  success boolean,
  error_message text
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_assignment record;
BEGIN
  -- Validate inputs
  IF p_assignments IS NULL OR jsonb_array_length(p_assignments) = 0 THEN
    RETURN;
  END IF;

  -- Process all assignments
  FOR v_assignment IN
    SELECT
      (item->>'evidence_id')::uuid as eid,
      (item->>'insight_id')::uuid as iid
    FROM jsonb_array_elements(p_assignments) as item
  LOOP
    BEGIN
      -- Update the evidence record to point to the insight
      UPDATE public.evidence
      SET
        insight_id = v_assignment.iid,
        updated_at = now()
      WHERE id = v_assignment.eid
        AND company_id = p_company_id;

      IF FOUND THEN
        evidence_id := v_assignment.eid;
        insight_id := v_assignment.iid;
        success := true;
        error_message := NULL;
      ELSE
        evidence_id := v_assignment.eid;
        insight_id := v_assignment.iid;
        success := false;
        error_message := 'Evidence not found or access denied';
      END IF;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      evidence_id := v_assignment.eid;
      insight_id := v_assignment.iid;
      success := false;
      error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;

-- 3. compute_frequency_score
CREATE OR REPLACE FUNCTION compute_frequency_score(
  p_evidence_count BIGINT,
  p_call_count     BIGINT,
  p_account_count  BIGINT
)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
SET search_path = ''
AS $$
  SELECT p_evidence_count * 1.0
       + p_call_count     * 2.0
       + p_account_count  * 3.0;
$$;

-- 4. get_category_counts
CREATE OR REPLACE FUNCTION get_category_counts(p_company_id uuid)
RETURNS TABLE(category text, count bigint)
LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT category::text, count(*)
  FROM public.insights
  WHERE company_id = p_company_id
    AND status = 'active'
    AND pending_dedup = false
  GROUP BY category;
$$;

-- 5. get_processing_progress_counts
CREATE OR REPLACE FUNCTION get_processing_progress_counts(p_company_id UUID)
RETURNS TABLE (
  source_type TEXT,
  total BIGINT,
  completed BIGINT,
  pending BIGINT
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT
    combined.source_type,
    COUNT(*) AS total,
    COUNT(*) FILTER (WHERE combined.processing_status = 'completed') AS completed,
    COUNT(*) FILTER (WHERE combined.processing_status IN ('pending', 'processing')) AS pending
  FROM (
    SELECT 'calls'::TEXT AS source_type, processing_status
      FROM public.calls WHERE company_id = p_company_id
    UNION ALL
    SELECT 'forms'::TEXT, processing_status
      FROM public.form_submissions WHERE company_id = p_company_id
    UNION ALL
    SELECT 'sheets'::TEXT, processing_status
      FROM public.sheet_submissions WHERE company_id = p_company_id
  ) combined
  GROUP BY combined.source_type;
$$;
