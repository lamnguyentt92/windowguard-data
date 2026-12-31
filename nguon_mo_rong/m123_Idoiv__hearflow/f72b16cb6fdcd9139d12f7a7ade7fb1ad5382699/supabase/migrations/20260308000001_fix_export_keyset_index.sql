-- Fix: CSV export keyset pagination was using call_count (always 0 for
-- non-call evidence sources like Google Sheets and Tally).
-- Switch to evidence_count which counts ALL evidence regardless of source.
DROP INDEX IF EXISTS idx_insights_keyset_export;

CREATE INDEX idx_insights_keyset_export
ON insights (company_id, status, evidence_count DESC, id ASC)
WHERE pending_dedup = false;
