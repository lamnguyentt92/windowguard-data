-- Add 'deferred' processing status and retry_after column to calls table
-- Required by AI budget deferral (callRepository.markDeferred) and
-- reconcileStuckCalls schedule (scenario 3: deferred retry recovery)

-- 1. Add retry_after column
ALTER TABLE calls
  ADD COLUMN IF NOT EXISTS retry_after TIMESTAMPTZ;

COMMENT ON COLUMN calls.retry_after IS
  'When a deferred call should be retried (set by AI budget deferral, cleared on recovery).';

-- 2. Replace the processing_status CHECK to include "deferred"
ALTER TABLE calls
  DROP CONSTRAINT IF EXISTS calls_processing_status_check;

ALTER TABLE calls
  ADD CONSTRAINT calls_processing_status_check
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'deferred'));

-- 3. Index for deferred recovery query in reconcileStuckCalls
CREATE INDEX IF NOT EXISTS idx_calls_deferred_retry
  ON calls (company_id, processing_status, retry_after)
  WHERE processing_status = 'deferred' AND retry_after IS NOT NULL;
