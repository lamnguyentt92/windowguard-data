-- ============================================================================
-- Migration: Split trial_warning_sent_at into 3d/1d columns
-- ============================================================================
-- The original single trial_warning_sent_at column could only track one
-- warning. Once the 3-day warning was sent, the IS NULL filter excluded
-- the company from future queries, permanently suppressing the 1-day warning.
--
-- This migration splits it into two columns so both warnings can fire.
-- ============================================================================

-- 1. Add the two new columns
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS trial_warning_3d_sent_at TIMESTAMPTZ DEFAULT NULL;

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS trial_warning_1d_sent_at TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN public.companies.trial_warning_3d_sent_at IS
  'Timestamp when the 3-day trial expiry warning email was sent. NULL = not yet sent. Idempotency guard.';

COMMENT ON COLUMN public.companies.trial_warning_1d_sent_at IS
  'Timestamp when the 1-day trial expiry warning email was sent. NULL = not yet sent. Idempotency guard.';

-- 2. Migrate existing data: companies that already received the 3-day warning
UPDATE public.companies
  SET trial_warning_3d_sent_at = trial_warning_sent_at
  WHERE trial_warning_sent_at IS NOT NULL;

-- 3. Drop the old column
ALTER TABLE public.companies
  DROP COLUMN IF EXISTS trial_warning_sent_at;