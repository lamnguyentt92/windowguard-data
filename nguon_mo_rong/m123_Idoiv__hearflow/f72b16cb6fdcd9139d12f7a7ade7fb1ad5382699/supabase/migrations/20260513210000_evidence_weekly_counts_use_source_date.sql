-- evidence_weekly_counts{,_batch}: bucket by the source-of-truth date for every
-- evidence source type, not just `calls`.
--
-- Background
-- ----------
-- The previous revisions (20260505123000_evidence_weekly_counts_use_earliest_date.sql
-- and 20260510211150_evidence_weekly_counts_batch.sql) bucketed by
--     LEAST(COALESCE(c.date, e.created_at), e.created_at)
-- which LEFT JOINs only `calls`. That fixed the call-evidence case but left all
-- non-call evidence bucketing by `e.created_at` (= when the row was inserted
-- into Postgres). For batch-ingested reviews — App Store, Play Store, CSV
-- uploads, etc. — this collapses years of customer history into "this week"
-- on the insight Timeline tab.
--
-- evidence rows can be linked to one of five source tables (see
-- evidence_source_check in 20260513093922_review_upload_tables.sql):
--   1. calls.date
--   2. form_submissions.submitted_at
--   3. sheet_submissions.timestamp
--   4. csv_submissions.submitted_date
--   5. review_submissions.review_date           <-- the case from the bug report
--
-- This migration LEFT JOINs all five source tables (scoped by company_id to
-- keep the planner using the per-company indexes) and buckets by
--     LEAST(COALESCE(<source-date>, e.created_at), e.created_at)
-- where <source-date> is the COALESCE of whichever join populated. We still
-- clamp to `e.created_at` so future-dated upstream rows (clock skew, bad
-- review timestamps) don't escape into "next year"; we still GROUP BY week
-- and filter the window against the bucketed date.
--
-- ROLLBACK
-- --------
-- Re-apply 20260505123000_evidence_weekly_counts_use_earliest_date.sql for the
-- single-insight RPC and 20260510211150_evidence_weekly_counts_batch.sql for
-- the batch RPC.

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
  WITH source_dated AS (
    SELECT
      COALESCE(
        c.date,
        fs.submitted_at,
        ss.timestamp,
        cs.submitted_date,
        rs.review_date,
        e.created_at
      ) AS source_at,
      e.created_at AS inserted_at
    FROM public.evidence e
    LEFT JOIN public.calls c
      ON c.id = e.call_id
     AND c.company_id = e.company_id
    LEFT JOIN public.form_submissions fs
      ON fs.id = e.form_submission_id
     AND fs.company_id = e.company_id
    LEFT JOIN public.sheet_submissions ss
      ON ss.id = e.sheet_submission_id
     AND ss.company_id = e.company_id
    LEFT JOIN public.csv_submissions cs
      ON cs.id = e.csv_submission_id
     AND cs.company_id = e.company_id
    LEFT JOIN public.review_submissions rs
      ON rs.id = e.review_submission_id
     AND rs.company_id = e.company_id
    WHERE e.insight_id = p_insight_id
      AND e.company_id = p_company_id
  ),
  bucketed AS (
    SELECT LEAST(source_at, inserted_at) AS bucket_at
    FROM source_dated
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
  'Returns weekly evidence counts for an insight, bucketed by LEAST(source-date, evidence.created_at) where source-date is the appropriate column from whichever of calls / form_submissions / sheet_submissions / csv_submissions / review_submissions the evidence is linked to. Used by the timeline / trend visualizations.';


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
  WITH source_dated AS (
    SELECT
      e.insight_id AS insight_id,
      COALESCE(
        c.date,
        fs.submitted_at,
        ss.timestamp,
        cs.submitted_date,
        rs.review_date,
        e.created_at
      ) AS source_at,
      e.created_at AS inserted_at
    FROM public.evidence e
    LEFT JOIN public.calls c
      ON c.id = e.call_id
     AND c.company_id = e.company_id
    LEFT JOIN public.form_submissions fs
      ON fs.id = e.form_submission_id
     AND fs.company_id = e.company_id
    LEFT JOIN public.sheet_submissions ss
      ON ss.id = e.sheet_submission_id
     AND ss.company_id = e.company_id
    LEFT JOIN public.csv_submissions cs
      ON cs.id = e.csv_submission_id
     AND cs.company_id = e.company_id
    LEFT JOIN public.review_submissions rs
      ON rs.id = e.review_submission_id
     AND rs.company_id = e.company_id
    WHERE e.company_id = p_company_id
      AND e.insight_id = ANY(p_insight_ids)
  ),
  bucketed AS (
    SELECT insight_id, LEAST(source_at, inserted_at) AS bucket_at
    FROM source_dated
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
  'Batched version of evidence_weekly_counts. Returns (insight_id, week, count) for an array of insight IDs scoped to one company, bucketed by LEAST(source-date, evidence.created_at) across all five evidence source tables. Used by GET /api/v1/insights/timelines.';
