-- ============================================================
-- Migration 007: Seat Holds and Hold Items
--
-- DESIGN NOTE (override #13):
--   There is NO standalone UNIQUE(show_seat_id) constraint on
--   seat_hold_items. Historical hold-item rows (for EXPIRED or
--   CONVERTED holds) would conflict with that constraint when
--   the same seat is held again.
--
--   Uniqueness of active holds is enforced atomically by the
--   hold_seats() RPC: the conditional UPDATE on show_seats
--   (WHERE status='AVAILABLE' OR expired HELD) is the true
--   guard. PostgreSQL row-level locking ensures only one
--   transaction can update any given row at a time.
-- ============================================================

-- ── Seat Holds ────────────────────────────────────────────────────────────
-- Header record for a multi-seat hold session.
CREATE TABLE IF NOT EXISTS seat_holds (
  id          UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  show_id     UUID          NOT NULL REFERENCES shows(id) ON DELETE CASCADE,
  user_id     UUID          NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  status      hold_status   NOT NULL DEFAULT 'ACTIVE',
  expires_at  TIMESTAMPTZ   NOT NULL,
  created_at  TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_seat_holds_user    ON seat_holds(user_id);
CREATE INDEX IF NOT EXISTS idx_seat_holds_show    ON seat_holds(show_id);
CREATE INDEX IF NOT EXISTS idx_seat_holds_status  ON seat_holds(status);
CREATE INDEX IF NOT EXISTS idx_seat_holds_expiry  ON seat_holds(expires_at) WHERE status = 'ACTIVE';

DROP TRIGGER IF EXISTS seat_holds_updated_at ON seat_holds;
CREATE TRIGGER seat_holds_updated_at
  BEFORE UPDATE ON seat_holds
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Seat Hold Items ───────────────────────────────────────────────────────
-- Each row links a specific show_seat to a seat_hold.
-- No UNIQUE(show_seat_id) here — historical rows are retained.
-- The active-hold guarantee is enforced by the atomic UPDATE in hold_seats().
CREATE TABLE IF NOT EXISTS seat_hold_items (
  id              UUID  PRIMARY KEY DEFAULT uuid_generate_v4(),
  hold_id         UUID  NOT NULL REFERENCES seat_holds(id) ON DELETE CASCADE,
  show_seat_id    UUID  NOT NULL REFERENCES show_seats(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Compound uniqueness: one item per seat per hold (no duplicates within a hold)
  UNIQUE (hold_id, show_seat_id)
);

CREATE INDEX IF NOT EXISTS idx_seat_hold_items_hold ON seat_hold_items(hold_id);
CREATE INDEX IF NOT EXISTS idx_seat_hold_items_seat ON seat_hold_items(show_seat_id);
