-- Migration: Add csv_submission_id to processing_costs table
-- Fixes: "column csv_submission_id of relation processing_costs does not exist"
-- The csv_submissions table was added but the processing_costs table was not updated
-- to support it as a source type.

-- 1. Add the csv_submission_id column (idempotent)
ALTER TABLE processing_costs
  ADD COLUMN IF NOT EXISTS csv_submission_id UUID;

-- 2. Add foreign key constraint if it does not already exist
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'fk_processing_costs_csv_submission_id'
  ) THEN
    ALTER TABLE processing_costs
      ADD CONSTRAINT fk_processing_costs_csv_submission_id
      FOREIGN KEY (csv_submission_id) REFERENCES csv_submissions(id) ON DELETE CASCADE;
  END IF;
END $$;

-- 2. Drop the old check constraint and create a new one that includes csv_submission_id
DO $$ BEGIN
  ALTER TABLE processing_costs DROP CONSTRAINT processing_costs_one_source;
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Constraint processing_costs_one_source does not exist, skipping drop.';
END $$;

ALTER TABLE processing_costs
  ADD CONSTRAINT processing_costs_one_source CHECK (
    (call_id IS NOT NULL)::int +
    (form_submission_id IS NOT NULL)::int +
    (sheet_submission_id IS NOT NULL)::int +
    (csv_submission_id IS NOT NULL)::int = 1
  );

-- 3. Add unique partial index for idempotent upserts (same pattern as other source types)
CREATE UNIQUE INDEX IF NOT EXISTS idx_processing_costs_csv_unique
  ON processing_costs(csv_submission_id) WHERE csv_submission_id IS NOT NULL;
