-- ============================================================================
-- Add composite index on form_submissions(company_id, processing_status)
-- ============================================================================
-- The get_call_counts_by_provider RPC filters form_submissions by both
-- company_id and processing_status. Without a composite index, Postgres
-- uses the single-column idx_form_submissions_company index and then does
-- a filter scan for processing_status, which is slow for large tables.
--
-- This mirrors the existing composite indexes on:
--   - calls(company_id, processing_status)
--   - sheet_submissions(company_id, processing_status)
--   - csv_submissions(company_id, processing_status)

CREATE INDEX IF NOT EXISTS idx_form_submissions_company_processing_status
  ON form_submissions(company_id, processing_status);
