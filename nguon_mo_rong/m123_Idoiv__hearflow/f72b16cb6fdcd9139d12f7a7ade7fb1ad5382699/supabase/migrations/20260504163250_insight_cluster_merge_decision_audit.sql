-- ============================================================================
-- Insight Cluster Merge Decision Audit
-- ============================================================================
-- Persists the LLM nuance-check reasoning for the most recent gray-zone merge
-- into each insight cluster. Until now, the "why" behind a merge decision
-- lived only in Trigger.dev logs — investigators looking at a cluster six
-- months later had no way to reconstruct why two evidence items were grouped.
--
-- These columns are read-only audit metadata: no application code reads them
-- to drive behavior, only humans do during quality investigations.
--
-- Schema note: the cluster table is named `insights` (the per-call observation
-- rows are stored in the `evidence` table). Conceptually this is the "insight
-- cluster" entity, hence the column prefix.
-- Existing RLS policies on `insights` cover the new columns automatically.
-- ============================================================================

ALTER TABLE public.insights
  ADD COLUMN IF NOT EXISTS last_merge_reason TEXT,
  ADD COLUMN IF NOT EXISTS last_merge_confidence NUMERIC(3, 2)
    CHECK (
      last_merge_confidence IS NULL
      OR (last_merge_confidence >= 0 AND last_merge_confidence <= 1)
    ),
  ADD COLUMN IF NOT EXISTS last_merge_at TIMESTAMPTZ;

COMMENT ON COLUMN public.insights.last_merge_reason IS
  'Reason text from the most recent gray-zone LLM nuance check that resulted in a merge into this insight cluster. Audit-only — not used to drive behavior.';
COMMENT ON COLUMN public.insights.last_merge_confidence IS
  'Confidence (0-1) reported by the LLM nuance check for the most recent merge into this insight cluster.';
COMMENT ON COLUMN public.insights.last_merge_at IS
  'Timestamp of the most recent merge decision recorded against this insight cluster.';
