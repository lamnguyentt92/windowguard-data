-- ============================================================================
-- Fix: Re-add 'zendesk' to integrations/calls provider CHECK constraints
-- Created: 2026-04-23
-- ============================================================================
-- The ClickUp migration (20260420200000_clickup_integration.sql) replaced both
-- provider check constraints but omitted 'zendesk', which had been added in
-- 20260416000001_zendesk_integration.sql. Attempting to upsert a Zendesk
-- integration now fails with:
--   new row for relation "integrations" violates check constraint
--   "integrations_provider_check"
--
-- This migration restores the full provider list (including both 'zendesk'
-- and 'clickup') on the integrations and calls tables.
--
-- See WARNING at the bottom of 20260405000001_fix_integrations_hubspot_provider.sql
-- for the recurring pitfall this migration fixes.
-- ============================================================================

-- Integrations table
ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fireflies', 'gmail', 'google_meet', 'google_sheets',
    'hubspot', 'manual_upload', 'notion', 'slack', 'tally', 'zendesk', 'zoom'
  ));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';

-- Calls table
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE table_name = 'calls' AND constraint_name = 'calls_provider_check'
  ) THEN
    ALTER TABLE calls DROP CONSTRAINT calls_provider_check;
    ALTER TABLE calls ADD CONSTRAINT calls_provider_check
      CHECK (provider IN (
        'asana', 'clickup', 'fireflies', 'gmail', 'google_meet', 'google_sheets',
        'hubspot', 'manual_upload', 'notion', 'slack', 'tally', 'zendesk', 'zoom'
      ));
  END IF;
END $$;

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
