-- ============================================================================
-- Granola Integration
-- ============================================================================
-- Adds Granola as a new TranscriptProvider. Granola is an AI meeting notes
-- app: each "note" is a meeting with AI summary and (optionally) a
-- speaker-labelled transcript. Auth is API-key based (Bearer "grn_*").
--
-- One-step connect flow (paste API key → backfill starts immediately),
-- mirroring Fireflies. No new tables: notes are stored in `calls` with
-- provider = 'granola'.
--
-- Dependencies: 20260423130000_fix_integrations_zendesk_provider (the latest
-- migration that owns both provider CHECK constraints).
-- ============================================================================

-- Integrations table
ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fireflies', 'gmail', 'google_meet', 'google_sheets',
    'granola', 'hubspot', 'manual_upload', 'notion', 'slack', 'tally',
    'zendesk', 'zoom'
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
        'granola', 'hubspot', 'manual_upload', 'notion', 'slack', 'tally',
        'zendesk', 'zoom'
      ));
  END IF;
END $$;

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
