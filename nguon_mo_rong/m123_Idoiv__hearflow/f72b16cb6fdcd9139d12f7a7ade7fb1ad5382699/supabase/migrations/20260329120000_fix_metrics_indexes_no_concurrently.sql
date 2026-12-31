-- Fix: recreate metrics indexes without CONCURRENTLY
--
-- The original migration (20260328110000) used CREATE INDEX CONCURRENTLY,
-- which cannot run inside the transaction pipeline that Supabase migrations use.
-- This migration drops and recreates the indexes using regular CREATE INDEX.
--
-- For production, consider running these manually with CONCURRENTLY outside
-- of a migration if lock duration is a concern.

DROP INDEX IF EXISTS idx_evidence_created_at;
CREATE INDEX IF NOT EXISTS idx_evidence_created_at
  ON evidence(created_at DESC);

DROP INDEX IF EXISTS idx_calls_updated_at_status;
CREATE INDEX IF NOT EXISTS idx_calls_updated_at_status
  ON calls(updated_at DESC, processing_status);
