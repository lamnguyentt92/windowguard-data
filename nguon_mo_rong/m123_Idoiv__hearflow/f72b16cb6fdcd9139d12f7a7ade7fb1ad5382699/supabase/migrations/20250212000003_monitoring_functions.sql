-- ============================================================================
-- Migration: Database Monitoring Functions
-- ============================================================================
-- Service-role-only functions for monitoring database health:
-- - get_slow_queries(): Top slow queries from pg_stat_statements
-- - get_unused_indexes(): Indexes with zero scans since stats reset
-- - get_duplicate_indexes(): Overlapping index column sets
-- - get_table_bloat_stats(): Dead tuple ratios and vacuum timing
--
-- All functions are SECURITY DEFINER with restricted search_path.
-- Access is revoked from all roles except service_role.
-- ============================================================================


-- ============================================================================
-- Function: get_slow_queries
-- ============================================================================
-- Returns the slowest queries from pg_stat_statements.
-- Gracefully returns empty result set if pg_stat_statements is unavailable.
--
-- Parameters:
--   p_min_calls: Minimum call count to include (filters noise, default: 5)
--   p_limit: Maximum rows to return (default: 20)
-- ============================================================================

CREATE OR REPLACE FUNCTION get_slow_queries(
  p_min_calls INTEGER DEFAULT 5,
  p_limit INTEGER DEFAULT 20
)
RETURNS TABLE(
  query_text TEXT,
  calls BIGINT,
  mean_exec_time_ms FLOAT8,
  total_exec_time_ms FLOAT8,
  rows_per_call FLOAT8,
  cache_hit_ratio FLOAT8
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  -- Check if pg_stat_statements is available
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_stat_statements') THEN
    RAISE NOTICE 'pg_stat_statements extension not available';
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    LEFT(s.query, 500) AS query_text,
    s.calls,
    s.mean_exec_time AS mean_exec_time_ms,
    s.total_exec_time AS total_exec_time_ms,
    CASE WHEN s.calls > 0 THEN s.rows::FLOAT8 / s.calls ELSE 0 END AS rows_per_call,
    CASE WHEN s.shared_blks_hit + s.shared_blks_read > 0
      THEN s.shared_blks_hit::FLOAT8 / (s.shared_blks_hit + s.shared_blks_read)
      ELSE 1.0
    END AS cache_hit_ratio
  FROM pg_stat_statements s
  WHERE s.calls >= p_min_calls
    AND s.query NOT LIKE '%pg_stat_statements%'
  ORDER BY s.mean_exec_time DESC
  LIMIT p_limit;
END;
$$;

REVOKE ALL ON FUNCTION get_slow_queries(INTEGER, INTEGER) FROM PUBLIC;
REVOKE ALL ON FUNCTION get_slow_queries(INTEGER, INTEGER) FROM authenticated;
REVOKE ALL ON FUNCTION get_slow_queries(INTEGER, INTEGER) FROM anon;
GRANT EXECUTE ON FUNCTION get_slow_queries(INTEGER, INTEGER) TO service_role;

COMMENT ON FUNCTION get_slow_queries IS 'Returns slowest queries from pg_stat_statements. Service_role only.';


-- ============================================================================
-- Function: get_unused_indexes
-- ============================================================================
-- Returns indexes with zero scans since the last stats reset.
-- Excludes primary keys and unique constraint indexes (they serve purposes
-- beyond query performance).
--
-- Parameters:
--   p_min_table_size_bytes: Only include indexes on tables larger than this
--                           (default: 1MB — filters tiny tables)
-- ============================================================================

CREATE OR REPLACE FUNCTION get_unused_indexes(
  p_min_table_size_bytes BIGINT DEFAULT 1048576
)
RETURNS TABLE(
  schema_name TEXT,
  table_name TEXT,
  index_name TEXT,
  index_size TEXT,
  index_scans BIGINT,
  table_rows BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  RETURN QUERY
  SELECT
    sui.schemaname::TEXT AS schema_name,
    sui.relname::TEXT AS table_name,
    sui.indexrelname::TEXT AS index_name,
    pg_size_pretty(pg_relation_size(sui.indexrelid)) AS index_size,
    sui.idx_scan AS index_scans,
    sut.n_live_tup AS table_rows
  FROM pg_stat_user_indexes sui
  JOIN pg_stat_user_tables sut ON sui.schemaname = sut.schemaname AND sui.relname = sut.relname
  JOIN pg_index pi ON pi.indexrelid = sui.indexrelid
  WHERE sui.idx_scan = 0
    AND sui.schemaname = 'public'
    AND pg_relation_size(sui.relname::regclass) > p_min_table_size_bytes
    AND NOT pi.indisprimary         -- Exclude primary keys
    AND NOT pi.indisunique          -- Exclude unique constraints
  ORDER BY pg_relation_size(sui.indexrelid) DESC;
END;
$$;

REVOKE ALL ON FUNCTION get_unused_indexes(BIGINT) FROM PUBLIC;
REVOKE ALL ON FUNCTION get_unused_indexes(BIGINT) FROM authenticated;
REVOKE ALL ON FUNCTION get_unused_indexes(BIGINT) FROM anon;
GRANT EXECUTE ON FUNCTION get_unused_indexes(BIGINT) TO service_role;

COMMENT ON FUNCTION get_unused_indexes IS 'Returns indexes with zero scans since last stats reset. Excludes PKs and uniques. Service_role only.';


-- ============================================================================
-- Function: get_duplicate_indexes
-- ============================================================================
-- Returns indexes that share the same leading column set on the same table.
-- One index may be a prefix of another, making the shorter one redundant.
--
-- Review results manually before dropping — partial indexes with different
-- WHERE clauses may appear as duplicates but serve distinct purposes.
-- ============================================================================

CREATE OR REPLACE FUNCTION get_duplicate_indexes()
RETURNS TABLE(
  table_name TEXT,
  index1_name TEXT,
  index1_columns TEXT,
  index2_name TEXT,
  index2_columns TEXT,
  index1_size TEXT,
  index2_size TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  RETURN QUERY
  WITH index_cols AS (
    SELECT
      t.relname AS tbl,
      i.relname AS idx,
      array_agg(a.attname ORDER BY k.n) AS cols,
      pg_relation_size(i.oid) AS idx_bytes
    FROM pg_index x
    JOIN pg_class t ON t.oid = x.indrelid
    JOIN pg_class i ON i.oid = x.indexrelid
    JOIN pg_namespace n ON n.oid = t.relnamespace
    CROSS JOIN LATERAL unnest(x.indkey) WITH ORDINALITY AS k(attnum, n)
    JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = k.attnum
    WHERE n.nspname = 'public'
    GROUP BY t.relname, i.relname, i.oid
  )
  SELECT
    a.tbl::TEXT AS table_name,
    a.idx::TEXT AS index1_name,
    array_to_string(a.cols, ', ')::TEXT AS index1_columns,
    b.idx::TEXT AS index2_name,
    array_to_string(b.cols, ', ')::TEXT AS index2_columns,
    pg_size_pretty(a.idx_bytes) AS index1_size,
    pg_size_pretty(b.idx_bytes) AS index2_size
  FROM index_cols a
  JOIN index_cols b
    ON a.tbl = b.tbl
    AND a.idx < b.idx
    AND a.cols = b.cols[1:array_length(a.cols, 1)]
  ORDER BY a.tbl, a.idx;
END;
$$;

REVOKE ALL ON FUNCTION get_duplicate_indexes() FROM PUBLIC;
REVOKE ALL ON FUNCTION get_duplicate_indexes() FROM authenticated;
REVOKE ALL ON FUNCTION get_duplicate_indexes() FROM anon;
GRANT EXECUTE ON FUNCTION get_duplicate_indexes() TO service_role;

COMMENT ON FUNCTION get_duplicate_indexes IS 'Returns indexes with overlapping column sets. Review partial index WHERE clauses before dropping. Service_role only.';


-- ============================================================================
-- Function: get_table_bloat_stats
-- ============================================================================
-- Returns dead tuple ratios and autovacuum timing for public schema tables.
-- High dead_ratio_pct values indicate tables that may benefit from manual VACUUM.
--
-- Returns up to 20 tables sorted by dead tuple count (descending).
-- ============================================================================

CREATE OR REPLACE FUNCTION get_table_bloat_stats()
RETURNS TABLE(
  table_name TEXT,
  table_size TEXT,
  dead_tuples BIGINT,
  live_tuples BIGINT,
  dead_ratio_pct FLOAT8,
  last_autovacuum TIMESTAMPTZ,
  last_autoanalyze TIMESTAMPTZ
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  RETURN QUERY
  SELECT
    sut.relname::TEXT AS table_name,
    pg_size_pretty(pg_total_relation_size(sut.relid)) AS table_size,
    sut.n_dead_tup AS dead_tuples,
    sut.n_live_tup AS live_tuples,
    CASE WHEN sut.n_live_tup > 0
      THEN ROUND((sut.n_dead_tup::FLOAT8 / sut.n_live_tup * 100)::NUMERIC, 2)::FLOAT8
      ELSE 0
    END AS dead_ratio_pct,
    sut.last_autovacuum,
    sut.last_autoanalyze
  FROM pg_stat_user_tables sut
  WHERE sut.schemaname = 'public'
  ORDER BY sut.n_dead_tup DESC
  LIMIT 20;
END;
$$;

REVOKE ALL ON FUNCTION get_table_bloat_stats() FROM PUBLIC;
REVOKE ALL ON FUNCTION get_table_bloat_stats() FROM authenticated;
REVOKE ALL ON FUNCTION get_table_bloat_stats() FROM anon;
GRANT EXECUTE ON FUNCTION get_table_bloat_stats() TO service_role;

COMMENT ON FUNCTION get_table_bloat_stats IS 'Returns table dead tuple ratios and vacuum timing. Service_role only.';
