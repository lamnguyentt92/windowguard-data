-- ============================================================================
-- Migration: dedup_shadow_proposals
-- Purpose: Persistent record of shadow-mode dedup proposals for 7-day
--          observation diff vs legacy merges.
-- ============================================================================

CREATE TABLE dedup_shadow_proposals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  task_run_id text NOT NULL,
  proposed_at timestamptz NOT NULL DEFAULT now(),
  anchor_count int NOT NULL,
  candidate_pair_count int NOT NULL,
  ego_group_count int NOT NULL,
  groups_completed int NOT NULL,
  groups_skipped_over_budget int NOT NULL,
  raw_neighbor_total int NOT NULL,
  effective_neighbor_total int NOT NULL,
  active_total_ratio float,
  proposed_pairs jsonb NOT NULL,
  proposed_clusters jsonb,
  shadow_duration_ms int NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_dedup_shadow_proposals_company_time
  ON dedup_shadow_proposals (company_id, proposed_at DESC);

CREATE INDEX idx_dedup_shadow_proposals_task_run
  ON dedup_shadow_proposals (task_run_id);

ALTER TABLE dedup_shadow_proposals ENABLE ROW LEVEL SECURITY;
-- FORCE so service_role (which has BYPASSRLS) is still subject to RLS. Matches
-- the pattern on insight_dedup_log, token_reservations, sync_locks, etc.
ALTER TABLE dedup_shadow_proposals FORCE ROW LEVEL SECURITY;

-- JWT-authenticated users can read their own company's rows.
CREATE POLICY "dedup_shadow_proposals_company_scoped_read"
  ON dedup_shadow_proposals FOR SELECT
  USING (company_id = (SELECT public.company_id()));

-- Workers (service_role with app.worker_company_id set) can read and write.
CREATE POLICY "dedup_shadow_proposals_worker_access"
  ON dedup_shadow_proposals FOR ALL
  TO service_role
  USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  WITH CHECK (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid);

COMMENT ON TABLE dedup_shadow_proposals IS
  'Persistent record of shadow-mode dedup proposals for 7-day observation diff vs legacy merges.';
