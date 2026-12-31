-- Cleanup historical orphaned evidence rows left by the store/cluster split.
--
-- Phase 3 of the insight pipeline commits StoreInsights and ClusterInsights in
-- separate transactions. Prior to this release, if clustering failed the
-- call was marked `extraction_failed` but the evidence rows remained in the
-- database with `insight_id IS NULL` — permanently orphaned.
--
-- Going forward, `detectOrphanedEvidence` deletes these rows transactionally
-- when the call is marked `extraction_failed`. This migration cleans up the
-- historical backlog.
--
-- Scope: only evidence linked to calls in `extraction_failed` status. Calls
-- still in `processing`, `pending`, `deferred`, or `completed` are left
-- untouched — orphans under those statuses may still be mid-pipeline or
-- belong to recovery paths that reuse them.

BEGIN;

DO $$
DECLARE
  pre_count bigint;
  post_count bigint;
BEGIN
  SELECT count(*) INTO pre_count
  FROM evidence e
  JOIN calls c ON c.id = e.call_id
  WHERE e.insight_id IS NULL
    AND c.processing_status = 'extraction_failed';

  RAISE NOTICE 'Orphaned evidence rows (pre-cleanup): %', pre_count;

  DELETE FROM evidence e
  USING calls c
  WHERE e.call_id = c.id
    AND e.insight_id IS NULL
    AND c.processing_status = 'extraction_failed';

  SELECT count(*) INTO post_count
  FROM evidence e
  JOIN calls c ON c.id = e.call_id
  WHERE e.insight_id IS NULL
    AND c.processing_status = 'extraction_failed';

  RAISE NOTICE 'Orphaned evidence rows (post-cleanup): %', post_count;
END $$;

COMMIT;
