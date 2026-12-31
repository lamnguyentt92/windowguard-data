-- ============================================================================
-- ClickUp Integration
-- ============================================================================
-- Adds ClickUp as a new IssueTrackerProvider. ClickUp is a project management
-- tool; tasks + comments are ingested from selected Lists and synthesized into
-- transcript-like text for the insight extraction pipeline.
--
-- Two-step OAuth flow: connect → select Lists → backfill.
-- Read-only access, polling-based (no webhooks in phase 1).
--
-- Primary use case: feature-request Lists → AI-biased classification.
--
-- Dependencies: 20260401000002_asana_integration (provider CHECK pattern)
-- ============================================================================

-- ============================================================================
-- 1. ADD 'clickup' TO PROVIDER CHECK CONSTRAINTS
-- ============================================================================

-- Integrations table
ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack',
    'gmail', 'manual_upload', 'notion', 'asana', 'hubspot', 'clickup'
  ));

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
        'zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack',
        'gmail', 'manual_upload', 'notion', 'asana', 'hubspot', 'clickup'
      ));
  END IF;
END $$;

-- ============================================================================
-- 2. CLICKUP_SOURCES TABLE
-- ============================================================================
-- Tracks which ClickUp Lists are selected for syncing by each company.
-- List is the primary unit of organization (similar to Asana projects).
--
-- ClickUp hierarchy: Workspace (Team) → Space → Folder → List → Task
-- Folders are optional (folderless lists are allowed inside Spaces).

CREATE TABLE IF NOT EXISTS clickup_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- ClickUp hierarchy identifiers
  team_id TEXT NOT NULL,
  team_name TEXT NOT NULL,
  space_id TEXT NOT NULL,
  space_name TEXT NOT NULL,
  folder_id TEXT,
  folder_name TEXT,
  list_id TEXT NOT NULL,
  list_name TEXT NOT NULL,

  -- Sync settings
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  source_purpose TEXT NOT NULL DEFAULT 'feature_requests'
    CHECK (source_purpose IN ('general', 'feature_requests', 'bugs', 'feedback')),
  last_sync_cursor BIGINT,
  last_sync_at TIMESTAMPTZ,

  -- Status
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'inactive', 'error')),
  error_message TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT clickup_sources_company_integration_list_unique
    UNIQUE (company_id, integration_id, list_id)
);

CREATE INDEX IF NOT EXISTS idx_clickup_sources_company ON clickup_sources(company_id);
CREATE INDEX IF NOT EXISTS idx_clickup_sources_integration ON clickup_sources(integration_id);
CREATE INDEX IF NOT EXISTS idx_clickup_sources_sync_enabled
  ON clickup_sources(integration_id, sync_enabled)
  WHERE sync_enabled = true;

COMMENT ON TABLE clickup_sources IS 'ClickUp Lists selected for syncing by company (feature-request-optimized by default)';
COMMENT ON COLUMN clickup_sources.team_id IS 'ClickUp workspace/team ID';
COMMENT ON COLUMN clickup_sources.space_id IS 'ClickUp space ID (parent container for folders + folderless lists)';
COMMENT ON COLUMN clickup_sources.folder_id IS 'ClickUp folder ID (NULL for folderless lists)';
COMMENT ON COLUMN clickup_sources.list_id IS 'ClickUp list ID (primary sync unit)';
COMMENT ON COLUMN clickup_sources.source_purpose IS 'Default feature_requests; drives Agent B classification bias';
COMMENT ON COLUMN clickup_sources.last_sync_cursor IS 'date_updated_gt cursor (ms since epoch) for incremental sync';

-- ============================================================================
-- 3. RLS POLICIES
-- ============================================================================

ALTER TABLE clickup_sources ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'clickup_sources' AND policyname = 'clickup_sources_company_scoped_read') THEN
    CREATE POLICY "clickup_sources_company_scoped_read"
      ON clickup_sources FOR SELECT TO authenticated
      USING (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'clickup_sources' AND policyname = 'clickup_sources_company_scoped_insert') THEN
    CREATE POLICY "clickup_sources_company_scoped_insert"
      ON clickup_sources FOR INSERT TO authenticated
      WITH CHECK (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'clickup_sources' AND policyname = 'clickup_sources_company_scoped_update') THEN
    CREATE POLICY "clickup_sources_company_scoped_update"
      ON clickup_sources FOR UPDATE TO authenticated
      USING (company_id = (SELECT public.company_id()))
      WITH CHECK (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'clickup_sources' AND policyname = 'clickup_sources_company_scoped_delete') THEN
    CREATE POLICY "clickup_sources_company_scoped_delete"
      ON clickup_sources FOR DELETE TO authenticated
      USING (company_id = (SELECT public.company_id()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'clickup_sources' AND policyname = 'clickup_sources_worker_access') THEN
    CREATE POLICY "clickup_sources_worker_access"
      ON clickup_sources AS PERMISSIVE FOR ALL TO service_role
      USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
      WITH CHECK (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid);
  END IF;
END $$;

ALTER TABLE clickup_sources FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 4. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.clickup_sources FROM anon;
REVOKE ALL ON public.clickup_sources FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.clickup_sources TO authenticated;
GRANT ALL ON public.clickup_sources TO service_role;

-- ============================================================================
-- 5. UPDATED_AT TRIGGER
-- ============================================================================

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'handle_clickup_sources_updated_at') THEN
    CREATE TRIGGER handle_clickup_sources_updated_at
      BEFORE UPDATE ON clickup_sources
      FOR EACH ROW
      EXECUTE FUNCTION update_updated_at_column();
  END IF;
END $$;
