-- ============================================================================
-- Migration: Add purpose column to notion_sources
-- Created: 2026-03-29
-- Purpose: Allow each Notion page to serve as either feedback (insight extraction)
--          or enrichment (injected into RAG context for improved extraction quality).
-- ============================================================================
-- DEPENDENCIES:
--   - notion_sources table from 20260329100000_notion_integration.sql
-- ============================================================================
-- ROLLBACK: ALTER TABLE notion_sources DROP COLUMN IF EXISTS purpose;
-- ============================================================================

ALTER TABLE notion_sources
  ADD COLUMN purpose TEXT NOT NULL DEFAULT 'feedback'
    CONSTRAINT notion_sources_valid_purpose CHECK (purpose IN ('feedback', 'enrichment'));

COMMENT ON COLUMN notion_sources.purpose
  IS 'Page purpose: feedback (extracted for insights) or enrichment (injected into RAG context)';
