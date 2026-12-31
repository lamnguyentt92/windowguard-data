-- ============================================================
-- Migration 005: Events, Shows, Show Seat Categories
-- ============================================================

-- ── Events ────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS events (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  organiser_id    UUID          NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  title           TEXT          NOT NULL,
  description     TEXT,
  event_type      event_type    NOT NULL,
  status          event_status  NOT NULL DEFAULT 'DRAFT',
  poster_url      TEXT,
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_events_organiser ON events(organiser_id);
CREATE INDEX IF NOT EXISTS idx_events_status    ON events(status);
CREATE INDEX IF NOT EXISTS idx_events_type      ON events(event_type);

DROP TRIGGER IF EXISTS events_updated_at ON events;
CREATE TRIGGER events_updated_at
  BEFORE UPDATE ON events
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Shows ─────────────────────────────────────────────────────────────────
-- A specific performance/screening of an event at a venue on a date.
CREATE TABLE IF NOT EXISTS shows (
  id              UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  event_id        UUID          NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  venue_id        UUID          NOT NULL REFERENCES venues(id) ON DELETE RESTRICT,
  show_datetime   TIMESTAMPTZ   NOT NULL,
  duration_mins   INT,
  status          show_status   NOT NULL DEFAULT 'UPCOMING',
  total_seats     INT           NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_shows_event        ON shows(event_id);
CREATE INDEX IF NOT EXISTS idx_shows_venue        ON shows(venue_id);
CREATE INDEX IF NOT EXISTS idx_shows_datetime     ON shows(show_datetime);
CREATE INDEX IF NOT EXISTS idx_shows_status       ON shows(status);

DROP TRIGGER IF EXISTS shows_updated_at ON shows;
CREATE TRIGGER shows_updated_at
  BEFORE UPDATE ON shows
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Show Seat Categories ──────────────────────────────────────────────────
-- Pricing per category for a specific show.
-- Joins venue_seat_categories (layout) with shows (pricing).
CREATE TABLE IF NOT EXISTS show_seat_categories (
  id                    UUID    PRIMARY KEY DEFAULT uuid_generate_v4(),
  show_id               UUID    NOT NULL REFERENCES shows(id) ON DELETE CASCADE,
  venue_category_id     UUID    NOT NULL REFERENCES venue_seat_categories(id) ON DELETE RESTRICT,
  price                 NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE (show_id, venue_category_id)
);

CREATE INDEX IF NOT EXISTS idx_show_seat_categories_show ON show_seat_categories(show_id);
