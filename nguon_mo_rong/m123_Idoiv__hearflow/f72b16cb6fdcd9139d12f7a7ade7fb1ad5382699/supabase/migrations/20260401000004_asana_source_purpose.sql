-- ============================================================================
-- Asana Source Purpose
-- ============================================================================
-- Adds a `source_purpose` column to `asana_sources` so users can annotate
-- what kind of data lives in each Asana project (e.g. feature requests,
-- bug reports, general feedback). This informs the AI extraction pipeline
-- to bias insight classification accordingly.
--
-- Default 'general' preserves existing behavior (no classification bias).
--
-- Dependencies: 20260401000002_asana_integration (asana_sources table)
-- ============================================================================

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'asana_sources' AND column_name = 'source_purpose'
  ) THEN
    ALTER TABLE asana_sources
      ADD COLUMN source_purpose TEXT NOT NULL DEFAULT 'general'
        CHECK (source_purpose IN ('general', 'feature_requests', 'bugs', 'feedback'));
  END IF;
END $$;

COMMENT ON COLUMN asana_sources.source_purpose
  IS 'Declared purpose of this project: general (default), feature_requests, bugs, or feedback. Injected into synthesis text to guide AI classification.';
