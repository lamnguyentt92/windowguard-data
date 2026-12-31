-- ============================================================================
-- Migration: Multi-Owner RBAC
-- ============================================================================
-- Enables multiple owners per company and tightens role management:
-- 1. Allow 'owner' role in invitations (so owners can invite new owners)
-- 2. Update RLS policy so owners can promote members to owner and demote
--    other owners (the last-owner guard trigger prevents removing the sole
--    owner — no changes needed to that trigger)
-- ============================================================================

-- ============================================================================
-- 1. Allow 'owner' role in invitations
-- ============================================================================

ALTER TABLE invitations DROP CONSTRAINT invitations_valid_role;
ALTER TABLE invitations ADD CONSTRAINT invitations_valid_role
  CHECK (role IN ('owner', 'member', 'viewer'));

-- ============================================================================
-- 2. Update RLS: allow owners to promote/demote any non-self user
-- ============================================================================
-- The previous policy blocked targeting owner rows (AND role != 'owner' in
-- USING) and setting to owner (role IN ('member', 'viewer') in WITH CHECK).
-- We remove both restrictions so owners can:
--   - Promote a member/viewer to owner
--   - Demote another owner to member/viewer
-- The prevent_last_owner_removal() trigger (20260322000002) is the safety net
-- that prevents demoting the sole owner of a company.

DROP POLICY IF EXISTS "Owners can update member roles" ON users;

CREATE POLICY "Owners can update member roles"
  ON users FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    AND auth_id != (SELECT auth.uid())
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    AND role IN ('owner', 'member', 'viewer')
  );
