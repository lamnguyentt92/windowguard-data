-- ============================================================================
-- Migration: Notion Integration
-- Created: 2026-03-29
-- Purpose: Add Notion as an integration provider with page selection
-- ============================================================================
-- DEPENDENCIES:
--   - integrations table from 20250101000004_integration_tables.sql
--   - companies table from 20250101000003_core_tables.sql
--   - Latest provider constraint from 20260327000000_remove_external_supabase_provider.sql
-- ============================================================================

-- ============================================================================
-- 1. UPDATE INTEGRATIONS PROVIDER CONSTRAINT
-- ============================================================================
-- Add 'notion' to the allowed providers list

ALTER TABLE public.integrations DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE public.integrations ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload', 'notion'))
  NOT VALID;
ALTER TABLE public.integrations VALIDATE CONSTRAINT integrations_provider_check;

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';

-- ============================================================================
-- 2. UPDATE CALLS PROVIDER CONSTRAINT
-- ============================================================================
-- Add 'notion' to the calls table provider constraint

ALTER TABLE public.calls DROP CONSTRAINT IF EXISTS calls_provider_check;
ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload', 'notion'))
  NOT VALID;
ALTER TABLE public.calls VALIDATE CONSTRAINT calls_provider_check;

-- ============================================================================
-- 3. NOTION_SOURCES TABLE
-- ============================================================================
-- Stores configuration for selected Notion pages.
-- Each source tracks a specific page for content extraction.

CREATE TABLE notion_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- Notion page identification
  page_id TEXT NOT NULL,
  page_title TEXT,
  page_url TEXT,

  -- Sync tracking
  last_edited_time TIMESTAMPTZ,
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  last_sync_at TIMESTAMPTZ,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Defense-in-depth: include company_id in unique constraint
  CONSTRAINT notion_sources_unique_page
    UNIQUE (company_id, integration_id, page_id)
);

-- Indexes for notion_sources
CREATE INDEX idx_notion_sources_company ON notion_sources(company_id);
CREATE INDEX idx_notion_sources_integration_enabled
  ON notion_sources(integration_id)
  WHERE sync_enabled = true;

COMMENT ON TABLE notion_sources IS 'Notion pages selected for syncing by company';
COMMENT ON COLUMN notion_sources.page_id IS 'Notion page ID';
COMMENT ON COLUMN notion_sources.page_title IS 'Cached page title for display';
COMMENT ON COLUMN notion_sources.page_url IS 'Notion page URL for reference';
COMMENT ON COLUMN notion_sources.last_edited_time IS 'Last edited time from Notion API (incremental sync watermark)';
COMMENT ON COLUMN notion_sources.sync_enabled IS 'Whether this page should be synced';

-- ============================================================================
-- 4. RLS POLICIES
-- ============================================================================

ALTER TABLE notion_sources ENABLE ROW LEVEL SECURITY;

-- Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "notion_sources_company_scoped_read"
  ON notion_sources FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "notion_sources_company_scoped_insert"
  ON notion_sources FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "notion_sources_company_scoped_update"
  ON notion_sources FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "notion_sources_company_scoped_delete"
  ON notion_sources FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "notion_sources_worker_access"
  ON notion_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner
ALTER TABLE notion_sources FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 5. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.notion_sources FROM anon;
REVOKE ALL ON public.notion_sources FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.notion_sources TO authenticated;
GRANT ALL ON public.notion_sources TO service_role;

-- ============================================================================
-- 6. UPDATED_AT TRIGGER
-- ============================================================================

CREATE TRIGGER set_notion_sources_updated_at
  BEFORE UPDATE ON notion_sources
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
