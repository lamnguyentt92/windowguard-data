-- Partial composite indexes for the dashboard's "most-recent processed_at"
-- lookups.
--
-- features/dashboard/lib/data.ts (fetchCounts) issues four queries shaped like:
--
--   SELECT processed_at FROM <submissions>
--   WHERE company_id = $1 AND processing_status = 'completed'
--         AND processed_at IS NOT NULL
--   ORDER BY processed_at DESC
--   LIMIT 1
--
-- against form_submissions, sheet_submissions, csv_submissions, and
-- review_submissions. The existing (company_id, processing_status) indexes can
-- locate the matching rows but still have to sort them by processed_at on
-- every cold cache miss. For tenants with many completed submissions this
-- shows up as DB CPU spikes after the dashboard cache TTL expires.
--
-- The partial filter on `processing_status = 'completed'` + non-null
-- processed_at keeps these indexes tiny (typically a few rows per tenant) and
-- exactly matches the query predicate so the planner can use an index-only
-- scan with the DESC ordering already in place.

CREATE INDEX IF NOT EXISTS idx_form_submissions_company_processed_at_desc
  ON form_submissions (company_id, processed_at DESC)
  WHERE processing_status = 'completed' AND processed_at IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_sheet_submissions_company_processed_at_desc
  ON sheet_submissions (company_id, processed_at DESC)
  WHERE processing_status = 'completed' AND processed_at IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_csv_submissions_company_processed_at_desc
  ON csv_submissions (company_id, processed_at DESC)
  WHERE processing_status = 'completed' AND processed_at IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_review_submissions_company_processed_at_desc
  ON review_submissions (company_id, processed_at DESC)
  WHERE processing_status = 'completed' AND processed_at IS NOT NULL;
