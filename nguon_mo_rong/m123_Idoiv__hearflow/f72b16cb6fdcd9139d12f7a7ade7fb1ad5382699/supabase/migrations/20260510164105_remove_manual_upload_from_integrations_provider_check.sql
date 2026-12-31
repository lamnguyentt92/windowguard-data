-- Remove manual_upload from integrations.provider CHECK constraint.
--
-- manual_upload rows are written only to calls.provider. Keeping it in
-- integrations_provider_check masked manifest/DB drift because the provider
-- checker treated "extra" providers as harmless.
--
-- ROLLBACK: Recreate integrations_provider_check with manual_upload included.

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;

ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fathom', 'fireflies', 'gmail', 'google_meet',
    'google_sheets', 'granola', 'hubspot', 'notion', 'slack', 'tally',
    'zendesk', 'zoom'
  ));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. Excludes calls-only manual_upload; see provider manifest dbProviderColumn.';

-- Keep calls.provider aligned with the manifest's calls-capable providers.
ALTER TABLE calls
  DROP CONSTRAINT IF EXISTS calls_provider_check;

ALTER TABLE calls
  ADD CONSTRAINT calls_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fathom', 'fireflies', 'gmail', 'google_meet',
    'google_sheets', 'granola', 'hubspot', 'manual_upload', 'notion', 'slack',
    'tally', 'zendesk', 'zoom'
  ));

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. Includes calls-only manual_upload; excludes csv_upload because CSV does not write provider.';
