-- evidence_weekly_counts: bucket by the earliest of (calls.date, evidence.created_at)
--
-- Previously the RPC bucketed evidence purely by `evidence.created_at`, which
-- is the time we wrote the row to Postgres — not the time the customer
-- actually said it. For backfilled evidence (e.g. ingesting a 3-month-old
-- transcript today) this collapsed real history into "this week" and made the
-- trend visualization useless.
--
-- This migration rewrites the function to bucket by
--     LEAST(c.date, e.created_at)
-- so:
--   - Real-call evidence reflects when the call happened (c.date earlier).
--   - Synthetic / non-call evidence with `c.date >= now` falls back to
--     `e.created_at` (which will be earlier).
--   - Robust to clock skew and to corrupt future-dated source rows.
--
-- The window predicate is also rewritten against the bucket date, so we
-- include events whose source date falls within the window even if the row
-- was inserted later.
--
-- IMPORTANT: evidence.call_id is nullable — Tally form submissions, Google
-- Sheets rows, CSV uploads, and Notion docs all produce evidence with
-- call_id IS NULL (see migrations 20250101000012_tally_integration.sql and
-- 20260319100000_csv_upload_tables.sql). The join must therefore be a LEFT
-- JOIN and the bucket expression must COALESCE so non-call evidence falls
-- back to e.created_at and is not silently dropped.
--
-- ROLLBACK:
-- Replace the function body with the original `WHERE e.created_at >= p_since`
-- and `to_char(date_trunc('week', e.created_at), …)`.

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
  WITH bucketed AS (
    SELECT LEAST(COALESCE(c.date, e.created_at), e.created_at) AS bucket_at
    FROM public.evidence e
    LEFT JOIN public.calls c
      ON c.id = e.call_id
     AND c.company_id = e.company_id
    WHERE e.insight_id = p_insight_id
      AND e.company_id = p_company_id
  )
  SELECT
    to_char(date_trunc('week', bucket_at), 'IYYY-"W"IW') AS week,
    count(*)::BIGINT AS count
  FROM bucketed
  WHERE bucket_at >= p_since
  GROUP BY 1
  ORDER BY 1;
$$;

REVOKE EXECUTE ON FUNCTION public.evidence_weekly_counts(UUID, UUID, TIMESTAMPTZ) FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION public.evidence_weekly_counts(UUID, UUID, TIMESTAMPTZ) TO authenticated, service_role;

COMMENT ON FUNCTION public.evidence_weekly_counts IS
  'Returns weekly evidence counts for an insight, bucketed by LEAST(calls.date, evidence.created_at). Used by the timeline / trend visualizations.';
