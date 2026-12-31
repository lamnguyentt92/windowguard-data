-- ============================================================================
-- Add composite index on sheet_submissions(company_id, processing_status)
-- ============================================================================
-- Problem: get_call_counts_by_provider RPC filters sheet_submissions by both
-- company_id AND processing_status, but only separate single-column indexes
-- exist (idx_sheet_submissions_company, idx_sheet_submissions_status).
-- PostgreSQL cannot efficiently satisfy both predicates, causing slow scans
-- on companies with large sheet_submissions volumes.
--
-- Fix: Add a composite index matching the RPC's WHERE clause, consistent with
-- the pattern already used by calls, form_submissions, and csv_submissions.
--
-- USE CONCURRENTLY in production (not supported inside transactions).
-- Supabase migrations run inside transactions, so we use plain CREATE INDEX
-- here. For production, run manually:
--   CREATE INDEX CONCURRENTLY idx_sheet_submissions_company_processing_status
--     ON sheet_submissions(company_id, processing_status);

CREATE INDEX IF NOT EXISTS idx_sheet_submissions_company_processing_status
  ON sheet_submissions(company_id, processing_status);
