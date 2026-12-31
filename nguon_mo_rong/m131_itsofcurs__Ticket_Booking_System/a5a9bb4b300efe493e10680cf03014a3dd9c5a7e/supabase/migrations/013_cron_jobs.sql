-- ============================================================
-- Migration 013: pg_cron Scheduled Jobs
--
-- Apply this LAST, after 012_rpc_functions.sql.
-- Run in Supabase SQL Editor.
--
-- Requires pg_cron extension (enabled in 001_extensions.sql).
-- Verify pg_cron is enabled:
--   SELECT extname FROM pg_extension WHERE extname = 'pg_cron';
-- ============================================================

-- Remove old jobs if re-running this migration
SELECT cron.unschedule('release-expired-holds')   WHERE EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'release-expired-holds');
SELECT cron.unschedule('expire-waitlist-offers')   WHERE EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'expire-waitlist-offers');

-- ── Job 1: Release expired seat holds every 2 minutes ─────────────────────
-- Calls release_expired_holds() which:
--   1. Sets HELD seats with expired hold_expires_at back to AVAILABLE
--   2. Marks seat_holds with expired expires_at as EXPIRED
SELECT cron.schedule(
  'release-expired-holds',
  '*/2 * * * *',
  'SELECT release_expired_holds();'
);

-- ── Job 2: Expire waitlist offers and cascade to next customer ────────────
-- Calls expire_waitlist_offers() which:
--   1. Marks expired PENDING offers as EXPIRED
--   2. Finds next WAITING waitlist entry per seat/category (FIFO)
--   3. If found: creates new offer row (email_sent=FALSE) + seat → OFFERED
--   4. If not found: seat → AVAILABLE
-- NOTE: Email dispatch is handled separately by Express POST /api/cron/process-pending-offers
SELECT cron.schedule(
  'expire-waitlist-offers',
  '*/5 * * * *',
  'SELECT expire_waitlist_offers();'
);

-- ── Verify ─────────────────────────────────────────────────────────────────
-- Run after applying this migration:
--
-- SELECT jobid, jobname, schedule, command, active
-- FROM cron.job
-- ORDER BY jobname;
--
-- Expected output:
--   jobname                  | schedule     | command
--   -------------------------|--------------|---------------------------------
--   expire-waitlist-offers   | */5 * * * *  | SELECT expire_waitlist_offers();
--   release-expired-holds    | */2 * * * *  | SELECT release_expired_holds();
