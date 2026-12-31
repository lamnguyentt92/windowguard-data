-- Add skip_reason column to calls so we can distinguish different skip causes
-- (e.g. insight_quota_exhausted vs transcript_too_short) without parsing metadata.
--
-- Driven by:
--   - CheckInsightQuotaStep now short-circuits the pipeline when a company
--     has exhausted its monthly insight quota, marking the call as 'skipped'
--     with a typed reason instead of burning LLM spend and marking it
--     'extraction_failed'.
--   - metricsCollection uses this column to count quota-skipped calls as a
--     separate signal from genuine extraction failures.
--   - The /api/v1/billing/usage endpoint and UI QuotaBanner read the same
--     quota to surface the state to the user.

ALTER TABLE calls
  ADD COLUMN IF NOT EXISTS skip_reason TEXT;

COMMENT ON COLUMN calls.skip_reason IS
  'When processing_status = ''skipped'', describes why the pipeline stopped early. '
  'Known values: insight_quota_exhausted, transcript_too_short, no_transcript, '
  'not_found, lock_contention, status_changed_during_extraction. '
  'Populated by PostgresCallRepository.markSkipped().';
