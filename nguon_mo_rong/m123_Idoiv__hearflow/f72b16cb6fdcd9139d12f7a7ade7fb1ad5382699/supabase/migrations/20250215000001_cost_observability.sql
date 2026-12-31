-- Cost Observability & Cleanup
--
-- 1. Creates processing_costs table for per-source-item cost tracking (unit economics)
-- 2. Adds processing_cost_usd to calls, form_submissions, sheet_submissions
-- 3. Creates get_unit_economics RPC
-- 4. Drops unused ai_usage_daily table (budget enforcement uses Redis instead)


-- ============================================================================
-- TABLE: processing_costs (per-call / per-submission cost breakdown)
-- ============================================================================
-- This table answers: "How much did it cost to process this specific transcript?"
-- and enables unit economics: cost/insight, cost/evidence, cost/integration.

CREATE TABLE IF NOT EXISTS processing_costs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,

  -- Source item (exactly one must be set)
  call_id UUID REFERENCES calls(id) ON DELETE CASCADE,
  form_submission_id UUID REFERENCES form_submissions(id) ON DELETE CASCADE,
  sheet_submission_id UUID REFERENCES sheet_submissions(id) ON DELETE CASCADE,

  -- Integration context
  provider TEXT NOT NULL,  -- 'fireflies', 'zoom', 'tally', 'google_sheets', 'manual'

  -- Cost breakdown by pipeline phase (USD)
  extraction_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  embedding_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  rag_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  clustering_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  summarization_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,
  total_cost_usd NUMERIC(10,6) NOT NULL DEFAULT 0,

  -- Token breakdown
  total_input_tokens INTEGER NOT NULL DEFAULT 0,
  total_output_tokens INTEGER NOT NULL DEFAULT 0,

  -- Output metrics (for unit economics)
  evidence_produced INTEGER NOT NULL DEFAULT 0,
  insights_produced INTEGER NOT NULL DEFAULT 0,

  -- Derived unit costs (computed on write for fast queries)
  cost_per_evidence NUMERIC(10,6) GENERATED ALWAYS AS (
    CASE WHEN evidence_produced > 0
      THEN total_cost_usd / evidence_produced
      ELSE NULL
    END
  ) STORED,
  cost_per_insight NUMERIC(10,6) GENERATED ALWAYS AS (
    CASE WHEN insights_produced > 0
      THEN total_cost_usd / insights_produced
      ELSE NULL
    END
  ) STORED,

  -- Processing metadata
  extraction_strategy TEXT,  -- 'single_pass', 'chunked', 'summarize_first'
  processing_duration_ms INTEGER,
  was_cached BOOLEAN NOT NULL DEFAULT FALSE,

  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- One cost record per source item
  CONSTRAINT processing_costs_one_source CHECK (
    (call_id IS NOT NULL)::int +
    (form_submission_id IS NOT NULL)::int +
    (sheet_submission_id IS NOT NULL)::int = 1
  )
);

-- Unit economics queries: aggregate by provider, date range
CREATE INDEX IF NOT EXISTS idx_processing_costs_company_date
  ON processing_costs(company_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_processing_costs_provider
  ON processing_costs(provider, created_at DESC);

-- Unique indexes for idempotent upserts (prevents duplicate cost rows on task retry)
-- Also serve as lookup indexes for per-source-item queries.
CREATE UNIQUE INDEX IF NOT EXISTS idx_processing_costs_call_unique
  ON processing_costs(call_id) WHERE call_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_processing_costs_form_unique
  ON processing_costs(form_submission_id) WHERE form_submission_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_processing_costs_sheet_unique
  ON processing_costs(sheet_submission_id) WHERE sheet_submission_id IS NOT NULL;

-- RLS
ALTER TABLE processing_costs ENABLE ROW LEVEL SECURITY;
ALTER TABLE processing_costs FORCE ROW LEVEL SECURITY;

-- Grants: authenticated users can read their own company's costs;
-- service_role (workers) can insert/update scoped by company_id.
GRANT SELECT ON processing_costs TO authenticated;
GRANT ALL ON processing_costs TO service_role;
REVOKE ALL ON processing_costs FROM anon;

-- Authenticated users: company isolation via JWT claim
CREATE POLICY "processing_costs_authenticated_isolation" ON processing_costs
  FOR ALL TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- Workers (service_role): company isolation via GUC set by withWorkerContext()
CREATE POLICY "processing_costs_worker_isolation" ON processing_costs
  FOR ALL TO service_role
  USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid);


