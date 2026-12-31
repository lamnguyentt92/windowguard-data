-- Add source_type column to notion_sources
-- Allows storing both pages and databases as sources.
-- Databases are queried for child pages during backfill.

ALTER TABLE notion_sources
  ADD COLUMN source_type TEXT NOT NULL DEFAULT 'page'
    CONSTRAINT notion_sources_valid_source_type CHECK (source_type IN ('page', 'database'));

COMMENT ON COLUMN notion_sources.source_type
  IS 'Type of Notion source: page (single page) or database (all child pages ingested)';
