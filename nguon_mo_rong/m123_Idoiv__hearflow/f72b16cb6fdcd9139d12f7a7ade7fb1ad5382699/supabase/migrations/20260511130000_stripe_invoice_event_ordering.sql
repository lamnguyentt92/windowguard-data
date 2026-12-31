-- ============================================================================
-- Migration: Stripe Invoice Event Ordering Guard
-- ============================================================================
-- Mirrors the subscription event ordering guard added in
-- 20260409100001_stripe_event_ordering_and_replay.sql / 20260410100002 — but
-- for invoice events.
--
-- Problem: `invoice.payment_failed` and `invoice.paid` both mutate
-- `companies.subscription_status` without an ordering guard. Stripe webhooks
-- can arrive out of order, so an older `invoice.payment_failed` delivered
-- AFTER `invoice.paid` would flip a healthy subscription back to "inactive".
--
-- Subscription events use `last_subscription_event_ts` / `_event_id`. Invoice
-- events should be ordered against OTHER invoice events only — subscription
-- events and invoice events represent independent state transitions, and
-- comparing them risks suppressing a legitimate billing-state change.
-- ============================================================================

ALTER TABLE companies
  ADD COLUMN IF NOT EXISTS last_invoice_event_ts BIGINT,
  ADD COLUMN IF NOT EXISTS last_invoice_event_id TEXT;

COMMENT ON COLUMN companies.last_invoice_event_ts IS
  'Unix timestamp (seconds) of the most recently processed Stripe invoice event. '
  'Used as a compare-and-swap guard to reject stale out-of-order invoice webhooks.';

COMMENT ON COLUMN companies.last_invoice_event_id IS
  'Stripe event ID of the most recently processed invoice event. Tiebreaker for '
  'invoice events that share a Unix-second `created` value.';
