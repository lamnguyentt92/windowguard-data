-- ============================================================================
-- Migration: Enable Required Extensions
-- ============================================================================
-- This migration enables PostgreSQL extensions needed by Hearflow:
-- - vector: pgvector for embedding similarity search
-- - pgcrypto: Cryptographic functions for credential encryption
-- - pg_cron: Scheduled job execution (for cleanup tasks)
-- - pg_net: HTTP request capabilities (auto-enabled in Supabase)
-- ============================================================================

-- Enable extensions schema if not exists
CREATE SCHEMA IF NOT EXISTS extensions;

-- Vector similarity search for clustering insights
CREATE EXTENSION IF NOT EXISTS vector
  WITH SCHEMA extensions;

-- Cryptography functions for credential encryption  
CREATE EXTENSION IF NOT EXISTS pgcrypto
  WITH SCHEMA extensions;

-- HTTP requests from PostgreSQL (auto-enabled in Supabase hosted)
CREATE EXTENSION IF NOT EXISTS pg_net
  WITH SCHEMA extensions;

-- Scheduled job execution (only available in Supabase, not local dev)
-- Wrapped in DO block to handle gracefully if not available
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_cron;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'pg_cron extension not available (expected in local development)';
END;
$$;

-- ============================================================================
-- Grant extension usage
-- ============================================================================

GRANT USAGE ON SCHEMA extensions TO authenticated;
GRANT USAGE ON SCHEMA extensions TO service_role;
GRANT USAGE ON SCHEMA extensions TO anon;
