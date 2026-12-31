-- ============================================================================
-- Fathom Integration
-- ============================================================================
-- Adds Fathom (https://fathom.video) as a new TranscriptProvider. Fathom is
-- a meeting recording / transcription tool. Auth is OAuth 2.0 marketplace
-- app. Ingest is a two-step flow per recording: `GET /external/v1/meetings`
-- returns metadata only, then `GET /recordings/{id}/transcript` and
-- `GET /recordings/{id}/summary` are fetched per item. The legacy
-- `include_transcript` / `include_summary` flags on `/meetings` are
-- "Unavailable for OAuth connected apps" and Fathom returns 400 if sent.
--
-- One-step OAuth connect flow (no follow-up resource selection step). No
-- new tables: meetings are stored in `calls` with provider = 'fathom'.
--
-- Dependencies: 20260426210917_granola_integration (the previous migration
-- that owns both provider CHECK constraints).
-- ============================================================================

-- Integrations table
ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fathom', 'fireflies', 'gmail', 'google_meet',
    'google_sheets', 'granola', 'hubspot', 'manual_upload', 'notion', 'slack',
    'tally', 'zendesk', 'zoom'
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
        'asana', 'clickup', 'fathom', 'fireflies', 'gmail', 'google_meet',
        'google_sheets', 'granola', 'hubspot', 'manual_upload', 'notion', 'slack',
        'tally', 'zendesk', 'zoom'
      ));
  END IF;
END $$;

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
