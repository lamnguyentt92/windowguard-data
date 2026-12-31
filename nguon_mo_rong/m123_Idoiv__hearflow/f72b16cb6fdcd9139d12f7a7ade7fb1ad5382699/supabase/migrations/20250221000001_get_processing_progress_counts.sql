-- Migration: get_processing_progress_counts RPC
-- Purpose: Single-query replacement for 9 parallel Supabase queries in the
--          onboarding progress endpoint. Reduces ~180 DB queries/min per
--          active user during onboarding to ~20 queries/min.
--
-- Returns one row per source_type (calls, forms, sheets) with total, completed,
-- and pending counts. RLS-safe: relies on auth.uid() via RLS policies on the
-- underlying tables.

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
AS $$
  SELECT
    combined.source_type,
    COUNT(*) AS total,
    COUNT(*) FILTER (WHERE combined.processing_status = 'completed') AS completed,
    COUNT(*) FILTER (WHERE combined.processing_status IN ('pending', 'processing')) AS pending
  FROM (
    SELECT 'calls'::TEXT AS source_type, processing_status
      FROM calls WHERE company_id = p_company_id
    UNION ALL
    SELECT 'forms'::TEXT, processing_status
      FROM form_submissions WHERE company_id = p_company_id
    UNION ALL
    SELECT 'sheets'::TEXT, processing_status
      FROM sheet_submissions WHERE company_id = p_company_id
  ) combined
  GROUP BY combined.source_type;
$$;

-- Grant access to authenticated users (RLS on underlying tables enforces tenancy)
GRANT EXECUTE ON FUNCTION get_processing_progress_counts(UUID) TO authenticated;

COMMENT ON FUNCTION get_processing_progress_counts IS
  'Returns processing progress counts (total, completed, pending) per source type for a company. Used by onboarding progress endpoint.';
