-- =============================================================================
-- Add last_subscription_event_id to companies
--
-- Adds a tiebreaker column for the event-ordering CAS guard on subscription
-- webhooks. Two distinct Stripe events can share the same Unix-second
-- `event.created` timestamp. Without a tiebreaker, the second event's CAS
-- guard (last_subscription_event_ts < T) matches zero rows and silently
-- drops the event.
--
-- With this column, the CAS guard uses a composite check:
--   WHERE ts IS NULL
--      OR ts < eventCreatedAt
--      OR (ts = eventCreatedAt AND (event_id IS NULL OR event_id != currentEventId))
--
-- This accepts same-second events with different IDs while still rejecting
-- duplicate replays of the exact same event.
-- =============================================================================

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS last_subscription_event_id TEXT;

COMMENT ON COLUMN public.companies.last_subscription_event_id IS
  'Stripe event ID of the last processed subscription webhook. Used as a tiebreaker '
  'alongside last_subscription_event_ts for the atomic CAS guard that prevents '
  'out-of-order event processing.';