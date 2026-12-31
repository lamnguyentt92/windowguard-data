-- Fix function_search_path_mutable linter warnings
--
-- Sets search_path = '' on functions flagged by the Supabase database linter
-- to prevent search-path injection attacks.
--
-- Note: The `first` aggregate is also flagged, but PostgreSQL aggregates do
-- not support SET clauses — the underlying `first_agg` function already has
-- SET search_path = ''. This is a known linter false positive for aggregates.
-- ROLLBACK: Re-create these functions without the SET search_path clause.

-- 1. get_category_counts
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
    AND evidence_count > 0
    AND workflow_status IS DISTINCT FROM 'done'
  GROUP BY category;
$$;

-- 2. evidence_weekly_counts
CREATE OR REPLACE FUNCTION public.evidence_weekly_counts(
  p_insight_id UUID,
  p_company_id UUID,
  p_since TIMESTAMPTZ
)
RETURNS TABLE(week TEXT, count BIGINT)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT
    to_char(date_trunc('week', e.created_at), 'IYYY-"W"IW') AS week,
    count(*)::BIGINT AS count
  FROM public.evidence e
  WHERE e.insight_id = p_insight_id
    AND e.company_id = p_company_id
    AND e.created_at >= p_since
  GROUP BY 1
  ORDER BY 1;
$$;