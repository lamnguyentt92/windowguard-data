-- ============================================================================
-- Migration: Fix auth_rls_initplan, multiple_permissive_policies, duplicate_index
-- ============================================================================
-- Resolves Supabase Database Linter warnings:
--
-- 1. auth_rls_initplan — RLS policies that re-evaluate auth.<fn>() / current_setting()
--    per row. Fix: wrap calls in (SELECT ...) so PostgreSQL caches the result as
--    an InitPlan instead of running them for every row.
--    Affected:
--      - public.api_keys (4 policies, auth.uid() unwrapped)
--      - public.slack_channels, csv_uploads, csv_submissions, gmail_labels,
--        notion_sources, enrichment_documents, asana_sources, clickup_sources,
--        dedup_shadow_proposals, dedup_continuation_state
--        (worker_access policies wrap entire NULLIF expression rather than
--        wrapping current_setting() directly — linter expects the SELECT to be
--        the direct child of current_setting())
--
-- 2. multiple_permissive_policies — Multiple permissive policies on the same
--    role+action force PostgreSQL to evaluate every policy for every row. Fix:
--    consolidate equivalent policies into one policy with OR'd conditions.
--    Affected:
--      - public.api_keys SELECT for authenticated:
--          "Owners can view company API keys" + "Users can view own API keys"
--      - public.users UPDATE for authenticated:
--          "Users can update own profile" + "Owners can update member roles"
--
-- 3. duplicate_index — Identical indexes on the same table waste storage and
--    slow down writes. Fix: drop one.
--    Affected:
--      - public.form_submissions: idx_form_submissions_status (older,
--        less descriptive) and idx_form_submissions_company_processing_status
--        (newer, more descriptive). Keep the descriptive name.
--
-- References:
--   https://supabase.com/docs/guides/database/postgres/row-level-security#call-functions-with-select
--   https://supabase.com/docs/guides/database/database-linter?lint=0003_auth_rls_initplan
--   https://supabase.com/docs/guides/database/database-linter?lint=0006_multiple_permissive_policies
--   https://supabase.com/docs/guides/database/database-linter?lint=0009_duplicate_index
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. api_keys — wrap auth.uid() and consolidate two SELECT policies into one
-- ============================================================================
-- Before: 4 permissive policies. The two SELECT policies (owners-see-all and
-- users-see-own) trigger multiple_permissive_policies. All 4 use bare auth.uid()
-- which triggers auth_rls_initplan.
--
-- After: 3 policies — one combined SELECT with OR semantics, plus INSERT and
-- UPDATE for owners. Behavior is preserved exactly:
--   (A AND B) OR (A AND C)  ≡  A AND (B OR C)
-- where A = company match, B = owner-of-company, C = user-owns-key.

DROP POLICY IF EXISTS "Owners can view company API keys" ON api_keys;
DROP POLICY IF EXISTS "Users can view own API keys" ON api_keys;
DROP POLICY IF EXISTS "Owners can create API keys" ON api_keys;
DROP POLICY IF EXISTS "Owners can update API keys" ON api_keys;

CREATE POLICY "Users can view own or company API keys if owner"
  ON api_keys FOR SELECT
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (
      EXISTS (
        SELECT 1 FROM users
        WHERE auth_id = (SELECT auth.uid())
        AND company_id = api_keys.company_id
        AND role = 'owner'
      )
      OR EXISTS (
        SELECT 1 FROM users
        WHERE auth_id = (SELECT auth.uid())
        AND company_id = (SELECT public.company_id())
        AND id = api_keys.user_id
      )
    )
  );

CREATE POLICY "Owners can create API keys"
  ON api_keys FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND EXISTS (
      SELECT 1 FROM users
      WHERE auth_id = (SELECT auth.uid())
      AND company_id = api_keys.company_id
      AND role = 'owner'
    )
  );

CREATE POLICY "Owners can update API keys"
  ON api_keys FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND EXISTS (
      SELECT 1 FROM users
      WHERE auth_id = (SELECT auth.uid())
      AND company_id = api_keys.company_id
      AND role = 'owner'
    )
  );


