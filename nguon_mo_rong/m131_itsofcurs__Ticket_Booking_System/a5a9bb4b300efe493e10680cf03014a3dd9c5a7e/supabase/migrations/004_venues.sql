-- ============================================================
-- Migration 004: Venues, Seat Categories, Venue Seats
-- Defines the physical venue layout.
-- Venue seats are templates; show_seats are per-show copies.
-- ============================================================

-- ── Venues ────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS venues (
  id            UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  name          TEXT          NOT NULL,
  address       TEXT          NOT NULL DEFAULT '',
  city          TEXT          NOT NULL DEFAULT '',
  state         TEXT          NOT NULL DEFAULT '',
  country       TEXT          NOT NULL DEFAULT 'India',
  total_capacity INT          NOT NULL DEFAULT 0,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_venues_city ON venues(city);

DROP TRIGGER IF EXISTS venues_updated_at ON venues;
CREATE TRIGGER venues_updated_at
  BEFORE UPDATE ON venues
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ── Venue Seat Categories ─────────────────────────────────────────────────
-- Named tiers within a venue (e.g. "Premium", "Standard").
-- Colour is a CSS hex string for the seat map legend.
CREATE TABLE IF NOT EXISTS venue_seat_categories (
  id            UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  venue_id      UUID          NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  name          TEXT          NOT NULL,
  description   TEXT,
  color_hex     TEXT          NOT NULL DEFAULT '#6B7280',
  display_order INT           NOT NULL DEFAULT 0,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_venue_seat_categories_venue ON venue_seat_categories(venue_id);

-- ── Venue Seats ───────────────────────────────────────────────────────────
-- Physical seat definitions for a venue.
-- row_label: 'A', 'B', … | col_number: 1, 2, …
-- These are copied into show_seats when a show is created.
CREATE TABLE IF NOT EXISTS venue_seats (
  id            UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  venue_id      UUID          NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  category_id   UUID          NOT NULL REFERENCES venue_seat_categories(id) ON DELETE RESTRICT,
  row_label     TEXT          NOT NULL,       -- e.g. 'A'
  col_number    INT           NOT NULL,       -- e.g. 1
  seat_label    TEXT          GENERATED ALWAYS AS (row_label || col_number::TEXT) STORED,
  is_accessible BOOLEAN       NOT NULL DEFAULT FALSE,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),

  UNIQUE (venue_id, row_label, col_number)
);

CREATE INDEX IF NOT EXISTS idx_venue_seats_venue    ON venue_seats(venue_id);
CREATE INDEX IF NOT EXISTS idx_venue_seats_category ON venue_seats(category_id);
