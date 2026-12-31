-- ============================================================================
-- Migration: Stripe Event Ordering Guard + Failed Event Replay Support
-- ============================================================================
-- Addresses two confirmed issues from April 2026 security remediation:
--
-- 1. **Event ordering (P0)**: Stripe webhook events can arrive out of order.
--    A stale `subscription.updated` arriving after `subscription.deleted` can
--    overwrite the cancelled state. Fix: add `last_subscription_event_ts` to
--    `companies` for compare-and-swap guard in subscription handlers.
--
-- 2. **Failed event replay (P1)**: Webhook route returns 200 immediately after
--    queueing background processing. If the Trigger.dev task fails, Stripe won't
--    retry. Fix: add `attempts` counter to `stripe_events` so a reconciler can
--    replay failed events with a retry cap.
-- ============================================================================

-- ============================================================================
-- 1. Event ordering: last_subscription_event_ts on companies
-- ============================================================================

ALTER TABLE companies
  ADD COLUMN IF NOT EXISTS last_subscription_event_ts BIGINT;

COMMENT ON COLUMN companies.last_subscription_event_ts IS
  'Unix timestamp (seconds) of the most recently processed Stripe subscription event. '
  'Used as a compare-and-swap guard to reject stale out-of-order webhook events.';

-- ============================================================================
-- 2. Failed event replay: attempts counter + event data storage on stripe_events
-- ============================================================================

ALTER TABLE stripe_events
  ADD COLUMN IF NOT EXISTS attempts INT NOT NULL DEFAULT 0;

COMMENT ON COLUMN stripe_events.attempts IS
  'Number of processing attempts. Incremented on each failure. '
  'Events exceeding max attempts are skipped by the replay reconciler.';

ALTER TABLE stripe_events
  ADD COLUMN IF NOT EXISTS event_data JSONB;

COMMENT ON COLUMN stripe_events.event_data IS
  'Serialized Stripe event data object. Stored for replay of failed events '
  'since Stripe will not re-deliver after receiving a 200 response.';

ALTER TABLE stripe_events
  ADD COLUMN IF NOT EXISTS event_created_at BIGINT;

COMMENT ON COLUMN stripe_events.event_created_at IS
  'Unix timestamp (seconds) from Stripe event.created. '
  'Passed to handlers for event ordering guard.';

-- ============================================================================
-- 3. Helper RPC: atomically increment attempts and mark failed
-- ============================================================================

CREATE OR REPLACE FUNCTION mark_stripe_event_failed(p_event_id TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE stripe_events
  SET status = 'failed',
      attempts = attempts + 1,
      updated_at = NOW()
  WHERE event_id = p_event_id
    AND status = 'processing';
END;
$$;

COMMENT ON FUNCTION mark_stripe_event_failed IS
  'Atomically marks a stripe_events row as failed and increments attempts counter. '
  'CAS guard: only updates rows in processing status.';

-- Grant to service role only (stripe_events is service-role-only table)
GRANT EXECUTE ON FUNCTION mark_stripe_event_failed TO service_role;
