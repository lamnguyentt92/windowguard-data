-- ============================================================================
-- Migration: dedup_continuation_state
-- Purpose: Unfinished merge plans + failed-pair carryover from budget-overrun
--          runs. Consumed by the next run via FOR UPDATE SKIP LOCKED.
-- ============================================================================

CREATE TABLE dedup_continuation_state (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  created_by_task_run_id text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  remaining_merge_plan jsonb NOT NULL,
  failed_pair_carryover jsonb,
  consumed_at timestamptz,
  consumed_by_task_run_id text
);

-- Partial index: only unconsumed rows (consumed_at IS NULL), ordered FIFO.
CREATE INDEX idx_dedup_continuation_state_company_active
  ON dedup_continuation_state (company_id, created_at ASC)
  WHERE consumed_at IS NULL;

ALTER TABLE dedup_continuation_state ENABLE ROW LEVEL SECURITY;
-- FORCE so service_role (which has BYPASSRLS) is still subject to RLS. Matches
-- the pattern on insight_dedup_log, token_reservations, sync_locks, etc.
ALTER TABLE dedup_continuation_state FORCE ROW LEVEL SECURITY;

-- JWT-authenticated users can read their own company's rows.
CREATE POLICY "dedup_continuation_state_company_scoped_read"
  ON dedup_continuation_state FOR SELECT
  USING (company_id = (SELECT public.company_id()));

-- Workers (service_role with app.worker_company_id set) can read and write.
CREATE POLICY "dedup_continuation_state_worker_access"
  ON dedup_continuation_state FOR ALL
  TO service_role
  USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  WITH CHECK (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid);

COMMENT ON TABLE dedup_continuation_state IS
  'Unfinished merge plans + failed-pair carryover from budget-overrun runs. Consumed by next run.';
