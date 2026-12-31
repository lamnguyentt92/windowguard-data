-- ============================================================================
-- Fix: Re-add 'hubspot' to integrations provider CHECK constraint
-- Created: 2026-04-05
-- ============================================================================
-- The Notion migration (20260329100000) and Asana migration (20260401000002)
-- each replaced the integrations_provider_check constraint but omitted
-- 'hubspot', which had been added in 20260317000001_add_hubspot_provider.sql.
--
-- This migration restores 'hubspot' to the integrations provider list.
-- The calls table already includes 'hubspot' (added in 20260404100000).
-- ============================================================================

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;

ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'fireflies', 'gmail', 'google_meet', 'google_sheets',
    'hubspot', 'manual_upload', 'notion', 'slack', 'tally', 'zoom'
  ));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';

-- ============================================================================
-- WARNING FOR FUTURE MIGRATIONS:
-- When adding a new provider, you must DROP and re-ADD this constraint with
-- the FULL list of providers. If multiple migrations touch this constraint
-- in the same release, only the last one wins — and earlier providers can be
-- silently dropped. Always copy the complete list from THIS migration (or the
-- latest one) and append the new provider. Consider grepping for
-- integrations_provider_check across all migrations to verify.
-- ============================================================================
