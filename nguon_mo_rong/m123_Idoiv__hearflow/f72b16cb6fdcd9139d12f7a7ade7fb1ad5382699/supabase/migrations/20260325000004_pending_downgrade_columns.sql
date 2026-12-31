-- Migration: Add pending downgrade columns to companies table
--
-- D2 fix: When a user downgrades mid-cycle, Stripe fires subscription.updated
-- immediately but the user should retain paid-tier access until the current
-- billing period ends. These columns store the deferred downgrade:
--
--   pending_subscription_tier  — the tier to apply at period end (nullable)
--   pending_downgrade_at       — when to apply the downgrade (nullable)
--
-- A scheduled task (apply-deferred-downgrades) checks these columns daily
-- and applies the tier change + resource clamping when the time arrives.

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS pending_subscription_tier TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS pending_downgrade_at TIMESTAMPTZ DEFAULT NULL;

-- Constraint: pending_subscription_tier must be a valid tier when set
ALTER TABLE public.companies
  ADD CONSTRAINT chk_pending_subscription_tier
  CHECK (
    pending_subscription_tier IS NULL
    OR pending_subscription_tier IN ('free', 'starter', 'pro', 'enterprise')
  );

-- Constraint: both columns must be set together or both null
ALTER TABLE public.companies
  ADD CONSTRAINT chk_pending_downgrade_pair
  CHECK (
    (pending_subscription_tier IS NULL AND pending_downgrade_at IS NULL)
    OR (pending_subscription_tier IS NOT NULL AND pending_downgrade_at IS NOT NULL)
  );

-- Index for the scheduled task query:
-- WHERE pending_downgrade_at IS NOT NULL AND pending_downgrade_at <= NOW()
CREATE INDEX IF NOT EXISTS idx_companies_pending_downgrade
  ON public.companies (pending_downgrade_at)
  WHERE pending_downgrade_at IS NOT NULL;

COMMENT ON COLUMN public.companies.pending_subscription_tier IS
  'Tier to apply when deferred downgrade fires. NULL = no pending downgrade.';
COMMENT ON COLUMN public.companies.pending_downgrade_at IS
  'When the deferred downgrade should take effect (Stripe current_period_end). NULL = no pending downgrade.';