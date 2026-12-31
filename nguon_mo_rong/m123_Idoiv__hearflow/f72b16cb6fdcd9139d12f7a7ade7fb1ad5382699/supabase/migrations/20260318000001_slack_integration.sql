-- ============================================================================
-- Migration: Slack Integration
-- Created: 2026-03-18
-- Purpose: Add Slack as an integration provider with channel selection
-- ============================================================================
-- DEPENDENCIES:
--   - integrations table from 20250101000004_integration_tables.sql
--   - companies table from 20250101000003_core_tables.sql
-- ============================================================================

-- ============================================================================
-- 1. UPDATE INTEGRATIONS PROVIDER CONSTRAINT
-- ============================================================================
-- Add 'slack' to the allowed providers list

DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.integrations'::regclass
      AND contype = 'c'
      AND conname = 'integrations_provider_check'
  LOOP
    EXECUTE format('ALTER TABLE public.integrations DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No provider constraint found, will add fresh constraint';
  END IF;
END;
$$;

ALTER TABLE integrations
ADD CONSTRAINT integrations_provider_check
CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase', 'google_meet', 'slack'));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';

-- ============================================================================
-- 2. UPDATE CALLS PROVIDER CONSTRAINT (if exists)
-- ============================================================================
-- Add 'slack' to the calls table provider constraint

DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.calls'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%provider%'
  LOOP
    EXECUTE format('ALTER TABLE public.calls DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped calls constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No calls provider constraint found';
  END IF;
END;
$$;

-- Re-add calls provider constraint with slack included
-- Only if the calls table has a provider column
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'calls' AND column_name = 'provider'
  ) THEN
    EXECUTE 'ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check CHECK (provider IN (''zoom'', ''fireflies'', ''tally'', ''google_sheets'', ''external_supabase'', ''google_meet'', ''slack''))';
  END IF;
END;
$$;

-- ============================================================================
-- 3. SLACK_CHANNELS TABLE
-- ============================================================================
-- Tracks which Slack channels are selected for syncing by each company.
-- Users select specific channels after OAuth, not entire workspace.

CREATE TABLE slack_channels (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- Slack channel identifiers
  external_channel_id TEXT NOT NULL,
  channel_name TEXT NOT NULL,
  channel_type TEXT NOT NULL DEFAULT 'public'
    CHECK (channel_type IN ('public', 'private')),

  -- Sync settings
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  last_sync_at TIMESTAMPTZ,
  last_sync_cursor TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Unique channel per integration
  CONSTRAINT slack_channels_integration_external_unique
    UNIQUE (integration_id, external_channel_id)
);

-- Indexes for slack_channels
CREATE INDEX idx_slack_channels_company ON slack_channels(company_id);
CREATE INDEX idx_slack_channels_integration ON slack_channels(integration_id);
CREATE INDEX idx_slack_channels_sync_enabled
  ON slack_channels(integration_id, sync_enabled)
  WHERE sync_enabled = true;

COMMENT ON TABLE slack_channels IS 'Slack channels selected for syncing by company';
COMMENT ON COLUMN slack_channels.external_channel_id IS 'Slack channel ID (C...)';
COMMENT ON COLUMN slack_channels.channel_type IS 'Channel visibility: public or private';
COMMENT ON COLUMN slack_channels.sync_enabled IS 'Whether this channel should be synced';
COMMENT ON COLUMN slack_channels.last_sync_cursor IS 'Cursor for incremental message fetch';

-- ============================================================================
-- 4. RLS POLICIES
-- ============================================================================

ALTER TABLE slack_channels ENABLE ROW LEVEL SECURITY;

-- Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "slack_channels_company_scoped_read"
  ON slack_channels FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "slack_channels_company_scoped_insert"
  ON slack_channels FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "slack_channels_company_scoped_update"
  ON slack_channels FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "slack_channels_company_scoped_delete"
  ON slack_channels FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "slack_channels_worker_access"
  ON slack_channels AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner
ALTER TABLE slack_channels FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 5. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.slack_channels FROM anon;
REVOKE ALL ON public.slack_channels FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.slack_channels TO authenticated;
GRANT ALL ON public.slack_channels TO service_role;

-- ============================================================================
-- 6. UPDATED_AT TRIGGER
-- ============================================================================

CREATE TRIGGER set_slack_channels_updated_at
  BEFORE UPDATE ON slack_channels
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