-- ============================================================================
-- 2. users — consolidate UPDATE policies (self-update + owner-update-other)
-- ============================================================================
-- Before: 2 permissive UPDATE policies. After: 1 policy whose USING/WITH CHECK
-- mirrors the OR of the two original conditions.
--
-- Behavioral note (intentional tightening): the original "Owners can update
-- member roles" had `auth_id != auth.uid()` only in USING, not WITH CHECK.
-- Under PostgreSQL's permissive policy semantics, that left a gap: an owner
-- self-updating their own row would pass USING via the self-update policy and
-- pass WITH CHECK via the owner-update-other policy (which had no auth_id
-- guard), allowing self-demote at the DB layer. We add `auth_id != auth.uid()`
-- to the owner WITH CHECK branch to mirror its USING and close the gap.
-- prevent_last_owner_removal() (20260322000002) remains the trigger-level
-- backstop for the sole-owner case.

DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Owners can update member roles" ON users;

CREATE POLICY "Users update self or owners update members"
  ON users FOR UPDATE
  TO authenticated
  USING (
    -- Self-update path
    (SELECT auth.uid()) = auth_id
    OR
    -- Owner-update-other path (cannot target self via this branch)
    (
      company_id = (SELECT public.company_id())
      AND (SELECT public.user_role()) = 'owner'
      AND auth_id != (SELECT auth.uid())
    )
  )
  WITH CHECK (
    -- Self-update path: cannot change own role (uses JWT claim to avoid
    -- recursive subquery on the users table)
    (
      (SELECT auth.uid()) = auth_id
      AND company_id = (SELECT public.company_id())
      AND role = (SELECT public.user_role())
    )
    OR
    -- Owner-update-other path: owner can promote/demote within valid roles.
    -- auth_id != auth.uid() mirrors the USING guard so an owner cannot
    -- self-demote via this branch (closing a gap in the original policies).
    (
      company_id = (SELECT public.company_id())
      AND (SELECT public.user_role()) = 'owner'
      AND auth_id != (SELECT auth.uid())
      AND role IN ('owner', 'member', 'viewer')
    )
  );


-- ============================================================================
-- 3. *_worker_access policies — wrap current_setting() directly in (SELECT)
-- ============================================================================
-- These all share the same shape:
--   USING (company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
-- Fix follows the pattern established in 20260308000002:
--   NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid

-- 3a. slack_channels
DROP POLICY IF EXISTS "slack_channels_worker_access" ON slack_channels;

CREATE POLICY "slack_channels_worker_access"
  ON slack_channels AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3b. csv_uploads
DROP POLICY IF EXISTS "csv_uploads_worker_access" ON csv_uploads;

CREATE POLICY "csv_uploads_worker_access"
  ON csv_uploads AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3c. csv_submissions
DROP POLICY IF EXISTS "csv_submissions_worker_access" ON csv_submissions;

CREATE POLICY "csv_submissions_worker_access"
  ON csv_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3d. gmail_labels
DROP POLICY IF EXISTS "gmail_labels_worker_access" ON gmail_labels;

CREATE POLICY "gmail_labels_worker_access"
  ON gmail_labels AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3e. notion_sources
DROP POLICY IF EXISTS "notion_sources_worker_access" ON notion_sources;

CREATE POLICY "notion_sources_worker_access"
  ON notion_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3f. enrichment_documents
DROP POLICY IF EXISTS "enrichment_documents_worker_access" ON enrichment_documents;

CREATE POLICY "enrichment_documents_worker_access"
  ON enrichment_documents AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3g. asana_sources
DROP POLICY IF EXISTS "asana_sources_worker_access" ON asana_sources;

CREATE POLICY "asana_sources_worker_access"
  ON asana_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3h. clickup_sources
DROP POLICY IF EXISTS "clickup_sources_worker_access" ON clickup_sources;

CREATE POLICY "clickup_sources_worker_access"
  ON clickup_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3i. dedup_shadow_proposals
DROP POLICY IF EXISTS "dedup_shadow_proposals_worker_access" ON dedup_shadow_proposals;

CREATE POLICY "dedup_shadow_proposals_worker_access"
  ON dedup_shadow_proposals AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );

-- 3j. dedup_continuation_state
DROP POLICY IF EXISTS "dedup_continuation_state_worker_access" ON dedup_continuation_state;

CREATE POLICY "dedup_continuation_state_worker_access"
  ON dedup_continuation_state AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((SELECT current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 4. form_submissions — drop duplicate index
-- ============================================================================
-- idx_form_submissions_status and idx_form_submissions_company_processing_status
-- are identical: both index (company_id, processing_status). Drop the older,
-- less descriptively named one.

DROP INDEX IF EXISTS idx_form_submissions_status;


COMMIT;
