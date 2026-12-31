-- ============================================================================
-- Performance Optimization Migration
-- Created: 2025-02-06
-- Purpose: Fix indexes and add batch operations for performance
-- ============================================================================

-- ============================================================================
-- 1. Fix idx_insights_status to include company_id
-- ============================================================================
-- Issue: The original index on status only causes cross-tenant scans
-- Fix: Compound index with company_id first for RLS-filtered queries

DROP INDEX IF EXISTS idx_insights_status;
CREATE INDEX idx_insights_status ON insights(company_id, status);

-- ============================================================================
-- 2. Batch Update Insights RPC
-- ============================================================================
-- Replaces the N+1 pattern in InsightRepository.batchUpdate()
-- Performs all updates in a single database operation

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
AS $$
DECLARE
  v_update record;
  v_result record;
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
      UPDATE insights
      SET
        title = COALESCE(v_update.title, title),
        description = COALESCE(v_update.description, description),
        status = COALESCE(v_update.status::insight_status, status),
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

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION batch_update_insights(jsonb, uuid) TO authenticated;

-- ============================================================================
-- 3. Batch Assign Insights RPC (optimized version)
-- ============================================================================
-- Performs all evidence-to-insight assignments in a single transaction
-- with chunked error handling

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
      UPDATE evidence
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

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION batch_assign_insights_optimized(jsonb, uuid) TO authenticated;

-- ============================================================================
-- Comments
-- ============================================================================
COMMENT ON FUNCTION batch_update_insights IS
  'Batch update multiple insights in a single operation. Performance optimization to replace N+1 pattern.';

COMMENT ON FUNCTION batch_assign_insights_optimized IS
  'Batch assign evidence to insights with per-record error handling. Supports chunked retries.';
