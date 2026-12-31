-- ==========================================================================
-- Migration: Add transient claim columns for trial warning workers
-- ==========================================================================
-- Trial warning emails are retried by a scheduled worker. We need a transient
-- claim so one worker can reserve a company before sending the email, while
-- still allowing retries if sending fails or a worker crashes.
--
-- Adds a claim token + expiration pair on companies. The final sent-at columns
-- remain the source of truth for whether a 3-day or 1-day warning was sent.
-- ==========================================================================

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS trial_warning_claim_token UUID DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS trial_warning_claim_expires_at TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN public.companies.trial_warning_claim_token IS
  'Transient distributed-lock token for trial warning email delivery. NULL = not currently claimed.';

COMMENT ON COLUMN public.companies.trial_warning_claim_expires_at IS
  'Expiration time for the transient trial warning claim. Expired claims may be reclaimed by a later worker run.';