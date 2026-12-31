-- ============================================================
-- Migration 001: Extensions
-- Run this FIRST before any other migration.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";    -- UUID generation
CREATE EXTENSION IF NOT EXISTS "pgcrypto";     -- gen_random_bytes for offer tokens
CREATE EXTENSION IF NOT EXISTS "pg_cron";      -- scheduled jobs (hold + offer expiry)

-- Verify:
-- SELECT extname FROM pg_extension WHERE extname IN ('pg_cron','pgcrypto','uuid-ossp');
