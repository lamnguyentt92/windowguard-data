-- =============================================================================
-- evidence_weekly_counts RPC
--
-- Server-side aggregation of evidence counts by ISO 8601 week for a given
-- insight. Replaces the fallback in-memory approach that caps at 5000 rows.
--
-- ISO 8601 weeks: date_trunc('week', ...) in PostgreSQL truncates to Monday,
-- and to_char(... 'IYYY-"W"IW') produces the ISO week key (e.g. "2026-W15").
--
-- Security: RLS on `evidence` is enforced because callers use an RLS-scoped
-- Supabase client. The company_id parameter is an additional filter, not a
-- substitute for RLS.
-- =============================================================================

CREATE OR REPLACE FUNCTION public.evidence_weekly_counts(
  p_insight_id UUID,
  p_company_id UUID,
  p_since TIMESTAMPTZ
)
RETURNS TABLE(week TEXT, count BIGINT)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
  SELECT
    to_char(date_trunc('week', e.created_at), 'IYYY-"W"IW') AS week,
    count(*)::BIGINT AS count
  FROM evidence e
  WHERE e.insight_id = p_insight_id
    AND e.company_id = p_company_id
    AND e.created_at >= p_since
  GROUP BY 1
  ORDER BY 1;
$$;

-- Grant execute to authenticated users (RLS still enforces row-level access)
GRANT EXECUTE ON FUNCTION public.evidence_weekly_counts(UUID, UUID, TIMESTAMPTZ)
  TO authenticated;

COMMENT ON FUNCTION public.evidence_weekly_counts IS
  'Returns weekly evidence counts for an insight, bucketed by ISO 8601 week key (YYYY-WXX). '
  'Used by GET /api/v1/insights/[id]/timeline. RLS on evidence table is enforced via SECURITY INVOKER.';