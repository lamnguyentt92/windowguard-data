-- Add fencing token column to calls table for Phase 3 write verification.
--
-- The submission tables (form_submissions, sheet_submissions, csv_submissions)
-- already use processing_claim_token to prevent stale-lock races.
-- The calls table lacked this, creating a narrow window where:
--   1. Worker A acquires lock → processing_status = 'processing'
--   2. Worker A runs Phase 2 (AI extraction, 30-60s)
--   3. reconcileStuckCalls resets call to 'pending' after stale threshold
--   4. Worker B re-acquires lock → processing_status = 'processing'
--   5. Worker A enters Phase 3, sees status = 'processing' (from Worker B), proceeds
--   6. Both workers write insights → duplicates
--
-- With a claim token, Phase 3 verifies it still holds the original lock.

ALTER TABLE public.calls
  ADD COLUMN IF NOT EXISTS processing_claim_token UUID DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS processing_claim_expires_at TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN public.calls.processing_claim_token IS
  'Fencing token set by acquireProcessingLock; verified in Phase 3 before writes.';
COMMENT ON COLUMN public.calls.processing_claim_expires_at IS
  'Expiration time for the processing claim; used by stale lock recovery.';
