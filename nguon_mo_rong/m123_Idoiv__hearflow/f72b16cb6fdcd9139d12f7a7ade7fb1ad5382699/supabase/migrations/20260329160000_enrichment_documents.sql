-- ============================================================================
-- Migration: Create enrichment_documents table
-- Created: 2026-03-29
-- Purpose: Stores synthesized Notion page content used as enrichment context
--          in the RAG pipeline. Enrichment documents are injected into AI
--          prompts to improve insight extraction quality.
-- ============================================================================
-- DEPENDENCIES:
--   - companies table from 20250101000003_core_tables.sql
--   - integrations table from 20250101000004_integration_tables.sql
--   - notion_sources table from 20260329100000_notion_integration.sql
--   - notion_sources.purpose from 20260329150000_notion_sources_add_purpose.sql
-- ============================================================================
-- ROLLBACK:
--   DROP TABLE IF EXISTS enrichment_documents;
-- ============================================================================

-- ============================================================================
-- 1. CREATE TABLE
-- ============================================================================

CREATE TABLE enrichment_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,
  notion_source_id UUID NOT NULL REFERENCES notion_sources(id) ON DELETE CASCADE,

  -- Source identification (for upsert dedup)
  external_id TEXT NOT NULL,
  title TEXT,
  content TEXT NOT NULL,
  content_hash TEXT,
  source_url TEXT,

  -- Sync state
  last_synced_at TIMESTAMPTZ,
  sync_enabled BOOLEAN NOT NULL DEFAULT true,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Defense-in-depth: include company_id in unique constraint
  CONSTRAINT enrichment_documents_unique_source
    UNIQUE (company_id, integration_id, external_id)
);

-- ============================================================================
-- 2. INDEXES
-- ============================================================================

CREATE INDEX idx_enrichment_documents_company
  ON enrichment_documents(company_id);

CREATE INDEX idx_enrichment_documents_company_active
  ON enrichment_documents(company_id)
  WHERE sync_enabled = true;

CREATE INDEX idx_enrichment_documents_integration
  ON enrichment_documents(integration_id);

-- ============================================================================
-- 3. COMMENTS
-- ============================================================================

COMMENT ON TABLE enrichment_documents
  IS 'Notion pages selected as enrichment sources — content is injected into RAG context during insight extraction';
COMMENT ON COLUMN enrichment_documents.external_id
  IS 'Notion page ID — used for upsert dedup on sync';
COMMENT ON COLUMN enrichment_documents.content
  IS 'Synthesized page content (plain text)';
COMMENT ON COLUMN enrichment_documents.content_hash
  IS 'SHA-256 hash of content — skip update if unchanged';
COMMENT ON COLUMN enrichment_documents.source_url
  IS 'Notion page URL for reference';
COMMENT ON COLUMN enrichment_documents.sync_enabled
  IS 'Whether this document should be included in RAG context';

-- ============================================================================
-- 4. RLS POLICIES
-- ============================================================================

ALTER TABLE enrichment_documents ENABLE ROW LEVEL SECURITY;

-- Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "enrichment_documents_company_scoped_read"
  ON enrichment_documents FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "enrichment_documents_company_scoped_insert"
  ON enrichment_documents FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "enrichment_documents_company_scoped_update"
  ON enrichment_documents FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "enrichment_documents_company_scoped_delete"
  ON enrichment_documents FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "enrichment_documents_worker_access"
  ON enrichment_documents AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner
ALTER TABLE enrichment_documents FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 5. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.enrichment_documents FROM anon;
REVOKE ALL ON public.enrichment_documents FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.enrichment_documents TO authenticated;
GRANT ALL ON public.enrichment_documents TO service_role;

-- ============================================================================
-- 6. UPDATED_AT TRIGGER
-- ============================================================================

CREATE TRIGGER set_enrichment_documents_updated_at
  BEFORE UPDATE ON enrichment_documents
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
