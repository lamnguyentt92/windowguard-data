-- ============================================================================
-- Migration: Atomic Stripe Event Claim (C2 concurrency fix)
-- ============================================================================
-- Replaces the route-side SELECT-then-UPDATE claim sequence in
-- apps/web/app/api/v1/billing/webhook/route.ts with a single atomic
-- plpgsql function. Closes a real race where two concurrent webhook
-- deliveries for the same event id could see inconsistent state between
-- the SELECT and the conditional UPDATE.
--
-- Behavior:
--   * Fresh event id  → INSERT, return claimed=true, was_inserted=true.
--   * Existing row in ('pending', 'failed') → re-claim, return claimed=true.
--   * Existing row 'processing' older than p_stale_after_seconds → re-claim,
--     return claimed=true with prior_status='processing'.
--   * Existing row 'processed' or fresh-'processing' → return claimed=false
--     and the prior_status so the route can decide 200 vs 503.
--
-- SECURITY INVOKER is intentional: the route holds the service role and the
-- stripe_events table has no RLS row policies; SECURITY DEFINER would add
-- nothing and obscure the grant model. Grants restrict EXECUTE to
-- service_role only.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.claim_stripe_event_for_processing(
  p_event_id text,
  p_event_type text,
  p_company_id uuid,
  p_event_data jsonb,
  p_event_created_at bigint,
  p_stale_after_seconds integer
)
RETURNS TABLE(claimed boolean, was_inserted boolean, prior_status text, attempts integer)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  v_existing_status text;
  v_existing_updated timestamptz;
  v_existing_attempts integer;
  v_updated_attempts integer;
BEGIN
  -- ── Fast path: try INSERT ─────────────────────────────────────────────
  BEGIN
    INSERT INTO stripe_events (
      event_id, event_type, status, company_id, event_data, event_created_at
    )
    VALUES (
      p_event_id, p_event_type, 'processing', p_company_id, p_event_data, p_event_created_at
    );

    claimed := true;
    was_inserted := true;
    prior_status := NULL;
    attempts := 0;
    RETURN NEXT;
    RETURN;
  EXCEPTION
    WHEN unique_violation THEN
      -- fall through to conditional re-claim
      NULL;
  END;

  -- ── Read current state for the existing row ──────────────────────────
  SELECT s.status, s.updated_at, s.attempts
  INTO v_existing_status, v_existing_updated, v_existing_attempts
  FROM stripe_events s
  WHERE s.event_id = p_event_id;

  -- ── Conditional re-claim ──────────────────────────────────────────────
  IF v_existing_status IN ('pending', 'failed')
     OR (
       v_existing_status = 'processing'
       AND v_existing_updated < NOW() - make_interval(secs => p_stale_after_seconds)
     )
  THEN
    UPDATE stripe_events s
    SET status = 'processing',
        attempts = s.attempts + 1,
        updated_at = NOW(),
        event_data = COALESCE(p_event_data, s.event_data)
    WHERE s.event_id = p_event_id
      AND (
        s.status IN ('pending', 'failed')
        OR (
          s.status = 'processing'
          AND s.updated_at < NOW() - make_interval(secs => p_stale_after_seconds)
        )
      )
    RETURNING s.attempts INTO v_updated_attempts;

    IF FOUND THEN
      claimed := true;
      was_inserted := false;
      prior_status := v_existing_status;
      attempts := v_updated_attempts;
      RETURN NEXT;
      RETURN;
    END IF;
    -- Lost the re-claim race (another worker just claimed it); fall through
    -- to the "not claimed" branch with the most recent observed status.
  END IF;

  -- ── Not claimed: surface prior_status for the route to branch on ─────
  claimed := false;
  was_inserted := false;
  prior_status := v_existing_status;
  attempts := COALESCE(v_existing_attempts, 0);
  RETURN NEXT;
END;
$$;

COMMENT ON FUNCTION public.claim_stripe_event_for_processing IS
  'Atomically claims a stripe_events row for processing. Returns claimed=true on '
  'fresh insert or eligible re-claim (status pending/failed or stale processing). '
  'Returns claimed=false with the current prior_status for already-processed events '
  'or fresh-in-flight events.';

-- ── Grants ─────────────────────────────────────────────────────────────
REVOKE EXECUTE ON FUNCTION public.claim_stripe_event_for_processing(
  text, text, uuid, jsonb, bigint, integer
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.claim_stripe_event_for_processing(
  text, text, uuid, jsonb, bigint, integer
) TO service_role;
