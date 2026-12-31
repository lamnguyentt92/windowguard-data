-- ============================================================================
-- Zendesk Integration
-- ============================================================================
-- Adds Zendesk as a TranscriptProvider. Customer support tickets are ingested
-- and synthesized into transcript-like text for the insight extraction pipeline.
--
-- Supports two auth modes (both stored in encrypted credentials):
--   1. OAuth 2.0 (preferred)
--   2. API token + subdomain + email (fallback)
--
-- One-step connection: connect -> immediate 90-day backfill.
-- Weekly polling aligned with existing scheduled ingestion cadence.
-- Optional tag/group filter configuration stored in integration metadata.
--
-- Dependencies: 20260405000001_fix_integrations_hubspot_provider.sql
-- ============================================================================

-- ============================================================================
-- 1. ADD 'zendesk' TO PROVIDER CHECK CONSTRAINTS
-- ============================================================================

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'fireflies', 'gmail', 'google_meet', 'google_sheets',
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
        'zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet',
        'slack', 'gmail', 'manual_upload', 'notion', 'asana', 'hubspot', 'zendesk'
      ));
  END IF;
END $$;

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. Zendesk added for support ticket ingestion.';
