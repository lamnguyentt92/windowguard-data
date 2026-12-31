-- Category Counts RPC — include done insights in counts
--
-- Drops the "workflow_status IS DISTINCT FROM 'done'" clause added in
-- 20260412000000_category_counts_exclude_done.sql and preserved in
-- 20260412153405_fix_function_search_path_mutable.sql.
--
-- Rationale: marking an insight as "Shipped" (workflow_status = 'done') is a
-- triage label, not a deletion. Hiding done insights from the dashboard caused
-- users to see their insight count silently decrease (e.g. 43 → 40), which
-- violates the expectation that insights stay visible unless explicitly
-- removed. The dashboard list queries have also been updated to drop this
-- filter; this migration keeps the get_category_counts RPC in sync.
--
-- Preserves the SECURITY INVOKER + SET search_path = '' hardening from
-- 20260412153405_fix_function_search_path_mutable.sql.

CREATE OR REPLACE FUNCTION public.get_category_counts(p_company_id uuid)
RETURNS TABLE(category text, count bigint)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT category::text, count(*)
  FROM public.insights
  WHERE company_id = p_company_id
    AND status = 'active'
    AND pending_dedup = false
    AND evidence_count > 0
  GROUP BY category;
$$;
