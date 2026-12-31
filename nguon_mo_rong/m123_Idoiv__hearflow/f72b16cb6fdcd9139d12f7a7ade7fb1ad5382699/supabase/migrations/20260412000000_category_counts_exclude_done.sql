-- Category Counts RPC — exclude done insights from counts
--
-- Adds "workflow_status IS DISTINCT FROM 'done'" so that category-count
-- chips on the insights page do not include insights the user has marked
-- as done (which are already hidden from the insights list).
--
-- Replaces the function updated in 20260410100005_category_counts_evidence_filter.sql.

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
    AND workflow_status IS DISTINCT FROM 'done'
  GROUP BY category;
$$;