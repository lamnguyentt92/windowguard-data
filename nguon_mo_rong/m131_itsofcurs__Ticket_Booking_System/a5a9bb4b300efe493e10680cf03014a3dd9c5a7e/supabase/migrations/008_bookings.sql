-- ============================================================
-- Migration 008: Bookings and Booking Seats
-- ============================================================

-- ── Booking Reference Generator ───────────────────────────────────────────
-- Generates a human-readable reference like "BK-A1B2C3D4"
CREATE OR REPLACE FUNCTION generate_booking_reference()
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  v_ref  TEXT;
  v_chars TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_i    INT;
BEGIN
  LOOP
    v_ref := 'BK-';
    FOR v_i IN 1..8 LOOP
      v_ref := v_ref || substr(v_chars, (floor(random() * length(v_chars)) + 1)::INT, 1);
    END LOOP;
    -- Ensure uniqueness
    EXIT WHEN NOT EXISTS (SELECT 1 FROM bookings WHERE booking_reference = v_ref);
  END LOOP;
  RETURN v_ref;
END;
$$;

-- ── Bookings ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS bookings (
  id                  UUID            PRIMARY KEY DEFAULT uuid_generate_v4(),
  booking_reference   TEXT            NOT NULL UNIQUE DEFAULT generate_booking_reference(),
  user_id             UUID            NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  show_id             UUID            NOT NULL REFERENCES shows(id) ON DELETE RESTRICT,
  hold_id             UUID            REFERENCES seat_holds(id) ON DELETE SET NULL,
  status              booking_status  NOT NULL DEFAULT 'CONFIRMED',
  total_amount        NUMERIC(10, 2)  NOT NULL CHECK (total_amount >= 0),
  qr_code_url         TEXT,           -- base64 data URL or storage path
  confirmed_at        TIMESTAMPTZ     NOT NULL DEFAULT now(),
  cancelled_at        TIMESTAMPTZ,
  created_at          TIMESTAMPTZ     NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ     NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_bookings_user      ON bookings(user_id);
CREATE INDEX IF NOT EXISTS idx_bookings_show      ON bookings(show_id);
CREATE INDEX IF NOT EXISTS idx_bookings_reference ON bookings(booking_reference);
CREATE INDEX IF NOT EXISTS idx_bookings_status    ON bookings(status);
CREATE INDEX IF NOT EXISTS idx_bookings_hold      ON bookings(hold_id) WHERE hold_id IS NOT NULL;

DROP TRIGGER IF EXISTS bookings_updated_at ON bookings;
CREATE TRIGGER bookings_updated_at
  BEFORE UPDATE ON bookings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Booking Seats ─────────────────────────────────────────────────────────
-- Records which show_seats belong to a booking and their price at time of booking.
CREATE TABLE IF NOT EXISTS booking_seats (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  booking_id      UUID          NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  show_seat_id    UUID          NOT NULL REFERENCES show_seats(id) ON DELETE RESTRICT,
  price_paid      NUMERIC(10,2) NOT NULL CHECK (price_paid >= 0),
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),

  UNIQUE (booking_id, show_seat_id)
);

CREATE INDEX IF NOT EXISTS idx_booking_seats_booking ON booking_seats(booking_id);
CREATE INDEX IF NOT EXISTS idx_booking_seats_seat    ON booking_seats(show_seat_id);
