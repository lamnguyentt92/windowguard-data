-- ============================================================
-- Migration 009: Waitlist Entries and Offers
-- ============================================================

-- ── Waitlist Entries ──────────────────────────────────────────────────────
-- One row per customer per show per category.
-- UNIQUE constraint ensures a customer cannot join the same waitlist twice.
-- FIFO order is maintained by created_at.
CREATE TABLE IF NOT EXISTS waitlist_entries (
  id            UUID                    PRIMARY KEY DEFAULT uuid_generate_v4(),
  show_id       UUID                    NOT NULL REFERENCES shows(id) ON DELETE CASCADE,
  user_id       UUID                    NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  category_id   UUID                    NOT NULL REFERENCES venue_seat_categories(id) ON DELETE CASCADE,
  status        waitlist_entry_status   NOT NULL DEFAULT 'WAITING',
  created_at    TIMESTAMPTZ             NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ             NOT NULL DEFAULT now(),

  -- Idempotency: one waitlist slot per customer per show per category
  UNIQUE (show_id, user_id, category_id)
);

CREATE INDEX IF NOT EXISTS idx_waitlist_entries_show     ON waitlist_entries(show_id);
CREATE INDEX IF NOT EXISTS idx_waitlist_entries_user     ON waitlist_entries(user_id);
CREATE INDEX IF NOT EXISTS idx_waitlist_entries_category ON waitlist_entries(show_id, category_id, status, created_at);

DROP TRIGGER IF EXISTS waitlist_entries_updated_at ON waitlist_entries;
CREATE TRIGGER waitlist_entries_updated_at
  BEFORE UPDATE ON waitlist_entries
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Waitlist Offers ───────────────────────────────────────────────────────
-- Created when a booking is cancelled and a waitlisted customer exists.
-- offer_token is a 64-char hex string (cryptographically secure).
--
-- email_sent: set to FALSE on creation; set to TRUE after the cron email
--   dispatch job sends the offer email (RISK-08 mitigation).
CREATE TABLE IF NOT EXISTS waitlist_offers (
  id              UUID                      PRIMARY KEY DEFAULT uuid_generate_v4(),
  entry_id        UUID                      NOT NULL REFERENCES waitlist_entries(id) ON DELETE CASCADE,
  show_seat_id    UUID                      NOT NULL REFERENCES show_seats(id) ON DELETE CASCADE,
  offer_token     TEXT                      NOT NULL UNIQUE DEFAULT encode(gen_random_bytes(32), 'hex'),
  status          waitlist_offer_status     NOT NULL DEFAULT 'PENDING',
  expires_at      TIMESTAMPTZ               NOT NULL,
  email_sent      BOOLEAN                   NOT NULL DEFAULT FALSE,
  created_at      TIMESTAMPTZ               NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ               NOT NULL DEFAULT now(),

  -- Prevent duplicate offers for the same entry+seat
  UNIQUE (entry_id, show_seat_id)
);

CREATE INDEX IF NOT EXISTS idx_waitlist_offers_token    ON waitlist_offers(offer_token);
CREATE INDEX IF NOT EXISTS idx_waitlist_offers_entry    ON waitlist_offers(entry_id);
CREATE INDEX IF NOT EXISTS idx_waitlist_offers_seat     ON waitlist_offers(show_seat_id);
CREATE INDEX IF NOT EXISTS idx_waitlist_offers_pending
  ON waitlist_offers(status, email_sent)
  WHERE status = 'PENDING' AND email_sent = FALSE;

DROP TRIGGER IF EXISTS waitlist_offers_updated_at ON waitlist_offers;
CREATE TRIGGER waitlist_offers_updated_at
  BEFORE UPDATE ON waitlist_offers
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
