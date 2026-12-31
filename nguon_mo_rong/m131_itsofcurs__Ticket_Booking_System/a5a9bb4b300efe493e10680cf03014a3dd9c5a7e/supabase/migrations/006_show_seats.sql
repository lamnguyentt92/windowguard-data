-- ============================================================
-- Migration 006: Show Seats
-- One row per seat per show. This is the seat state machine.
-- status transitions:
--   AVAILABLE → HELD (hold_seats RPC)
--   HELD → AVAILABLE (release or expiry)
--   HELD → BOOKED (confirm_booking RPC)
--   BOOKED → AVAILABLE or OFFERED (process_cancellation RPC)
--   OFFERED → BOOKED (accept_offer RPC)
--   OFFERED → AVAILABLE (offer expiry, no next-in-queue)
-- ============================================================

CREATE TABLE IF NOT EXISTS show_seats (
  id                  UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  show_id             UUID          NOT NULL REFERENCES shows(id) ON DELETE CASCADE,
  venue_seat_id       UUID          NOT NULL REFERENCES venue_seats(id) ON DELETE RESTRICT,
  venue_category_id   UUID          NOT NULL REFERENCES venue_seat_categories(id) ON DELETE RESTRICT,

  -- Current seat state
  status              seat_status   NOT NULL DEFAULT 'AVAILABLE',

  -- Populated when status = 'HELD'
  -- Cleared when hold is released, expired, or converted
  held_by             UUID          REFERENCES profiles(id) ON DELETE SET NULL,
  hold_expires_at     TIMESTAMPTZ,

  created_at          TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ   NOT NULL DEFAULT now(),

  -- One show_seat per physical seat per show
  UNIQUE (show_id, venue_seat_id)
);

-- Core lookup: seat map for a show
CREATE INDEX IF NOT EXISTS idx_show_seats_show         ON show_seats(show_id);

-- Concurrency: expiry cleanup and logical expiry queries
CREATE INDEX IF NOT EXISTS idx_show_seats_held_expiry
  ON show_seats(hold_expires_at)
  WHERE status = 'HELD';

-- Hold ownership lookup
CREATE INDEX IF NOT EXISTS idx_show_seats_held_by     ON show_seats(held_by) WHERE held_by IS NOT NULL;

-- Category pricing joins
CREATE INDEX IF NOT EXISTS idx_show_seats_category    ON show_seats(venue_category_id);

DROP TRIGGER IF EXISTS show_seats_updated_at ON show_seats;
CREATE TRIGGER show_seats_updated_at
  BEFORE UPDATE ON show_seats
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
