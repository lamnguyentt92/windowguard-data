-- ============================================================
-- Migration 011: Row Level Security Policies
-- Must be applied AFTER migrations 003-010.
-- CRITICAL: auth_user_role() reads from the profiles table,
--           NOT from JWT claims, to prevent privilege escalation.
-- ============================================================

-- ── Helper: get the calling user's role from profiles ─────────────────────
CREATE OR REPLACE FUNCTION auth_user_role()
RETURNS user_role
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
DECLARE
  v_role user_role;
BEGIN
  SELECT role INTO v_role FROM profiles WHERE id = auth.uid();
  RETURN v_role;
END;
$$;

-- ══════════════════════════════════════════════════════════════
-- Enable RLS on all tables
-- ══════════════════════════════════════════════════════════════
ALTER TABLE profiles              ENABLE ROW LEVEL SECURITY;
ALTER TABLE venues                ENABLE ROW LEVEL SECURITY;
ALTER TABLE venue_seat_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE venue_seats           ENABLE ROW LEVEL SECURITY;
ALTER TABLE events                ENABLE ROW LEVEL SECURITY;
ALTER TABLE shows                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE show_seat_categories  ENABLE ROW LEVEL SECURITY;
ALTER TABLE show_seats            ENABLE ROW LEVEL SECURITY;
ALTER TABLE seat_holds            ENABLE ROW LEVEL SECURITY;
ALTER TABLE seat_hold_items       ENABLE ROW LEVEL SECURITY;
ALTER TABLE bookings              ENABLE ROW LEVEL SECURITY;
ALTER TABLE booking_seats         ENABLE ROW LEVEL SECURITY;
ALTER TABLE waitlist_entries      ENABLE ROW LEVEL SECURITY;
ALTER TABLE waitlist_offers       ENABLE ROW LEVEL SECURITY;
ALTER TABLE email_logs            ENABLE ROW LEVEL SECURITY;

-- ══════════════════════════════════════════════════════════════
-- PROFILES
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "profiles_select_own"   ON profiles;
DROP POLICY IF EXISTS "profiles_update_own"   ON profiles;
DROP POLICY IF EXISTS "profiles_select_admin" ON profiles;

CREATE POLICY "profiles_select_own"
  ON profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "profiles_update_own"
  ON profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id AND role = (SELECT role FROM profiles WHERE id = auth.uid()));
  -- Prevents self-role-escalation: role column cannot be changed via RLS path

