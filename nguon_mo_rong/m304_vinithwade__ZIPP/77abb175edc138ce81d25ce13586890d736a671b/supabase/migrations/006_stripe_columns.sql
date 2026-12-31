-- ============================================================
-- Stripe billing fields on profiles.
-- The webhook handler (server-side, service-role) writes these.
-- Clients can read their own values via RLS.
-- ============================================================

alter table public.profiles
  add column if not exists stripe_customer_id     text unique,
  add column if not exists stripe_subscription_id text,
  add column if not exists subscription_status    text;
  -- subscription_status mirrors Stripe statuses:
  --   trialing, active, past_due, canceled, unpaid, incomplete, incomplete_expired
  -- We flip profiles.plan to 'pro' when status is 'trialing' or 'active'.

-- Quick lookup index for the webhook handler (find user by Stripe customer)
create index if not exists profiles_stripe_customer_idx
  on public.profiles (stripe_customer_id)
  where stripe_customer_id is not null;
