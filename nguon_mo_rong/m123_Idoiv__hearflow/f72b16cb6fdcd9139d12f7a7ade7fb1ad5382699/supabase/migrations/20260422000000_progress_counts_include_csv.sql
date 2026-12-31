-- Migration: Include csv_submissions in get_processing_progress_counts
--
-- Bug: CSV uploads land in `csv_submissions` but the progress RPC only
-- aggregates `calls`, `form_submissions`, and `sheet_submissions`. As a
-- result, GET /api/v1/onboarding/progress always reports total=0 for
-- CSV-only tenants, which collapses the dashboard to `phase: idle` and
-- leaves the InsightProgressBar stuck on its loading skeleton.
--
-- Adds `csv_submissions` to the UNION so CSV progress counts are reflected
-- in the dashboard and onboarding progress UI. `SECURITY INVOKER` +
-- `search_path = ''` are preserved to stay consistent with the
-- 20250222000002_fix_function_search_path.sql baseline.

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
    UNION ALL
    SELECT 'csv'::TEXT, processing_status
      FROM public.csv_submissions WHERE company_id = p_company_id
  ) combined
  GROUP BY combined.source_type;
$$;

COMMENT ON FUNCTION get_processing_progress_counts IS
  'Returns processing progress counts (total, completed, pending) per source type for a company. Includes calls, form_submissions, sheet_submissions, and csv_submissions. Used by onboarding progress endpoint.';