CREATE POLICY "profiles_select_admin"
  ON profiles FOR SELECT
  USING (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- VENUES
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "venues_public_read"   ON venues;
DROP POLICY IF EXISTS "venues_admin_write"   ON venues;

CREATE POLICY "venues_public_read"
  ON venues FOR SELECT
  USING (TRUE);  -- Anyone can read venues

CREATE POLICY "venues_admin_write"
  ON venues FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- VENUE SEAT CATEGORIES
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "venue_categories_public_read" ON venue_seat_categories;
DROP POLICY IF EXISTS "venue_categories_admin_write" ON venue_seat_categories;

CREATE POLICY "venue_categories_public_read"
  ON venue_seat_categories FOR SELECT
  USING (TRUE);

CREATE POLICY "venue_categories_admin_write"
  ON venue_seat_categories FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- VENUE SEATS
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "venue_seats_public_read"  ON venue_seats;
DROP POLICY IF EXISTS "venue_seats_admin_write"  ON venue_seats;

CREATE POLICY "venue_seats_public_read"
  ON venue_seats FOR SELECT
  USING (TRUE);

CREATE POLICY "venue_seats_admin_write"
  ON venue_seats FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- EVENTS
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "events_public_read"      ON events;
DROP POLICY IF EXISTS "events_organiser_own"    ON events;
DROP POLICY IF EXISTS "events_admin_all"        ON events;

CREATE POLICY "events_public_read"
  ON events FOR SELECT
  USING (status = 'PUBLISHED');

CREATE POLICY "events_organiser_own"
  ON events FOR ALL
  USING (
    auth_user_role() = 'organiser'
    AND organiser_id = auth.uid()
  )
  WITH CHECK (
    auth_user_role() = 'organiser'
    AND organiser_id = auth.uid()
  );

CREATE POLICY "events_admin_all"
  ON events FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- SHOWS
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "shows_public_read"      ON shows;
DROP POLICY IF EXISTS "shows_organiser_own"    ON shows;
DROP POLICY IF EXISTS "shows_admin_all"        ON shows;

CREATE POLICY "shows_public_read"
  ON shows FOR SELECT
  USING (TRUE);  -- Public can read shows to see event schedules

CREATE POLICY "shows_organiser_own"
  ON shows FOR ALL
  USING (
    auth_user_role() = 'organiser'
    AND event_id IN (SELECT id FROM events WHERE organiser_id = auth.uid())
  )
  WITH CHECK (
    auth_user_role() = 'organiser'
    AND event_id IN (SELECT id FROM events WHERE organiser_id = auth.uid())
  );

CREATE POLICY "shows_admin_all"
  ON shows FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- SHOW SEAT CATEGORIES
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "show_seat_categories_public_read"   ON show_seat_categories;
DROP POLICY IF EXISTS "show_seat_categories_organiser_own" ON show_seat_categories;
DROP POLICY IF EXISTS "show_seat_categories_admin_all"     ON show_seat_categories;

CREATE POLICY "show_seat_categories_public_read"
  ON show_seat_categories FOR SELECT
  USING (TRUE);

CREATE POLICY "show_seat_categories_organiser_own"
  ON show_seat_categories FOR ALL
  USING (
    auth_user_role() = 'organiser'
    AND show_id IN (
      SELECT s.id FROM shows s
      JOIN events e ON e.id = s.event_id
      WHERE e.organiser_id = auth.uid()
    )
  )
  WITH CHECK (
    auth_user_role() = 'organiser'
    AND show_id IN (
      SELECT s.id FROM shows s
      JOIN events e ON e.id = s.event_id
      WHERE e.organiser_id = auth.uid()
    )
  );

CREATE POLICY "show_seat_categories_admin_all"
  ON show_seat_categories FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- SHOW SEATS
-- Public SELECT (seat map must be readable by everyone).
-- All writes are via SECURITY DEFINER RPCs (service role bypasses RLS).
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "show_seats_public_read" ON show_seats;

CREATE POLICY "show_seats_public_read"
  ON show_seats FOR SELECT
  USING (TRUE);

-- ══════════════════════════════════════════════════════════════
-- SEAT HOLDS
-- Customers can read their own active holds.
-- All writes via SECURITY DEFINER RPCs only.
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "seat_holds_customer_own"     ON seat_holds;
DROP POLICY IF EXISTS "seat_holds_admin_read"       ON seat_holds;

CREATE POLICY "seat_holds_customer_own"
  ON seat_holds FOR SELECT
  USING (user_id = auth.uid() AND status = 'ACTIVE');

CREATE POLICY "seat_holds_admin_read"
  ON seat_holds FOR SELECT
  USING (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- SEAT HOLD ITEMS
-- No direct access. Only SECURITY DEFINER RPCs touch this table.
-- ══════════════════════════════════════════════════════════════
-- (No policies; service role used exclusively via RPCs)

-- ══════════════════════════════════════════════════════════════
-- BOOKINGS
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "bookings_customer_own"      ON bookings;
DROP POLICY IF EXISTS "bookings_organiser_show"    ON bookings;
DROP POLICY IF EXISTS "bookings_admin_all"         ON bookings;

CREATE POLICY "bookings_customer_own"
  ON bookings FOR SELECT
  USING (user_id = auth.uid());

CREATE POLICY "bookings_organiser_show"
  ON bookings FOR SELECT
  USING (
    auth_user_role() = 'organiser'
    AND show_id IN (
      SELECT s.id FROM shows s
      JOIN events e ON e.id = s.event_id
      WHERE e.organiser_id = auth.uid()
    )
  );

CREATE POLICY "bookings_admin_all"
  ON bookings FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- BOOKING SEATS
-- Follows booking access (join to booking for ownership check).
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "booking_seats_customer_own"   ON booking_seats;
DROP POLICY IF EXISTS "booking_seats_organiser_show" ON booking_seats;
DROP POLICY IF EXISTS "booking_seats_admin_all"      ON booking_seats;

CREATE POLICY "booking_seats_customer_own"
  ON booking_seats FOR SELECT
  USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

CREATE POLICY "booking_seats_organiser_show"
  ON booking_seats FOR SELECT
  USING (
    auth_user_role() = 'organiser'
    AND booking_id IN (
      SELECT b.id FROM bookings b
      JOIN shows s ON s.id = b.show_id
      JOIN events e ON e.id = s.event_id
      WHERE e.organiser_id = auth.uid()
    )
  );

CREATE POLICY "booking_seats_admin_all"
  ON booking_seats FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- WAITLIST ENTRIES
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "waitlist_entries_customer_own"     ON waitlist_entries;
DROP POLICY IF EXISTS "waitlist_entries_customer_insert"  ON waitlist_entries;
DROP POLICY IF EXISTS "waitlist_entries_organiser_show"   ON waitlist_entries;
DROP POLICY IF EXISTS "waitlist_entries_admin_all"        ON waitlist_entries;

CREATE POLICY "waitlist_entries_customer_own"
  ON waitlist_entries FOR SELECT
  USING (user_id = auth.uid());

CREATE POLICY "waitlist_entries_customer_insert"
  ON waitlist_entries FOR INSERT
  WITH CHECK (user_id = auth.uid() AND auth_user_role() = 'customer');

CREATE POLICY "waitlist_entries_organiser_show"
  ON waitlist_entries FOR SELECT
  USING (
    auth_user_role() = 'organiser'
    AND show_id IN (
      SELECT s.id FROM shows s
      JOIN events e ON e.id = s.event_id
      WHERE e.organiser_id = auth.uid()
    )
  );

CREATE POLICY "waitlist_entries_admin_all"
  ON waitlist_entries FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- WAITLIST OFFERS
-- No direct select (accessed via secure token through Express).
-- Only admins can read; service role writes (via RPCs).
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "waitlist_offers_admin_all" ON waitlist_offers;

CREATE POLICY "waitlist_offers_admin_all"
  ON waitlist_offers FOR ALL
  USING (auth_user_role() = 'admin')
  WITH CHECK (auth_user_role() = 'admin');

-- ══════════════════════════════════════════════════════════════
-- EMAIL LOGS
-- Admins can read. Service role inserts (via Express backend).
-- ══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "email_logs_admin_read" ON email_logs;

CREATE POLICY "email_logs_admin_read"
  ON email_logs FOR SELECT
  USING (auth_user_role() = 'admin');
