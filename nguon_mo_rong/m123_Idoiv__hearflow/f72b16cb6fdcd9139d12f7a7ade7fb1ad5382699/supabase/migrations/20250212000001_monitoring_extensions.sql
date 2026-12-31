-- ============================================================================
-- Migration: Enable Monitoring Extensions
-- ============================================================================
-- Enables extensions for database performance monitoring and text search:
-- - pg_stat_statements: Query performance statistics (pre-installed on Supabase)
-- - pg_trgm: Trigram-based text search for ILIKE index support
-- ============================================================================

-- Enable pg_stat_statements for query performance visibility
-- Pre-installed on Supabase hosted but needs CREATE; may not be available locally
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'pg_stat_statements extension not available (expected in some environments)';
END;
$$;

-- Enable pg_trgm for trigram-based text search (GIN index on ILIKE queries)
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;

-- Grant extension usage
GRANT USAGE ON SCHEMA extensions TO authenticated;
GRANT USAGE ON SCHEMA extensions TO service_role;
GRANT USAGE ON SCHEMA extensions TO anon;
