-- ============================================================================
-- Migration: Make integrations.credentials nullable for soft-delete support
-- ============================================================================
-- The soft-delete (disconnect) flow sets credentials = NULL to clear sensitive
-- data while preserving the integration row and its historical relationships
-- (sources, submissions, evidence, insights). When the user reconnects, the
-- OAuth callback upserts fresh credentials back onto the same row.
--
-- Previously the column was NOT NULL, which caused soft-delete to crash with:
--   23502: null value in column "credentials" violates not-null constraint
-- ============================================================================

ALTER TABLE integrations ALTER COLUMN credentials DROP NOT NULL;

-- Add a CHECK constraint: active integrations MUST have credentials
-- (prevents accidentally activating an integration without credentials)
ALTER TABLE integrations
  ADD CONSTRAINT chk_active_has_credentials
  CHECK (status != 'active' OR credentials IS NOT NULL);

COMMENT ON CONSTRAINT chk_active_has_credentials ON integrations IS
  'Active integrations must have credentials. Inactive (soft-deleted) rows may have NULL credentials.';
