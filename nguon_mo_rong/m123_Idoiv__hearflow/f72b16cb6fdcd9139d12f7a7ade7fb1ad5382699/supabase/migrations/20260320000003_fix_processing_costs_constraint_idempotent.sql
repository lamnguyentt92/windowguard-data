-- Migration: Make processing_costs_one_source constraint idempotent
-- The previous migration (20260320000002) has a bare ADD CONSTRAINT that fails
-- with duplicate_object if re-run after a partial failure. This migration
-- drops and re-creates the constraint idempotently.

DO $$ BEGIN
  ALTER TABLE processing_costs DROP CONSTRAINT processing_costs_one_source;
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Constraint processing_costs_one_source does not exist, skipping drop.';
END $$;

DO $$ BEGIN
  ALTER TABLE processing_costs
    ADD CONSTRAINT processing_costs_one_source CHECK (
      (call_id IS NOT NULL)::int +
      (form_submission_id IS NOT NULL)::int +
      (sheet_submission_id IS NOT NULL)::int +
      (csv_submission_id IS NOT NULL)::int = 1
    );
EXCEPTION WHEN duplicate_object THEN
  RAISE NOTICE 'Constraint processing_costs_one_source already exists, skipping.';
END $$;
