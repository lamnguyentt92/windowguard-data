-- Add metadata JSONB column to calls table
-- Required by reconcile-stuck-calls schedule for tracking reconciliation attempts
-- (reconcile_attempts, last_reconcile_at, reconciled_from_status).
-- Mirrors the pattern used by integrations table metadata column.

ALTER TABLE calls
  ADD COLUMN IF NOT EXISTS metadata JSONB DEFAULT '{}'::JSONB;

COMMENT ON COLUMN calls.metadata IS
  'Extensible JSONB bag for operational metadata (reconcile_attempts, last_reconcile_at, etc.)';
