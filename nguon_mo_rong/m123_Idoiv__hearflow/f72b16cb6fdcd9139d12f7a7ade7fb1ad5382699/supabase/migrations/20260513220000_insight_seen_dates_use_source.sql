-- insights.first_seen_at / insights.last_seen_at: derive from evidence source
-- dates (call, form, sheet, csv, review submissions) instead of evidence
-- ingestion time (`evidence.created_at`).
--
-- Background
-- ----------
-- The previous trigger (`update_insight_frequency` in
-- 20260221000002_performance_fixes.sql) updated `last_seen_at = MAX(evidence.created_at)`
-- and left `first_seen_at` immutable at its row-creation default (`now()`).
-- That was correct when call evidence was the only source and call.date was
-- close to ingestion time. With batch-ingested reviews (App Store, Play Store,
-- CSV, etc.), the same insight can have evidence with `evidence.created_at` of
-- today but actual review dates spanning years. The detail panel then shows
-- "First Seen: today" and "Last Seen: today" on an insight whose underlying
-- customer reports span months — which is misleading and contradicts the
-- evidence list directly below the header.
--
-- This migration:
--   1. Rewrites `update_insight_frequency()` to compute first/last seen from
--      `LEAST(COALESCE(<source-date>, e.created_at), e.created_at)` across all
--      five evidence source tables (calls, form/sheet/csv/review_submissions).
--      Same "bucket_at" expression used by `evidence_weekly_counts_batch`
--      (20260513210000_evidence_weekly_counts_use_source_date.sql).
--   2. Backfills every existing insight with the same computation so the UI
--      reflects the correct dates immediately, not just on the next evidence
--      mutation.
--
-- Notes on the new semantics of `first_seen_at`:
--   - Previously: "when we created the insight row" (immutable).
--   - Now: "earliest source date among current evidence" — moves backward when
--     older evidence is added (e.g. backfilling old reviews), moves forward
--     when the oldest evidence is deleted. This matches the UI's "First Seen"
--     label, which users read as "when the customer first reported this."
--
-- ROLLBACK
-- --------
-- Re-apply the 20260221000002_performance_fixes.sql definition of
-- `update_insight_frequency()` and leave `first_seen_at` as-is. The previously
-- backfilled values cannot be restored from the function definition alone;
-- they would have to come from a pre-migration backup.

-- ============================================================================
-- 1. Rewrite the trigger
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_frequency()
RETURNS TRIGGER
SET search_path = public
AS $$
DECLARE
  v_insight_id uuid;
  v_affected_ids uuid[];
BEGIN
  IF current_setting('app.skip_evidence_trigger', true) = 'true' THEN
    RETURN NULL;
  END IF;

  v_affected_ids := ARRAY[]::uuid[];

  IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
    SELECT array_agg(DISTINCT ne.insight_id)
    INTO v_affected_ids
    FROM new_evidence ne
    WHERE ne.insight_id IS NOT NULL;
  END IF;

  IF TG_OP = 'DELETE' OR TG_OP = 'UPDATE' THEN
    v_affected_ids := v_affected_ids || (
      SELECT COALESCE(array_agg(DISTINCT oe.insight_id), ARRAY[]::uuid[])
      FROM old_evidence oe
      WHERE oe.insight_id IS NOT NULL
    );
  END IF;

  FOR v_insight_id IN
    SELECT DISTINCT u FROM unnest(v_affected_ids) AS u
    WHERE u IS NOT NULL
  LOOP
    WITH bucketed AS (
      SELECT
        LEAST(
          COALESCE(
            c.date,
            fs.submitted_at,
            ss.timestamp,
            cs.submitted_date,
            rs.review_date,
            e.created_at
          ),
          e.created_at
        ) AS bucket_at,
        e.call_id,
        e.crm_account_id
      FROM evidence e
      LEFT JOIN calls c
        ON c.id = e.call_id
       AND c.company_id = e.company_id
      LEFT JOIN form_submissions fs
        ON fs.id = e.form_submission_id
       AND fs.company_id = e.company_id
      LEFT JOIN sheet_submissions ss
        ON ss.id = e.sheet_submission_id
       AND ss.company_id = e.company_id
      LEFT JOIN csv_submissions cs
        ON cs.id = e.csv_submission_id
       AND cs.company_id = e.company_id
      LEFT JOIN review_submissions rs
        ON rs.id = e.review_submission_id
       AND rs.company_id = e.company_id
      WHERE e.insight_id = v_insight_id
    ),
    metrics AS (
      SELECT
        COUNT(*) AS evidence_cnt,
        COUNT(DISTINCT call_id) AS call_cnt,
        COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) AS account_cnt,
        MIN(bucket_at) AS first_seen,
        MAX(bucket_at) AS last_seen
      FROM bucketed
    )
    UPDATE insights i SET
      evidence_count = m.evidence_cnt,
      call_count = m.call_cnt,
      account_count = m.account_cnt,
      frequency_score = compute_frequency_score(m.evidence_cnt, m.call_cnt, m.account_cnt),
      first_seen_at = COALESCE(m.first_seen, i.first_seen_at),
      last_seen_at = COALESCE(m.last_seen, i.last_seen_at),
      updated_at = NOW()
    FROM metrics m
    WHERE i.id = v_insight_id;
  END LOOP;

  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION update_insight_frequency() IS
  'Statement-level trigger that updates insight metrics (evidence/call/account counts, frequency score, first/last seen) when evidence changes. first_seen_at and last_seen_at are derived from LEAST(source-date, evidence.created_at) across all five evidence source tables, so they reflect actual customer activity (when a call happened, a review was written, etc.) rather than ingestion time.';

