-- Defense-in-depth: include company_id in the unique constraint
-- to prevent cross-tenant channel duplication if RLS is ever bypassed.

ALTER TABLE slack_channels
  DROP CONSTRAINT IF EXISTS slack_channels_integration_external_unique;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'slack_channels_company_integration_channel_unique'
  ) THEN
    ALTER TABLE slack_channels
      ADD CONSTRAINT slack_channels_company_integration_channel_unique
        UNIQUE (company_id, integration_id, external_channel_id);
  END IF;
END $$;

-- Fix partial index: remove sync_enabled from index columns since it's in WHERE clause
DROP INDEX IF EXISTS idx_slack_channels_sync_enabled;
CREATE INDEX idx_slack_channels_sync_enabled
  ON slack_channels(integration_id)
  WHERE sync_enabled = true;
