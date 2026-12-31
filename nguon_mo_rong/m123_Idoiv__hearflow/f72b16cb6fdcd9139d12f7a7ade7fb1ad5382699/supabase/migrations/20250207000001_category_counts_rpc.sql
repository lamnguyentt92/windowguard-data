-- Category Counts RPC
--
-- Provides an efficient query for counting active insights by category.
-- Used by the insights filter UI with a 5-minute Redis cache.
--
-- Uses SECURITY INVOKER so RLS is enforced by the caller's JWT.

CREATE OR REPLACE FUNCTION get_category_counts(p_company_id uuid)
RETURNS TABLE(category text, count bigint)
LANGUAGE sql STABLE SECURITY INVOKER
AS $$
  SELECT category::text, count(*)
  FROM insights
  WHERE company_id = p_company_id
    AND status = 'active'
    AND pending_dedup = false
  GROUP BY category;
$$;

-- Grant access to authenticated users and service role
GRANT EXECUTE ON FUNCTION get_category_counts(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION get_category_counts(uuid) TO service_role;
