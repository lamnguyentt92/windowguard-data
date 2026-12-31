-- ============================================================================
-- Migration: Team Invitations & RBAC Foundation (TASK-F.11)
-- ============================================================================
-- Enables multi-user per company with role-based access control.
-- 1. Adds 'viewer' role to users CHECK constraint
-- 2. Creates user_role() RLS helper function
-- 3. Creates invitations table with RLS
-- 4. Creates accept_invitation and validate_invitation_token RPCs
-- 5. Updates users table RLS for owner-to-member role management
-- 6. Restricts UPDATE privilege on users to safe columns only
-- ============================================================================

-- ============================================================================
-- 1. Add 'viewer' to users.role CHECK constraint
-- ============================================================================

ALTER TABLE users DROP CONSTRAINT users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('owner', 'member', 'viewer'));

-- ============================================================================
-- 2. Create user_role() RLS helper function
-- ============================================================================
-- Mirrors the company_id() pattern from 20250101000002_rls_helpers.sql.
-- Uses dynamic SQL to avoid parse-time dependency on auth.jwt().
-- Returns NULL gracefully in non-Supabase environments (CI).

CREATE OR REPLACE FUNCTION public.user_role()
RETURNS TEXT AS $$
DECLARE
  v_result TEXT;
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'auth' AND p.proname = 'jwt'
  ) THEN
    EXECUTE $dyn$
      SELECT COALESCE(
        auth.jwt() ->> 'user_role',
        auth.jwt() -> 'app_metadata' ->> 'user_role'
      )
    $dyn$ INTO v_result;
  END IF;
  RETURN v_result;
EXCEPTION
  WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql STABLE SET search_path = '';

COMMENT ON FUNCTION public.user_role() IS
  'Returns user_role from JWT claims for RLS policies. Checks root-level and app_metadata paths. '
  'Returns NULL gracefully in non-Supabase environments (CI) where auth.jwt() does not exist.';

-- ============================================================================
-- 3. Create invitations table
-- ============================================================================

CREATE TABLE invitations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'member',
  token_hash TEXT UNIQUE NOT NULL,
  invited_by UUID NOT NULL REFERENCES users(id),
  status TEXT NOT NULL DEFAULT 'pending',
  expires_at TIMESTAMPTZ NOT NULL,
  accepted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT invitations_valid_role CHECK (role IN ('member', 'viewer')),
  CONSTRAINT invitations_valid_status CHECK (status IN ('pending', 'accepted', 'expired', 'revoked'))
);

-- Indexes (token_hash already has a unique index from the UNIQUE constraint)
CREATE INDEX idx_invitations_company ON invitations(company_id);
CREATE INDEX idx_invitations_email ON invitations(email);
CREATE INDEX idx_invitations_pending ON invitations(company_id, status) WHERE status = 'pending';

-- Partial unique: only one pending invitation per email+company
CREATE UNIQUE INDEX idx_invitations_unique_pending
  ON invitations(company_id, lower(email))
  WHERE status = 'pending';

-- ============================================================================
-- 4. RLS on invitations table
-- ============================================================================

ALTER TABLE invitations ENABLE ROW LEVEL SECURITY;

-- Owners can view all company invitations
CREATE POLICY "Owners can view invitations"
  ON invitations FOR SELECT
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  );

-- Owners can create invitations
CREATE POLICY "Owners can create invitations"
  ON invitations FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    -- Ensure invited_by references the current authenticated user within the same company
    AND EXISTS (
      SELECT 1 FROM users u
      WHERE u.id = invited_by
        AND u.auth_id = (SELECT auth.uid())
        AND u.company_id = company_id
    )
  );

-- Owners can update invitations (revoke, etc.)
CREATE POLICY "Owners can update invitations"
  ON invitations FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  );

-- Service role full access (used by accept_invitation RPC and workers)
CREATE POLICY "Service role full access"
  ON invitations FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- Table-level grants
GRANT SELECT, INSERT, UPDATE ON public.invitations TO authenticated;
GRANT ALL ON public.invitations TO service_role;
REVOKE ALL ON public.invitations FROM anon;

-- ============================================================================
-- 5. validate_invitation_token RPC (public-facing, read-only)
-- ============================================================================
-- Returns invitation details for the invite acceptance page.
-- Uses SECURITY DEFINER to bypass RLS (public endpoint, no authenticated user yet).
-- Token comparison is hash-based (caller passes SHA-256 hex digest).

