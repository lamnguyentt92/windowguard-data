-- ============================================================================
-- Add get_insight_accounts RPC
-- ============================================================================
-- Aggregates CRM accounts linked to an insight via evidence rows server-side,
-- replacing a previous pattern that fetched up to 2000 joined rows into the
-- Node process and did the GROUP BY in JavaScript.
--
-- The (insight_id, company_id) covering index `idx_evidence_insight_metrics`
-- already exists and includes `crm_account_id`, so this is an index-only
-- scan on evidence, joined to the small-cardinality crm_accounts table.
--
-- Security model: SECURITY INVOKER + explicit company_id predicate. RLS on
-- both evidence and crm_accounts (see 20250101000008_rls_policies.sql)
-- provides defense in depth.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_insight_accounts(
  p_insight_id uuid,
  p_company_id uuid
)
RETURNS TABLE (
  id uuid,
  name text,
  domain text,
  arr numeric,
  lifecycle_stage text,
  renewal_date date,
  evidence_count bigint
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT
    a.id,
    a.name,
    a.domain,
    a.arr,
    a.lifecycle_stage,
    a.renewal_date,
    count(*)::bigint AS evidence_count
  FROM evidence e
  JOIN crm_accounts a
    ON a.id = e.crm_account_id
  WHERE e.insight_id = p_insight_id
    AND e.company_id = p_company_id
    AND a.company_id = p_company_id
    AND e.crm_account_id IS NOT NULL
  GROUP BY a.id, a.name, a.domain, a.arr, a.lifecycle_stage, a.renewal_date
  ORDER BY a.arr DESC NULLS LAST
  LIMIT 100;
$$;

GRANT EXECUTE ON FUNCTION public.get_insight_accounts(uuid, uuid)
  TO authenticated, service_role;

COMMENT ON FUNCTION public.get_insight_accounts(uuid, uuid) IS
  'Aggregates CRM accounts linked to an insight via evidence. Returns top 100 accounts ordered by ARR. Uses idx_evidence_insight_metrics covering index.';
