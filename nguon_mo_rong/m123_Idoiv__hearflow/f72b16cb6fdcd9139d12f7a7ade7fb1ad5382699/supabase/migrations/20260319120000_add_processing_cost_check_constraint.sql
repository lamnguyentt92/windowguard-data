-- Migration: Add non-negative constraint on csv_submissions.processing_cost_usd

ALTER TABLE csv_submissions
  ADD CONSTRAINT chk_processing_cost_usd_nonnegative CHECK (processing_cost_usd >= 0);
