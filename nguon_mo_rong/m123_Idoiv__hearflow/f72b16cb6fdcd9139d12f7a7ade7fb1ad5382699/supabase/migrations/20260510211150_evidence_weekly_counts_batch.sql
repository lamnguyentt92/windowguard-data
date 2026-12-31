-- evidence_weekly_counts_batch: weekly aggregation for many insights in one call.
--
-- The single-insight `evidence_weekly_counts(p_insight_id, p_company_id, p_since)`
-- is invoked once per insight by `GET /api/v1/insights/timelines`, which renders
-- a sparkline per row in the editorial insights table. A 200-row page therefore
-- fans out 200 RPC round-trips (all in parallel, but still 200 plans, 200 RLS
-- evaluations, 200 PostgREST hops) — the dominant cost shows up in
-- `pg_stat_statements` and dashboard latency on large tenants.
--
-- This function returns `(insight_id, week, count)` for an array of insight IDs
-- so the route can collapse N RPCs into one.
--
-- Bucketing logic is identical to the single-insight RPC introduced in
-- `20260505123000_evidence_weekly_counts_use_earliest_date.sql`:
--   - bucket_at = LEAST(COALESCE(c.date, e.created_at), e.created_at)
--   - LEFT JOIN calls to handle evidence without a call (Tally, CSV, etc.)
--   - window predicate evaluated against bucket_at, not e.created_at
--   - SECURITY INVOKER: row-level access still flows through RLS on `evidence`
--   - search_path = '' to mitigate the supabase advisor "mutable search_path" lint
--
-- ROLLBACK:
--   DROP FUNCTION IF EXISTS public.evidence_weekly_counts_batch(UUID, UUID[], TIMESTAMPTZ);

CREATE OR REPLACE FUNCTION public.evidence_weekly_counts_batch(
  p_company_id UUID,
  p_insight_ids UUID[],
  p_since TIMESTAMPTZ
)
RETURNS TABLE(insight_id UUID, week TEXT, count BIGINT)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  WITH bucketed AS (
    SELECT
      e.insight_id AS insight_id,
      LEAST(COALESCE(c.date, e.created_at), e.created_at) AS bucket_at
    FROM public.evidence e
    LEFT JOIN public.calls c
      ON c.id = e.call_id
     AND c.company_id = e.company_id
    WHERE e.company_id = p_company_id
      AND e.insight_id = ANY(p_insight_ids)
  )
  SELECT
    bucketed.insight_id,
    to_char(date_trunc('week', bucket_at), 'IYYY-"W"IW') AS week,
    count(*)::BIGINT AS count
  FROM bucketed
  WHERE bucket_at >= p_since
  GROUP BY bucketed.insight_id, 2
  ORDER BY bucketed.insight_id, 2;
$$;

REVOKE EXECUTE ON FUNCTION public.evidence_weekly_counts_batch(UUID, UUID[], TIMESTAMPTZ)
  FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION public.evidence_weekly_counts_batch(UUID, UUID[], TIMESTAMPTZ)
  TO authenticated, service_role;

COMMENT ON FUNCTION public.evidence_weekly_counts_batch IS
  'Batched version of evidence_weekly_counts. Returns (insight_id, week, count) for an array of insight IDs scoped to one company. Used by GET /api/v1/insights/timelines to collapse N per-insight RPCs into one. RLS on evidence enforced via SECURITY INVOKER.';
