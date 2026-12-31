-- ============================================================================
-- Asana Integration
-- ============================================================================
-- Adds Asana as the first IssueTrackerProvider. Asana is a project management
-- tool; tasks + comments are ingested and synthesized into transcript-like text
-- for the insight extraction pipeline.
--
-- Two-step OAuth flow: connect → select projects → backfill.
-- Read-only access, polling-based (no webhooks).
--
-- Dependencies: 20260327000000 (current provider CHECK), moddatetime extension
-- ============================================================================

-- ============================================================================
-- 1. ADD 'asana' TO PROVIDER CHECK CONSTRAINTS
-- ============================================================================

-- Integrations table
ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload', 'notion', 'asana'));

-- Calls table
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE table_name = 'calls' AND constraint_name = 'calls_provider_check'
  ) THEN
    ALTER TABLE calls DROP CONSTRAINT calls_provider_check;
    ALTER TABLE calls ADD CONSTRAINT calls_provider_check
      CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload', 'notion', 'asana'));
  END IF;
END $$;

-- ============================================================================
-- 2. ASANA_SOURCES TABLE
-- ============================================================================
-- Tracks which Asana projects are selected for syncing by each company.
-- Users select specific projects after OAuth, similar to Slack channels.

CREATE TABLE IF NOT EXISTS asana_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- Asana project identifiers
  project_gid TEXT NOT NULL,
  project_name TEXT NOT NULL,
  workspace_gid TEXT NOT NULL,

  -- Sync settings
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  last_sync_at TIMESTAMPTZ,
  last_sync_cursor TEXT,

  -- Status
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'inactive', 'error')),
  error_message TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Defense-in-depth: include company_id in unique constraint
  CONSTRAINT asana_sources_company_integration_project_unique
    UNIQUE (company_id, integration_id, project_gid)
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_asana_sources_company ON asana_sources(company_id);
CREATE INDEX IF NOT EXISTS idx_asana_sources_integration ON asana_sources(integration_id);
CREATE INDEX IF NOT EXISTS idx_asana_sources_sync_enabled
  ON asana_sources(integration_id, sync_enabled)
  WHERE sync_enabled = true;

-- Comments
COMMENT ON TABLE asana_sources IS 'Asana projects selected for syncing by company';
COMMENT ON COLUMN asana_sources.project_gid IS 'Asana project GID from API';
COMMENT ON COLUMN asana_sources.workspace_gid IS 'Asana workspace GID the project belongs to';
COMMENT ON COLUMN asana_sources.sync_enabled IS 'Whether this project should be synced';
COMMENT ON COLUMN asana_sources.last_sync_cursor IS 'modified_since cursor for incremental task fetch';

-- ============================================================================
-- 3. RLS POLICIES
-- ============================================================================

ALTER TABLE asana_sources ENABLE ROW LEVEL SECURITY;

-- Authenticated user policies (uses company_id() from JWT)
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'asana_sources' AND policyname = 'asana_sources_company_scoped_read') THEN
    CREATE POLICY "asana_sources_company_scoped_read"
      ON asana_sources FOR SELECT TO authenticated
      USING (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'asana_sources' AND policyname = 'asana_sources_company_scoped_insert') THEN
    CREATE POLICY "asana_sources_company_scoped_insert"
      ON asana_sources FOR INSERT TO authenticated
      WITH CHECK (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'asana_sources' AND policyname = 'asana_sources_company_scoped_update') THEN
    CREATE POLICY "asana_sources_company_scoped_update"
      ON asana_sources FOR UPDATE TO authenticated
      USING (company_id = (SELECT public.company_id()))
      WITH CHECK (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'asana_sources' AND policyname = 'asana_sources_company_scoped_delete') THEN
    CREATE POLICY "asana_sources_company_scoped_delete"
      ON asana_sources FOR DELETE TO authenticated
      USING (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'asana_sources' AND policyname = 'asana_sources_worker_access') THEN
    CREATE POLICY "asana_sources_worker_access"
      ON asana_sources AS PERMISSIVE FOR ALL TO service_role
      USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
      WITH CHECK (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid);
  END IF;
END $$;

-- Force RLS for table owner
ALTER TABLE asana_sources FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 4. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.asana_sources FROM anon;
REVOKE ALL ON public.asana_sources FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.asana_sources TO authenticated;
GRANT ALL ON public.asana_sources TO service_role;

-- ============================================================================
-- 5. UPDATED_AT TRIGGER
-- ============================================================================

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'handle_asana_sources_updated_at') THEN
    CREATE TRIGGER handle_asana_sources_updated_at
      BEFORE UPDATE ON asana_sources
      FOR EACH ROW
      EXECUTE FUNCTION update_updated_at_column();
  END IF;
END $$;
