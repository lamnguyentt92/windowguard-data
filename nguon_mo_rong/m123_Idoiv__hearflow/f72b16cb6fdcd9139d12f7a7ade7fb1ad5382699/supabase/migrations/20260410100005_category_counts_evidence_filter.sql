-- Category Counts RPC — add evidence_count > 0 filter
--
-- Aligns the category-count RPC with the insights page visibility rule:
-- only count insights that are active, not pending dedup, AND have at
-- least one evidence record.  This prevents the category chips from
-- including "ghost" insights that are invisible on the insights list.
--
-- Replaces the function created in 20250207000001_category_counts_rpc.sql.

CREATE OR REPLACE FUNCTION get_category_counts(p_company_id uuid)
RETURNS TABLE(category text, count bigint)
LANGUAGE sql STABLE SECURITY INVOKER
AS $$
  SELECT category::text, count(*)
  FROM insights
  WHERE company_id = p_company_id
    AND status = 'active'
    AND pending_dedup = false
    AND evidence_count > 0
  GROUP BY category;
$$;