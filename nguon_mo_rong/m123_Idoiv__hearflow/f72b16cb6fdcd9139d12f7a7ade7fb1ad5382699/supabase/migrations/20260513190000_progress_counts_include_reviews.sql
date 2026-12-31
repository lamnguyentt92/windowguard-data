-- Migration: Include review_submissions in get_processing_progress_counts
--
-- Bug: Customer Reviews uploads (App Store / Play Store / Reddit scrapers
-- and manual review uploads) land in `review_submissions`, but the progress
-- RPC only aggregates `calls`, `form_submissions`, `sheet_submissions`, and
-- `csv_submissions`. As a result, GET /api/v1/onboarding/progress reports
-- `total=0` for tenants whose only signals are review submissions, which
-- collapses the dashboard's InsightProgressBar to `phase: idle` and leaves
-- it stuck on its loading skeleton — exactly the case where the SyncingBanner
-- says "Syncing and analyzing data from Customer Reviews" while the dashboard
-- body shows nothing.
--
-- Adds `review_submissions` to the UNION so review progress is reflected in
-- the dashboard and onboarding progress UI. Mirrors the
-- 20260422000000_progress_counts_include_csv.sql pattern for csv_submissions.
--
-- `SECURITY INVOKER` + `search_path = ''` are preserved to stay consistent
-- with the 20250222000002_fix_function_search_path.sql baseline.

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
    UNION ALL
    SELECT 'reviews'::TEXT, processing_status
      FROM public.review_submissions WHERE company_id = p_company_id
  ) combined
  GROUP BY combined.source_type;
$$;

COMMENT ON FUNCTION get_processing_progress_counts IS
  'Returns processing progress counts (total, completed, pending) per source type for a company. Includes calls, form_submissions, sheet_submissions, csv_submissions, and review_submissions. Used by the onboarding progress endpoint.';
