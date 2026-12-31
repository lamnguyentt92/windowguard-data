-- ============================================================================
-- Migration: Schema Constraint Fixes
-- ============================================================================
-- 1. insights.status: add NOT NULL (backfill NULLs to 'active' first)
-- 2. company_contexts.industry: widen from VARCHAR(100) to TEXT
-- 3. Add trigger debounce via app.skip_evidence_trigger GUC
-- 4. Add covering index idx_evidence_insight_metrics
-- ============================================================================

-- ============================================================================
-- 1. insights.status NOT NULL
-- ============================================================================

-- Backfill any NULL status values before adding NOT NULL
UPDATE insights SET status = 'active' WHERE status IS NULL;

-- Make insights.status NOT NULL with default 'active'
ALTER TABLE insights
  ALTER COLUMN status SET NOT NULL,
  ALTER COLUMN status SET DEFAULT 'active';

-- ============================================================================
-- 2. company_contexts.industry → TEXT
-- ============================================================================

ALTER TABLE company_contexts
  ALTER COLUMN industry TYPE TEXT;

-- ============================================================================
-- 3. Trigger debounce: skip evidence trigger when batch-updating metrics
-- ============================================================================
-- Workers set app.skip_evidence_trigger = 'true' before bulk inserts so the
-- per-row trigger doesn't fire redundantly (the worker calls
-- update_insight_metrics_batch afterwards instead).
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_frequency()
RETURNS TRIGGER
SET search_path = public
AS $$
DECLARE
  v_insight_id uuid;
  v_company_id uuid;
BEGIN
  -- Debounce: skip when batch operations handle metrics externally
  IF current_setting('app.skip_evidence_trigger', true) = 'true' THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  IF TG_OP = 'DELETE' THEN
    v_insight_id := OLD.insight_id;
    v_company_id := OLD.company_id;
  ELSE
    v_insight_id := NEW.insight_id;
    v_company_id := NEW.company_id;
  END IF;

  IF v_insight_id IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  WITH metrics AS (
    SELECT
      COUNT(*) as evidence_cnt,
      COUNT(DISTINCT call_id) as call_cnt,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) as account_cnt,
      MAX(created_at) as last_seen
    FROM evidence
    WHERE insight_id = v_insight_id AND company_id = v_company_id
  )
  UPDATE insights SET
    evidence_count = (SELECT evidence_cnt FROM metrics),
    call_count = (SELECT call_cnt FROM metrics),
    account_count = (SELECT account_cnt FROM metrics),
    frequency_score = (
      (SELECT evidence_cnt FROM metrics) * 1.0 +
      (SELECT call_cnt FROM metrics) * 2.0 +
      (SELECT account_cnt FROM metrics) * 3.0
    ),
    last_seen_at = COALESCE((SELECT last_seen FROM metrics), last_seen_at),
    updated_at = NOW()
  WHERE id = v_insight_id;

  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- 4. Covering index for insight metrics recalculation
-- ============================================================================
-- Covers the columns read by update_insight_metrics / update_insight_frequency
-- so the function can be an index-only scan.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_evidence_insight_metrics
  ON evidence (insight_id, company_id)
  INCLUDE (call_id, crm_account_id, account_arr, created_at);

-- ============================================================================
-- 5. Statement timeouts on expensive functions
-- ============================================================================

ALTER FUNCTION update_all_insight_metrics(uuid)
  SET statement_timeout = '30s';

ALTER FUNCTION find_overlapping_insights(uuid, float, boolean)
  SET statement_timeout = '60s';
