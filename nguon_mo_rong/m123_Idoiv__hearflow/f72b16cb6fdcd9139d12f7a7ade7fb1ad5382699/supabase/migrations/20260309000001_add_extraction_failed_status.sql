-- Migration: Add 'extraction_failed' to processing_status CHECK constraint
-- Purpose: Distinguish extraction failures (AI/LLM pipeline) from other failure types
--          (fetch failures, ingestion failures) so they can be identified and re-processed.
--
-- Tables affected: calls, form_submissions, sheet_submissions
-- Strategy: DROP old unnamed CHECK constraint, ADD new one with 'extraction_failed' included.
--           PostgreSQL auto-names inline CHECK constraints as {table}_{column}_check.

BEGIN;

-- ============================================================================
-- 1. calls table
-- ============================================================================
ALTER TABLE calls
  DROP CONSTRAINT IF EXISTS calls_processing_status_check;

ALTER TABLE calls
  ADD CONSTRAINT calls_processing_status_check
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'extraction_failed'));

-- ============================================================================
-- 2. form_submissions table
-- ============================================================================
ALTER TABLE form_submissions
  DROP CONSTRAINT IF EXISTS form_submissions_processing_status_check;

ALTER TABLE form_submissions
  ADD CONSTRAINT form_submissions_processing_status_check
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'extraction_failed'));

-- ============================================================================
-- 3. sheet_submissions table
-- ============================================================================
ALTER TABLE sheet_submissions
  DROP CONSTRAINT IF EXISTS sheet_submissions_processing_status_check;

ALTER TABLE sheet_submissions
  ADD CONSTRAINT sheet_submissions_processing_status_check
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'extraction_failed'));

COMMIT;
