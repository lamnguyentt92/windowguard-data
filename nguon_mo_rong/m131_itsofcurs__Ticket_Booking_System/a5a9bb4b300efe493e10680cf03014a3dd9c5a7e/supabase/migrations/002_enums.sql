-- ============================================================
-- Migration 002: ENUM Types
-- ============================================================

-- User role within the platform
CREATE TYPE user_role AS ENUM (
  'customer',
  'organiser',
  'admin'
);

-- User account status
CREATE TYPE user_status AS ENUM (
  'active',
  'suspended',
  'deleted'
);

-- Event category
CREATE TYPE event_type AS ENUM (
  'MOVIE',
  'CONCERT',
  'SPORTS',
  'THEATRE',
  'OTHER'
);

-- Event lifecycle
CREATE TYPE event_status AS ENUM (
  'DRAFT',
  'PUBLISHED',
  'CANCELLED',
  'COMPLETED'
);

-- Show lifecycle
CREATE TYPE show_status AS ENUM (
  'UPCOMING',
  'ACTIVE',
  'COMPLETED',
  'CANCELLED'
);

-- Individual seat state on a specific show
CREATE TYPE seat_status AS ENUM (
  'AVAILABLE',   -- open for selection
  'HELD',        -- temporarily held by a user (TTL applies)
  'BOOKED',      -- confirmed booking
  'OFFERED',     -- reserved for a waitlisted customer
  'BLOCKED'      -- administratively blocked
);

-- Seat hold lifecycle
CREATE TYPE hold_status AS ENUM (
  'ACTIVE',      -- hold is live and not yet expired
  'EXPIRED',     -- TTL elapsed; seats released back to AVAILABLE
  'CONVERTED',   -- hold was confirmed into a booking
  'RELEASED'     -- manually released by the user
);

-- Booking lifecycle
CREATE TYPE booking_status AS ENUM (
  'CONFIRMED',
  'CANCELLED',
  'REFUNDED'
);

-- Waitlist entry lifecycle
CREATE TYPE waitlist_entry_status AS ENUM (
  'WAITING',     -- in queue, awaiting an offer
  'OFFERED',     -- an offer has been issued; awaiting acceptance
  'CONVERTED',   -- offer was accepted; booking created
  'EXPIRED',     -- offer expired without acceptance; moved to back of queue
  'CANCELLED'    -- customer withdrew from waitlist
);

-- Waitlist offer lifecycle
CREATE TYPE waitlist_offer_status AS ENUM (
  'PENDING',     -- offer email sent; awaiting customer action
  'ACCEPTED',    -- customer accepted; booking confirmed
  'EXPIRED',     -- TTL elapsed without acceptance
  'DECLINED'     -- customer explicitly declined
);

-- Email delivery status
CREATE TYPE email_status AS ENUM (
  'sent',
  'failed',
  'bounced'
);

-- Verify:
-- SELECT typname FROM pg_type WHERE typcategory='E' AND typnamespace='public'::regnamespace;