CREATE OR REPLACE FUNCTION public.validate_invitation_token(p_token_hash TEXT)
RETURNS TABLE (
  invitation_id UUID,
  company_name TEXT,
  company_slug TEXT,
  email TEXT,
  role TEXT,
  status TEXT,
  expires_at TIMESTAMPTZ,
  invited_by_name TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Persist expired status for the matched invitation if it has lapsed
  -- NOTE: Column references are table-qualified to avoid ambiguity with
  -- identically-named RETURNS TABLE output columns (status, expires_at).
  UPDATE invitations
  SET status = 'expired'
  WHERE invitations.token_hash = p_token_hash
    AND invitations.status = 'pending'
    AND invitations.expires_at < NOW();

  -- Return the invitation details (now with accurate persisted status)
  RETURN QUERY
  SELECT
    i.id AS invitation_id,
    c.name AS company_name,
    c.slug AS company_slug,
    i.email,
    i.role,
    i.status,
    i.expires_at,
    u.full_name AS invited_by_name
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  JOIN users u ON u.id = i.invited_by
  WHERE i.token_hash = p_token_hash
    AND i.status IN ('pending', 'expired');
END;
$$;

-- Grant to authenticated and anon (public endpoint)
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO service_role;

COMMENT ON FUNCTION public.validate_invitation_token(TEXT) IS
  'Validates an invitation token hash and returns invitation details. '
  'Persists expired status for lapsed pending invitations before returning. '
  'Public-facing RPC for the invite acceptance page.';

-- ============================================================================
-- 6. accept_invitation RPC (SECURITY DEFINER)
-- ============================================================================
-- Atomically: validates token, creates user row, updates invitation.
-- Called by the accept endpoint after the user is authenticated.

CREATE OR REPLACE FUNCTION public.accept_invitation(
  p_token_hash TEXT,
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT DEFAULT NULL
)
RETURNS TABLE (
  user_id UUID,
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  role TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_invitation RECORD;
  v_existing_user RECORD;
  v_new_user_id UUID;
BEGIN
  -- 1. Look up and lock the invitation row
  SELECT i.*, c.name AS company_name, c.slug AS company_slug
  INTO v_invitation
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  WHERE i.token_hash = p_token_hash
  FOR UPDATE OF i;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invitation token'
      USING ERRCODE = 'P0002'; -- no_data_found
  END IF;

  -- 2. Check invitation status
  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Invitation has already been %', v_invitation.status
      USING ERRCODE = 'P0003';
  END IF;

  -- 3. Check expiration (derived from expires_at, consistent with validate_invitation_token)
  IF v_invitation.expires_at < NOW() THEN
    RAISE EXCEPTION 'Invitation has expired'
      USING ERRCODE = 'P0004';
  END IF;

  -- 4. Verify email matches
  IF lower(v_invitation.email) != lower(p_email) THEN
    RAISE EXCEPTION 'Email does not match invitation'
      USING ERRCODE = 'P0005';
  END IF;

  -- 5. Check if user already belongs to a company (lock row to prevent TOCTOU race)
  SELECT u.id, u.company_id INTO v_existing_user
  FROM users u WHERE u.auth_id = p_auth_id
  FOR UPDATE;

  IF FOUND AND v_existing_user.company_id IS NOT NULL THEN
    RAISE EXCEPTION 'User already belongs to a company'
      USING ERRCODE = 'P0006';
  END IF;

  -- 6. Create user row in the invited company (or update if orphaned row exists without company)
  IF FOUND THEN
    -- Orphaned user row exists (no company) — update it
    -- Re-check company_id IS NULL to prevent TOCTOU race
    UPDATE users
    SET company_id = v_invitation.company_id,
        role = v_invitation.role,
        full_name = COALESCE(p_full_name, full_name),
        email = lower(p_email)
    WHERE id = v_existing_user.id
      AND company_id IS NULL
    RETURNING id INTO v_new_user_id;

    IF v_new_user_id IS NULL THEN
      RAISE EXCEPTION 'User was concurrently assigned to a company'
        USING ERRCODE = 'P0006';
    END IF;
  ELSE
    INSERT INTO users (auth_id, email, full_name, company_id, role)
    VALUES (p_auth_id, lower(p_email), p_full_name, v_invitation.company_id, v_invitation.role)
    RETURNING id INTO v_new_user_id;
  END IF;

  -- 7. Mark invitation as accepted
  UPDATE invitations
  SET status = 'accepted', accepted_at = NOW()
  WHERE id = v_invitation.id;

  -- 8. Return result
  RETURN QUERY
  SELECT
    v_new_user_id AS user_id,
    v_invitation.company_id,
    v_invitation.company_name,
    v_invitation.company_slug,
    v_invitation.role;
END;
$$;

-- Only callable by service_role (the accept endpoint uses service client)
REVOKE EXECUTE ON FUNCTION public.accept_invitation(TEXT, UUID, TEXT, TEXT) FROM public;
REVOKE EXECUTE ON FUNCTION public.accept_invitation(TEXT, UUID, TEXT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.accept_invitation(TEXT, UUID, TEXT, TEXT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.accept_invitation(TEXT, UUID, TEXT, TEXT) TO service_role;

COMMENT ON FUNCTION public.accept_invitation(TEXT, UUID, TEXT, TEXT) IS
  'Atomically accepts an invitation: validates token, creates user row, updates invitation. '
  'Service-role only. Called by the invite acceptance API endpoint.';

-- ============================================================================
-- 7. Update users table RLS: allow owners to update other users' roles
-- ============================================================================
-- Current policy only allows self-update. Owners need to change member roles.

-- Drop existing self-update policy
DROP POLICY IF EXISTS "Users can update own profile" ON users;

-- Self-update: users can update their own non-role fields
CREATE POLICY "Users can update own profile"
  ON users FOR UPDATE
  TO authenticated
  USING (
    (SELECT auth.uid()) = auth_id
  )
  WITH CHECK (
    (SELECT auth.uid()) = auth_id
    AND company_id = (SELECT public.company_id())
    -- Cannot change own role via self-update (use JWT claim to avoid
    -- infinite recursion from self-referencing subquery on users table)
    AND role = (SELECT public.user_role())
  );

-- Owner update: owners can update other users' roles within their company
-- Cannot update own row via this path, and cannot update other owners
CREATE POLICY "Owners can update member roles"
  ON users FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    AND auth_id != (SELECT auth.uid())
    AND role != 'owner'
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    AND role IN ('member', 'viewer')
  );

-- ============================================================================
-- 8. Add owner-only DELETE policy on users (for member removal)
-- ============================================================================

CREATE POLICY "Owners can delete members"
  ON users FOR DELETE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
    -- Cannot delete yourself via this policy
    AND auth_id != (SELECT auth.uid())
    -- Cannot delete another owner
    AND role != 'owner'
  );

-- Grant DELETE on users to authenticated (was not granted before)
GRANT DELETE ON public.users TO authenticated;

-- ============================================================================
-- 9. Restrict UPDATE privilege on users to specific columns
-- ============================================================================
-- The "Owners can update member roles" RLS policy gates which ROWS can be
-- updated, but the full-table UPDATE grant allows any column to be modified.
-- Revoking the blanket UPDATE and re-granting only safe columns prevents
-- an owner from modifying auth_id, email, or company_id on other users.
--
-- Columns allowed for authenticated UPDATE:
--   - full_name  (self-update: user changes their display name)
--   - role       (owner-update: change member/viewer role)
--   - avatar_url (self-update: user changes avatar)

REVOKE UPDATE ON public.users FROM authenticated;
GRANT UPDATE (full_name, role, avatar_url) ON public.users TO authenticated;

-- ============================================================================
-- 10. Tighten product_areas write policies with role gate
-- ============================================================================
-- Currently any company member can INSERT/UPDATE/DELETE at RLS level,
-- but API routes use withAdminAuth. Adding RLS role gate for defense-in-depth.

DROP POLICY IF EXISTS "Company scoped insert" ON product_areas;
DROP POLICY IF EXISTS "Company scoped update" ON product_areas;
DROP POLICY IF EXISTS "Company scoped delete" ON product_areas;

CREATE POLICY "Owners can insert product areas"
  ON product_areas FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  );

CREATE POLICY "Owners can update product areas"
  ON product_areas FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  );

CREATE POLICY "Owners can delete product areas"
  ON product_areas FOR DELETE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (SELECT public.user_role()) = 'owner'
  );
