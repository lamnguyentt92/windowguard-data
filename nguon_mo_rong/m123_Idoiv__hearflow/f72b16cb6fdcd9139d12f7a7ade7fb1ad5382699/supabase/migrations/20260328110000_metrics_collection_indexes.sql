-- Migration: Add indexes to support system-wide metrics collection
--
-- The metrics-collection scheduled task runs every 4 hours and aggregates
-- system-wide stats across all tenants. Existing indexes are tenant-scoped
-- (leading company_id), so these queries trigger full table scans.
--
-- This migration adds two indexes:
--   1. evidence(created_at DESC) — enables efficient time-range aggregates
--      without company_id for the metrics dashboard.
--   2. calls(updated_at DESC, processing_status) — covers the metrics query
--      that filters by updated_at OR (processing_status + updated_at).
--
-- Note: Cannot use CONCURRENTLY inside a transaction (Supabase migrations).
-- For production, apply these indexes manually with CONCURRENTLY if needed.
-- See: apps/web/workers/schedules/metricsCollection.ts

CREATE INDEX IF NOT EXISTS idx_evidence_created_at
  ON evidence(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_calls_updated_at_status
  ON calls(updated_at DESC, processing_status);