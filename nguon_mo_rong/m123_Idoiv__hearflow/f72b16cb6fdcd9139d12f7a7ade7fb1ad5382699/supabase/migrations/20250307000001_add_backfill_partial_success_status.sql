-- Add 'partial_success' to backfill_status CHECK constraint.
-- partial_success means the backfill ran but some items failed to process.
-- Incremental sync should still proceed for partial_success integrations,
-- but last_sync_at is NOT set so the next sync covers the widest window.

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_backfill_status_check;

ALTER TABLE integrations
  ADD CONSTRAINT integrations_backfill_status_check
    CHECK (backfill_status IN ('pending', 'in_progress', 'completed', 'partial_success', 'failed'));

COMMENT ON COLUMN integrations.backfill_status
  IS 'Status of historical data import: pending, in_progress, completed, partial_success, failed';
