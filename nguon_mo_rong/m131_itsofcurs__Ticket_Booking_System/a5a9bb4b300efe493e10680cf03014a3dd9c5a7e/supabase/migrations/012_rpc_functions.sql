-- ============================================================
-- Migration 012: Core RPC Functions (SECURITY DEFINER)
-- These functions bypass RLS and run with elevated privileges.
-- They are called by the Express backend via service role client.
--
-- Functions in this file:
--   1. create_show()               - atomic show + seat copy
--   2. hold_seats()                - atomic multi-seat hold (CRITICAL)
--   3. release_hold()              - manual hold release
--   4. confirm_booking()           - atomic hold-to-booking (CRITICAL)
--   5. process_cancellation()      - cancel booking + waitlist trigger (CRITICAL)
--   6. join_waitlist()             - idempotent waitlist join
--   7. accept_offer()              - atomic offer acceptance (CRITICAL)
--   8. release_expired_holds()     - cron: expire old holds
--   9. expire_waitlist_offers()    - cron: expire old offers + cascade
-- ============================================================


-- ════════════════════════════════════════════════════════════
-- 1. create_show
-- Creates a show, copies venue seats into show_seats,
-- inserts show_seat_categories pricing.
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION create_show(
  p_event_id        UUID,
  p_venue_id        UUID,
  p_show_datetime   TIMESTAMPTZ,
  p_duration_mins   INT,
  p_category_pricing JSONB  -- [{ venue_category_id: UUID, price: numeric }]
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_show_id   UUID;
  v_seat_count INT;
  v_pricing   JSONB;
BEGIN
  -- Insert show
  INSERT INTO shows (event_id, venue_id, show_datetime, duration_mins, status, total_seats)
  VALUES (p_event_id, p_venue_id, p_show_datetime, p_duration_mins, 'UPCOMING', 0)
  RETURNING id INTO v_show_id;

  -- Insert pricing for each category
  FOR v_pricing IN SELECT * FROM jsonb_array_elements(p_category_pricing)
  LOOP
    INSERT INTO show_seat_categories (show_id, venue_category_id, price)
    VALUES (
      v_show_id,
      (v_pricing->>'venue_category_id')::UUID,
      (v_pricing->>'price')::NUMERIC
    );
  END LOOP;

  -- Copy venue_seats into show_seats for this show
  INSERT INTO show_seats (show_id, venue_seat_id, venue_category_id, status)
  SELECT
    v_show_id,
    vs.id,
    vs.category_id,
    'AVAILABLE'
  FROM venue_seats vs
  WHERE vs.venue_id = p_venue_id;

  GET DIAGNOSTICS v_seat_count = ROW_COUNT;

  -- Update total_seats on the show
  UPDATE shows SET total_seats = v_seat_count WHERE id = v_show_id;

  RETURN jsonb_build_object(
    'success',    TRUE,
    'show_id',    v_show_id,
    'seat_count', v_seat_count
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', FALSE,
    'error',   'CREATE_SHOW_ERROR',
    'message', SQLERRM
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 2. hold_seats  (CRITICAL CONCURRENCY FUNCTION)
-- Atomically holds all requested seats or rolls back entirely.
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION hold_seats(
  p_show_id       UUID,
  p_seat_ids      UUID[],
  p_user_id       UUID,
  p_ttl_minutes   INT DEFAULT 10
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_hold_id     UUID;
  v_expires_at  TIMESTAMPTZ;
  v_count       INT;
  v_seat_count  INT;
  v_seat_id     UUID;
BEGIN
  v_seat_count := array_length(p_seat_ids, 1);

  -- Guard: no empty hold requests
  IF v_seat_count IS NULL OR v_seat_count = 0 THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'NO_SEATS_SELECTED');
  END IF;

  -- Guard: user must not already have an active, non-expired hold for this show
  IF EXISTS (
    SELECT 1 FROM seat_holds
    WHERE show_id = p_show_id
      AND user_id = p_user_id
      AND status  = 'ACTIVE'
      AND expires_at > now()
  ) THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_ALREADY_EXISTS',
      'message', 'You already have an active hold for this show. Complete or release it first.');
  END IF;

  v_expires_at := now() + (p_ttl_minutes * INTERVAL '1 minute');

  -- ── ATOMIC CONDITIONAL UPDATE ─────────────────────────────────────────
  -- This single UPDATE is the core concurrency guard.
  -- PostgreSQL's row-level locking means only ONE transaction can
  -- update any given row at a time. The WHERE condition (status check)
  -- ensures that only genuinely available seats are held.
  -- Logically expired HELD seats (hold_expires_at <= now()) are
  -- treated as AVAILABLE (override #14).
  UPDATE show_seats
  SET
    status          = 'HELD',
    held_by         = p_user_id,
    hold_expires_at = v_expires_at,
    updated_at      = now()
  WHERE
    show_id = p_show_id
    AND id = ANY(p_seat_ids)
    AND (
      status = 'AVAILABLE'
      OR (status = 'HELD' AND hold_expires_at <= now())
    );

  GET DIAGNOSTICS v_count = ROW_COUNT;

  -- ── ALL-OR-NOTHING CHECK ───────────────────────────────────────────────
  -- If fewer rows were updated than requested, some seats were unavailable.
  -- Revert all just-held seats and return failure.
  IF v_count <> v_seat_count THEN
    -- Revert any seats we just held in this transaction
    UPDATE show_seats
    SET
      status          = 'AVAILABLE',
      held_by         = NULL,
      hold_expires_at = NULL,
      updated_at      = now()
    WHERE
      show_id         = p_show_id
      AND id          = ANY(p_seat_ids)
      AND held_by     = p_user_id
      AND hold_expires_at = v_expires_at;

    RETURN jsonb_build_object(
      'success',    FALSE,
      'error',      'SEATS_UNAVAILABLE',
      'message',    'One or more selected seats are no longer available.',
      'requested',  v_seat_count,
      'held',       v_count
    );
  END IF;

  -- ── CREATE HOLD HEADER ─────────────────────────────────────────────────
  INSERT INTO seat_holds (show_id, user_id, status, expires_at)
  VALUES (p_show_id, p_user_id, 'ACTIVE', v_expires_at)
  RETURNING id INTO v_hold_id;

  -- ── CREATE HOLD ITEMS ──────────────────────────────────────────────────
  FOREACH v_seat_id IN ARRAY p_seat_ids LOOP
    INSERT INTO seat_hold_items (hold_id, show_seat_id)
    VALUES (v_hold_id, v_seat_id);
  END LOOP;

  RETURN jsonb_build_object(
    'success',    TRUE,
    'hold_id',    v_hold_id,
    'expires_at', v_expires_at,
    'seat_count', v_seat_count
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', FALSE,
    'error',   'HOLD_ERROR',
    'message', SQLERRM
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 3. release_hold  (manual early release by customer)
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION release_hold(
  p_hold_id   UUID,
  p_user_id   UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_hold seat_holds%ROWTYPE;
BEGIN
  SELECT * INTO v_hold FROM seat_holds
  WHERE id = p_hold_id AND user_id = p_user_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_NOT_FOUND');
  END IF;

  IF v_hold.status <> 'ACTIVE' THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_NOT_ACTIVE');
  END IF;

  -- Release seats
  UPDATE show_seats
  SET status = 'AVAILABLE', held_by = NULL, hold_expires_at = NULL, updated_at = now()
  WHERE id IN (SELECT show_seat_id FROM seat_hold_items WHERE hold_id = p_hold_id);

  -- Mark hold as released
  UPDATE seat_holds SET status = 'RELEASED', updated_at = now() WHERE id = p_hold_id;

  RETURN jsonb_build_object('success', TRUE, 'released', TRUE);
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 4. confirm_booking  (CRITICAL CONCURRENCY FUNCTION)
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION confirm_booking(
  p_hold_id   UUID,
  p_user_id   UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_hold          seat_holds%ROWTYPE;
  v_booking_id    UUID;
  v_booking_ref   TEXT;
  v_total         NUMERIC(10,2);
  v_seat          RECORD;
BEGIN
  -- Lock the hold row to prevent simultaneous confirmations
  SELECT * INTO v_hold FROM seat_holds
  WHERE id = p_hold_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_NOT_FOUND');
  END IF;

  -- Ownership check (override #15)
  IF v_hold.user_id <> p_user_id THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'UNAUTHORIZED');
  END IF;

  -- Status check: must still be ACTIVE (not already converted or released)
  IF v_hold.status <> 'ACTIVE' THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_ALREADY_USED',
      'message', 'This hold has already been used or released.');
  END IF;

  -- Expiry check (override #15)
  IF v_hold.expires_at <= now() THEN
    UPDATE seat_holds SET status = 'EXPIRED', updated_at = now() WHERE id = p_hold_id;
    RETURN jsonb_build_object('success', FALSE, 'error', 'HOLD_EXPIRED',
      'message', 'Your seat hold has expired. Please select seats again.');
  END IF;

  -- Calculate total from show_seat_categories pricing
  SELECT COALESCE(SUM(ssc.price), 0) INTO v_total
  FROM seat_hold_items shi
  JOIN show_seats ss ON ss.id = shi.show_seat_id
  JOIN show_seat_categories ssc ON ssc.show_id = ss.show_id AND ssc.venue_category_id = ss.venue_category_id
  WHERE shi.hold_id = p_hold_id;

  -- Create booking
  INSERT INTO bookings (user_id, show_id, hold_id, status, total_amount)
  VALUES (p_user_id, v_hold.show_id, p_hold_id, 'CONFIRMED', v_total)
  RETURNING id, booking_reference INTO v_booking_id, v_booking_ref;

  -- Create booking_seats and mark show_seats as BOOKED
  FOR v_seat IN
    SELECT shi.show_seat_id, ssc.price
    FROM seat_hold_items shi
    JOIN show_seats ss ON ss.id = shi.show_seat_id
    JOIN show_seat_categories ssc ON ssc.show_id = ss.show_id AND ssc.venue_category_id = ss.venue_category_id
    WHERE shi.hold_id = p_hold_id
  LOOP
    INSERT INTO booking_seats (booking_id, show_seat_id, price_paid)
    VALUES (v_booking_id, v_seat.show_seat_id, v_seat.price);

    UPDATE show_seats
    SET status = 'BOOKED', held_by = NULL, hold_expires_at = NULL, updated_at = now()
    WHERE id = v_seat.show_seat_id;
  END LOOP;

  -- Mark hold as converted
  UPDATE seat_holds SET status = 'CONVERTED', updated_at = now() WHERE id = p_hold_id;

  RETURN jsonb_build_object(
    'success',            TRUE,
    'booking_id',         v_booking_id,
    'booking_reference',  v_booking_ref,
    'total_amount',       v_total,
    'show_id',            v_hold.show_id
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', FALSE,
    'error',   'BOOKING_ERROR',
    'message', SQLERRM
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 5. process_cancellation  (CRITICAL)
-- Cancel a booking and trigger waitlist offers per seat.
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION process_cancellation(
  p_booking_id  UUID,
  p_user_id     UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_booking       bookings%ROWTYPE;
  v_seat          RECORD;
  v_waitlist_entry waitlist_entries%ROWTYPE;
  v_offer_id      UUID;
  v_offer_token   TEXT;
  v_offer_ttl     INT;
  v_offers_created JSONB := '[]'::JSONB;
BEGIN
  -- Lock booking row
  SELECT * INTO v_booking FROM bookings
  WHERE id = p_booking_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'BOOKING_NOT_FOUND');
  END IF;

  -- Ownership check
  IF v_booking.user_id <> p_user_id THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'UNAUTHORIZED');
  END IF;

  IF v_booking.status <> 'CONFIRMED' THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'BOOKING_NOT_CANCELLABLE',
      'message', 'Only CONFIRMED bookings can be cancelled.');
  END IF;

  -- Cancel the booking
  UPDATE bookings
  SET status = 'CANCELLED', cancelled_at = now(), updated_at = now()
  WHERE id = p_booking_id;

  -- Get offer TTL from a sensible default (30 minutes)
  v_offer_ttl := 30;

  -- Process each seat
  FOR v_seat IN
    SELECT bs.show_seat_id, ss.venue_category_id, ss.show_id
    FROM booking_seats bs
    JOIN show_seats ss ON ss.id = bs.show_seat_id
    WHERE bs.booking_id = p_booking_id
  LOOP
    -- Find next waiting entry in FIFO order (FOR UPDATE to prevent races)
    SELECT * INTO v_waitlist_entry
    FROM waitlist_entries
    WHERE
      show_id     = v_seat.show_id
      AND category_id = v_seat.venue_category_id
      AND status   = 'WAITING'
    ORDER BY created_at ASC
    LIMIT 1
    FOR UPDATE SKIP LOCKED;

    IF FOUND THEN
      -- Seat goes to OFFERED (reserved for this waitlist customer)
      UPDATE show_seats
      SET status = 'OFFERED', updated_at = now()
      WHERE id = v_seat.show_seat_id;

      -- Mark entry as OFFERED
      UPDATE waitlist_entries
      SET status = 'OFFERED', updated_at = now()
      WHERE id = v_waitlist_entry.id;

      -- Create offer (token auto-generated by default)
      INSERT INTO waitlist_offers (entry_id, show_seat_id, expires_at, email_sent)
      VALUES (
        v_waitlist_entry.id,
        v_seat.show_seat_id,
        now() + (v_offer_ttl * INTERVAL '1 minute'),
        FALSE
      )
      RETURNING id, offer_token INTO v_offer_id, v_offer_token;

      -- Accumulate offer details for Express to dispatch email
      v_offers_created := v_offers_created || jsonb_build_object(
        'offer_id',     v_offer_id,
        'offer_token',  v_offer_token,
        'entry_id',     v_waitlist_entry.id,
        'user_id',      v_waitlist_entry.user_id
      );
    ELSE
      -- No waitlist: seat immediately available
      UPDATE show_seats
      SET status = 'AVAILABLE', updated_at = now()
      WHERE id = v_seat.show_seat_id;
    END IF;
  END LOOP;

  RETURN jsonb_build_object(
    'success',          TRUE,
    'cancelled',        TRUE,
    'booking_id',       p_booking_id,
    'offers_created',   v_offers_created
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', FALSE,
    'error',   'CANCELLATION_ERROR',
    'message', SQLERRM
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 6. join_waitlist  (idempotent)
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION join_waitlist(
  p_show_id     UUID,
  p_category_id UUID,
  p_user_id     UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_entry_id  UUID;
  v_position  INT;
BEGIN
  -- Idempotent insert (UNIQUE constraint on show_id, user_id, category_id)
  INSERT INTO waitlist_entries (show_id, user_id, category_id, status)
  VALUES (p_show_id, p_user_id, p_category_id, 'WAITING')
  ON CONFLICT (show_id, user_id, category_id) DO UPDATE
    SET updated_at = now()  -- no-op update to get RETURNING
  RETURNING id INTO v_entry_id;

  -- Calculate queue position (1-indexed)
  SELECT COUNT(*) + 1 INTO v_position
  FROM waitlist_entries
  WHERE
    show_id     = p_show_id
    AND category_id = p_category_id
    AND status   = 'WAITING'
    AND created_at < (SELECT created_at FROM waitlist_entries WHERE id = v_entry_id);

  RETURN jsonb_build_object(
    'success',    TRUE,
    'entry_id',   v_entry_id,
    'position',   v_position
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 7. accept_offer  (CRITICAL CONCURRENCY FUNCTION)
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION accept_offer(
  p_offer_token TEXT,
  p_user_id     UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_offer         waitlist_offers%ROWTYPE;
  v_entry         waitlist_entries%ROWTYPE;
  v_seat          show_seats%ROWTYPE;
  v_booking_id    UUID;
  v_booking_ref   TEXT;
  v_price         NUMERIC(10,2);
BEGIN
  -- Lock offer row (prevents two simultaneous acceptances)
  SELECT * INTO v_offer FROM waitlist_offers
  WHERE offer_token = p_offer_token
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'OFFER_NOT_FOUND');
  END IF;

  IF v_offer.status <> 'PENDING' THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'OFFER_ALREADY_ACCEPTED',
      'message', 'This offer has already been accepted, declined, or has expired.');
  END IF;

  IF v_offer.expires_at <= now() THEN
    UPDATE waitlist_offers SET status = 'EXPIRED', updated_at = now() WHERE id = v_offer.id;
    RETURN jsonb_build_object('success', FALSE, 'error', 'OFFER_EXPIRED',
      'message', 'This offer has expired. You may re-join the waitlist.');
  END IF;

  -- Get entry and verify it belongs to the calling user
  SELECT * INTO v_entry FROM waitlist_entries WHERE id = v_offer.entry_id;
  IF v_entry.user_id <> p_user_id THEN
    RETURN jsonb_build_object('success', FALSE, 'error', 'UNAUTHORIZED');
  END IF;

  -- Get the seat and its pricing
  SELECT ss.* INTO v_seat FROM show_seats ss WHERE id = v_offer.show_seat_id;

  SELECT price INTO v_price
  FROM show_seat_categories
  WHERE show_id = v_seat.show_id AND venue_category_id = v_seat.venue_category_id;

  -- Create booking
  INSERT INTO bookings (user_id, show_id, status, total_amount)
  VALUES (p_user_id, v_entry.show_id, 'CONFIRMED', COALESCE(v_price, 0))
  RETURNING id, booking_reference INTO v_booking_id, v_booking_ref;

  -- Create booking seat
  INSERT INTO booking_seats (booking_id, show_seat_id, price_paid)
  VALUES (v_booking_id, v_offer.show_seat_id, COALESCE(v_price, 0));

  -- Mark seat as BOOKED
  UPDATE show_seats
  SET status = 'BOOKED', held_by = NULL, hold_expires_at = NULL, updated_at = now()
  WHERE id = v_offer.show_seat_id;

  -- Mark offer as ACCEPTED
  UPDATE waitlist_offers SET status = 'ACCEPTED', updated_at = now() WHERE id = v_offer.id;

  -- Mark entry as CONVERTED
  UPDATE waitlist_entries SET status = 'CONVERTED', updated_at = now() WHERE id = v_entry.id;

  RETURN jsonb_build_object(
    'success',            TRUE,
    'booking_id',         v_booking_id,
    'booking_reference',  v_booking_ref,
    'total_amount',       COALESCE(v_price, 0),
    'show_id',            v_entry.show_id
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', FALSE,
    'error',   'ACCEPT_OFFER_ERROR',
    'message', SQLERRM
  );
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 8. release_expired_holds  (called by pg_cron every 2 min)
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION release_expired_holds()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Release show_seats that were HELD but have now expired
  UPDATE show_seats
  SET
    status          = 'AVAILABLE',
    held_by         = NULL,
    hold_expires_at = NULL,
    updated_at      = now()
  WHERE
    status          = 'HELD'
    AND hold_expires_at <= now();

  -- Mark the corresponding seat_holds as EXPIRED
  UPDATE seat_holds
  SET status = 'EXPIRED', updated_at = now()
  WHERE status = 'ACTIVE' AND expires_at <= now();
END;
$$;


-- ════════════════════════════════════════════════════════════
-- 9. expire_waitlist_offers  (called by pg_cron every 5 min)
-- For each expired PENDING offer:
--   - marks it EXPIRED
--   - finds next WAITING entry in queue
--   - if found: creates new offer, sets seat to OFFERED
--   - if not found: sets seat to AVAILABLE
-- ════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION expire_waitlist_offers()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_offer         waitlist_offers%ROWTYPE;
  v_entry         waitlist_entries%ROWTYPE;
  v_next_entry    waitlist_entries%ROWTYPE;
  v_new_offer_id  UUID;
BEGIN
  FOR v_offer IN
    SELECT * FROM waitlist_offers
    WHERE status = 'PENDING' AND expires_at <= now()
    FOR UPDATE SKIP LOCKED
  LOOP
    -- Mark current offer as EXPIRED
    UPDATE waitlist_offers SET status = 'EXPIRED', updated_at = now() WHERE id = v_offer.id;

    -- Get the associated entry
    SELECT * INTO v_entry FROM waitlist_entries WHERE id = v_offer.entry_id;

    -- Mark entry as EXPIRED
    UPDATE waitlist_entries SET status = 'EXPIRED', updated_at = now() WHERE id = v_entry.id;

    -- Find next WAITING entry in FIFO order (skip locked for concurrency safety)
    SELECT * INTO v_next_entry
    FROM waitlist_entries
    WHERE
      show_id     = v_entry.show_id
      AND category_id = v_entry.category_id
      AND status   = 'WAITING'
    ORDER BY created_at ASC
    LIMIT 1
    FOR UPDATE SKIP LOCKED;

    IF FOUND THEN
      -- Reserve seat for next customer
      UPDATE show_seats SET status = 'OFFERED', updated_at = now()
      WHERE id = v_offer.show_seat_id;

      -- Mark next entry as OFFERED
      UPDATE waitlist_entries SET status = 'OFFERED', updated_at = now()
      WHERE id = v_next_entry.id;

      -- Create new offer (email_sent=FALSE so Express will dispatch it)
      INSERT INTO waitlist_offers (entry_id, show_seat_id, expires_at, email_sent)
      VALUES (
        v_next_entry.id,
        v_offer.show_seat_id,
        now() + INTERVAL '30 minutes',
        FALSE
      )
      RETURNING id INTO v_new_offer_id;

    ELSE
      -- No one in queue: seat becomes available again
      UPDATE show_seats SET status = 'AVAILABLE', updated_at = now()
      WHERE id = v_offer.show_seat_id;
    END IF;
  END LOOP;
END;
$$;
