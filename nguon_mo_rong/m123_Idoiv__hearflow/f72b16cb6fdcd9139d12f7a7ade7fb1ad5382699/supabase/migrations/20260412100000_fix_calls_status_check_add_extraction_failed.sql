-- Fix calls_processing_status_check: restore 'extraction_failed' status
--
-- Migration 20260410100003 replaced the CHECK constraint to add 'deferred'
-- but accidentally dropped 'extraction_failed', which is actively used by:
--   - callRepository.markExtractionFailed()
--   - process.ts error handling paths
--   - submission-lock.ts queries
--   - metricsCollection.ts status counts

ALTER TABLE calls
  DROP CONSTRAINT IF EXISTS calls_processing_status_check;

ALTER TABLE calls
  ADD CONSTRAINT calls_processing_status_check
    CHECK (processing_status IN (
      'pending',
      'processing',
      'completed',
      'failed',
      'skipped',
      'extraction_failed',
      'deferred'
    ));
