-- Migration: Add manually-assigned priority column to insights
-- Purpose: Let users triage insights with P0 (highest), P1, P2.
-- NULL = unset (most insights remain unprioritized until a user opts in).
-- Mirrors the workflow_status pattern from 20260401200000_insight_workflow_status.sql.

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'insights' AND column_name = 'priority'
  ) THEN
    ALTER TABLE public.insights
      ADD COLUMN priority TEXT
      CONSTRAINT chk_insights_priority
        CHECK (priority IS NULL OR priority IN ('p0', 'p1', 'p2'));
  END IF;
END $$;

COMMENT ON COLUMN public.insights.priority IS
  'User-assigned triage priority: p0 (highest), p1, p2. NULL = unset.';

-- Partial index for filtering by priority on the dashboard.
-- Matches the dashboard query pattern (active, non-pending-dedup) and only
-- indexes rows with an assigned priority — most rows are NULL.
CREATE INDEX IF NOT EXISTS idx_insights_priority
  ON public.insights (company_id, priority)
  WHERE status = 'active' AND pending_dedup = false AND priority IS NOT NULL;