-- ============================================================================
-- 2. Backfill existing insights
-- ============================================================================
-- One-shot update so existing dashboards reflect the corrected dates without
-- waiting for the next evidence mutation. Uses the same bucket expression as
-- the trigger above. NULL min/max is possible for insights with no current
-- evidence (e.g. all evidence deleted) — COALESCE preserves the existing
-- column value in that case.
--
-- The trigger is bypassed during this update by setting `app.skip_evidence_trigger`
-- — even though we're updating `insights` not `evidence`, the
-- `evidence_frequency_trigger_*` triggers fire on `evidence` and won't be
-- triggered by this update. We don't need the bypass here, but keep this
-- migration self-contained for clarity.

WITH bucketed AS (
  SELECT
    e.insight_id,
    e.company_id,
    LEAST(
      COALESCE(
        c.date,
        fs.submitted_at,
        ss.timestamp,
        cs.submitted_date,
        rs.review_date,
        e.created_at
      ),
      e.created_at
    ) AS bucket_at
  FROM evidence e
  LEFT JOIN calls c
    ON c.id = e.call_id
   AND c.company_id = e.company_id
  LEFT JOIN form_submissions fs
    ON fs.id = e.form_submission_id
   AND fs.company_id = e.company_id
  LEFT JOIN sheet_submissions ss
    ON ss.id = e.sheet_submission_id
   AND ss.company_id = e.company_id
  LEFT JOIN csv_submissions cs
    ON cs.id = e.csv_submission_id
   AND cs.company_id = e.company_id
  LEFT JOIN review_submissions rs
    ON rs.id = e.review_submission_id
   AND rs.company_id = e.company_id
  WHERE e.insight_id IS NOT NULL
),
per_insight AS (
  SELECT
    insight_id,
    company_id,
    MIN(bucket_at) AS first_seen,
    MAX(bucket_at) AS last_seen
  FROM bucketed
  GROUP BY insight_id, company_id
)
UPDATE insights i
SET
  first_seen_at = COALESCE(p.first_seen, i.first_seen_at),
  last_seen_at = COALESCE(p.last_seen, i.last_seen_at),
  updated_at = NOW()
FROM per_insight p
WHERE i.id = p.insight_id
  AND i.company_id = p.company_id
  AND (
    -- only touch rows whose computed dates differ from what's stored —
    -- avoids a no-op write storm on insights that were already correct
    -- (call-only insights tend to be).
    i.first_seen_at IS DISTINCT FROM p.first_seen
    OR i.last_seen_at IS DISTINCT FROM p.last_seen
  );
