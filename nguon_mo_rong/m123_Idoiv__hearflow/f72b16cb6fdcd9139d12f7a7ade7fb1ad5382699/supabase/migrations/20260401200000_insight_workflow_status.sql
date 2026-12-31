-- Migration: Add workflow_status column to insights table
-- Purpose: Allow teams to track insight triage lifecycle (Backlog → To Do → In Progress → Done)
-- This is separate from the existing `status` column which tracks system-level visibility
-- (active/archived/merged).

-- Add the workflow_status column with default 'backlog'
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'insights' AND column_name = 'workflow_status'
  ) THEN
    ALTER TABLE public.insights
      ADD COLUMN workflow_status TEXT NOT NULL DEFAULT 'backlog'
      CONSTRAINT chk_insights_workflow_status
        CHECK (workflow_status IN ('backlog', 'to_do', 'in_progress', 'done'));
  END IF;
END $$;

-- Comment for documentation
COMMENT ON COLUMN public.insights.workflow_status IS
  'User-facing triage status: backlog, to_do, in_progress, done. Distinct from system status (active/archived/merged).';

-- Index for filtering by workflow_status in the dashboard
-- Partial index on active, non-pending-dedup insights (matches dashboard query pattern)
CREATE INDEX IF NOT EXISTS idx_insights_workflow_status
  ON public.insights (company_id, workflow_status)
  WHERE status = 'active' AND pending_dedup = false;