-- ============================================================================
-- ADD processing_cost_usd TO SOURCE TABLES
-- ============================================================================
-- Denormalized for fast per-record cost lookups without JOINing processing_costs.

ALTER TABLE calls
  ADD COLUMN IF NOT EXISTS processing_cost_usd NUMERIC(10,6);

ALTER TABLE form_submissions
  ADD COLUMN IF NOT EXISTS processing_cost_usd NUMERIC(10,6);

ALTER TABLE sheet_submissions
  ADD COLUMN IF NOT EXISTS processing_cost_usd NUMERIC(10,6);


-- ============================================================================
-- RPC: get_unit_economics
-- ============================================================================
-- Aggregates processing_costs for unit economics dashboard.
-- Returns per-provider and overall cost metrics.

CREATE OR REPLACE FUNCTION get_unit_economics(
  p_days INTEGER DEFAULT 30
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
-- ══════════════════════════════════════════════════════════════════════════════
-- SECURITY REVIEW: Cross-Tenant Aggregation (Intentional)
-- ══════════════════════════════════════════════════════════════════════════════
-- This function queries `processing_costs` across ALL companies and joins the
-- `companies` table to build the `top_companies` section. This cross-tenant
-- access is by design — unit economics dashboards require platform-wide
-- aggregation for internal cost analysis.
--
-- Security controls in place:
--   1. SECURITY DEFINER — executes as the function owner (superuser), not the caller.
--   2. REVOKE ALL FROM PUBLIC — no role can call this by default.
--   3. GRANT EXECUTE TO service_role — only service_role (workers) can invoke.
--   4. SET search_path = public — prevents search_path hijacking.
--
-- No authenticated-role code path should ever call this function. If a new
-- API route needs unit economics, it must go through a service_role connection
-- (e.g., withWorkerContext) and NEVER expose raw cross-tenant data to users.
--
-- Reviewed: 2026-02-15
-- ══════════════════════════════════════════════════════════════════════════════
DECLARE
  v_capped_days INTEGER := LEAST(GREATEST(p_days, 1), 365);
  v_since DATE := CURRENT_DATE - v_capped_days;
  v_result JSON;
BEGIN
  SELECT json_build_object(
    'period_days', v_capped_days,
    'since', v_since,

    -- Overall averages
    'overall', (
      SELECT json_build_object(
        'total_items_processed', COUNT(*),
        'total_cost_usd', COALESCE(SUM(total_cost_usd), 0),
        'avg_cost_per_item', COALESCE(AVG(total_cost_usd), 0),
        'avg_cost_per_evidence', COALESCE(AVG(cost_per_evidence), 0),
        'avg_cost_per_insight', COALESCE(AVG(cost_per_insight), 0),
        'median_cost_per_item', COALESCE(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_cost_usd), 0),
        'p95_cost_per_item', COALESCE(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY total_cost_usd), 0),
        'total_evidence', COALESCE(SUM(evidence_produced), 0),
        'total_insights', COALESCE(SUM(insights_produced), 0),
        'total_input_tokens', COALESCE(SUM(total_input_tokens), 0),
        'total_output_tokens', COALESCE(SUM(total_output_tokens), 0),
        'cache_hit_rate', COALESCE(
          SUM(CASE WHEN was_cached THEN 1 ELSE 0 END)::NUMERIC / NULLIF(COUNT(*), 0),
          0
        )
      )
      FROM processing_costs
      WHERE created_at >= v_since
    ),

    -- Per-provider breakdown
    'by_provider', (
      SELECT COALESCE(json_agg(row_to_json(p)), '[]'::json)
      FROM (
        SELECT
          provider,
          COUNT(*) AS items_processed,
          COALESCE(SUM(total_cost_usd), 0) AS total_cost_usd,
          COALESCE(AVG(total_cost_usd), 0) AS avg_cost_per_item,
          COALESCE(AVG(cost_per_evidence), 0) AS avg_cost_per_evidence,
          COALESCE(AVG(cost_per_insight), 0) AS avg_cost_per_insight,
          COALESCE(SUM(evidence_produced), 0) AS total_evidence,
          COALESCE(SUM(insights_produced), 0) AS total_insights,
          -- Cost breakdown by phase
          COALESCE(SUM(extraction_cost_usd), 0) AS extraction_cost_usd,
          COALESCE(SUM(embedding_cost_usd), 0) AS embedding_cost_usd,
          COALESCE(SUM(rag_cost_usd), 0) AS rag_cost_usd,
          COALESCE(SUM(clustering_cost_usd), 0) AS clustering_cost_usd,
          COALESCE(SUM(summarization_cost_usd), 0) AS summarization_cost_usd
        FROM processing_costs
        WHERE created_at >= v_since
        GROUP BY provider
        ORDER BY total_cost_usd DESC
      ) p
    ),

    -- Per-extraction-strategy breakdown
    'by_strategy', (
      SELECT COALESCE(json_agg(row_to_json(s)), '[]'::json)
      FROM (
        SELECT
          COALESCE(extraction_strategy, 'unknown') AS strategy,
          COUNT(*) AS items_processed,
          COALESCE(AVG(total_cost_usd), 0) AS avg_cost_per_item,
          COALESCE(AVG(cost_per_evidence), 0) AS avg_cost_per_evidence,
          COALESCE(AVG(cost_per_insight), 0) AS avg_cost_per_insight
        FROM processing_costs
        WHERE created_at >= v_since
        GROUP BY extraction_strategy
        ORDER BY avg_cost_per_item DESC
      ) s
    ),

    -- Daily trend (for charts)
    'daily_trend', (
      SELECT COALESCE(json_agg(row_to_json(d)), '[]'::json)
      FROM (
        SELECT
          created_at::date AS date,
          COUNT(*) AS items_processed,
          COALESCE(SUM(total_cost_usd), 0) AS total_cost_usd,
          COALESCE(AVG(total_cost_usd), 0) AS avg_cost_per_item,
          COALESCE(AVG(cost_per_evidence), 0) AS avg_cost_per_evidence,
          COALESCE(AVG(cost_per_insight), 0) AS avg_cost_per_insight,
          COALESCE(SUM(evidence_produced), 0) AS total_evidence,
          COALESCE(SUM(insights_produced), 0) AS total_insights
        FROM processing_costs
        WHERE created_at >= v_since
        GROUP BY created_at::date
        ORDER BY date
      ) d
    ),

    -- Per-company breakdown (top 10)
    -- NOTE: company_name intentionally excluded to avoid PII leakage in
    -- cross-tenant aggregation. Use company_id for lookups in admin tooling.
    'top_companies', (
      SELECT COALESCE(json_agg(row_to_json(c)), '[]'::json)
      FROM (
        SELECT
          pc.company_id,
          COUNT(*) AS items_processed,
          COALESCE(SUM(pc.total_cost_usd), 0) AS total_cost_usd,
          COALESCE(AVG(pc.total_cost_usd), 0) AS avg_cost_per_item,
          COALESCE(AVG(pc.cost_per_evidence), 0) AS avg_cost_per_evidence,
          COALESCE(AVG(pc.cost_per_insight), 0) AS avg_cost_per_insight
        FROM processing_costs pc
        WHERE pc.created_at >= v_since
        GROUP BY pc.company_id
        ORDER BY total_cost_usd DESC
        LIMIT 10
      ) c
    )
  ) INTO v_result;

  RETURN v_result;
END;
$$;

-- Platform analytics: aggregates across ALL companies for internal cost dashboards.
-- SECURITY DEFINER + service_role-only ensures no tenant can call this directly.
-- This is intentional — unit economics require cross-company aggregation.
REVOKE ALL ON FUNCTION get_unit_economics(INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION get_unit_economics(INTEGER) TO service_role;


-- ============================================================================
-- DROP unused ai_usage_daily table
-- ============================================================================
-- Created in 20250101000006 but never referenced by application code.
-- Budget enforcement uses Redis token tracking (tokenTracking.ts) instead.

DROP TRIGGER IF EXISTS set_ai_usage_daily_updated_at ON ai_usage_daily;
DROP INDEX IF EXISTS idx_ai_usage_daily_date;
DROP INDEX IF EXISTS idx_ai_usage_daily_company_date;
DROP INDEX IF EXISTS idx_ai_usage_daily_company_date_range;
DROP TABLE IF EXISTS ai_usage_daily CASCADE;
