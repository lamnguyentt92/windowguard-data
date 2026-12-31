-- Migration: Add processing cost tracking to csv_submissions
-- Purpose: Store denormalized per-submission processing spend for CSV imports.

BEGIN;

ALTER TABLE csv_submissions
  ADD COLUMN processing_cost_usd NUMERIC(12,6) NOT NULL DEFAULT 0;

COMMENT ON COLUMN csv_submissions.processing_cost_usd IS
  'Denormalized per-submission processing cost in USD for CSV import processing';

COMMIT;