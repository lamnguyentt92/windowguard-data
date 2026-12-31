-- ============================================================================
-- Migration: Atomic JSONB merge + atomic product_area create
-- ============================================================================
-- Fixes two read-modify-write concurrency bugs surfaced by the 2026-05-13
-- audit:
--
-- 1. /api/v1/settings/custom-prompts (PATCH)
--    Previous code: SELECT settings, merge in JS, UPDATE settings.
--    Two concurrent PATCHes touching different keys would overwrite each
--    other's JSONB column wholesale. `merge_company_settings` performs the
--    JSONB merge in a single UPDATE using the `||` operator.
--
-- 2. /api/v1/product-areas (POST)
--    Previous code: SELECT MAX(display_order), compute nextOrder, INSERT.
--    Two concurrent POSTs would read the same max and insert duplicates.
--    `create_product_area` serializes per-company creates via a transaction-
--    scoped advisory lock and computes the next display_order under that
--    lock before inserting.
--
-- Both functions are SECURITY INVOKER — existing RLS on `companies` and
-- `product_areas` continues to enforce ownership. The route guards
-- (withAdminAuth) remain the primary authorization layer; the RPCs only
-- change the *atomicity* of the write, not the authorization.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- merge_company_settings: atomic JSONB merge into companies.settings
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.merge_company_settings(
  p_company_id UUID,
  p_settings_patch JSONB
) RETURNS JSONB
LANGUAGE sql
SECURITY INVOKER
SET search_path = public
AS $$
  UPDATE companies
     SET settings = COALESCE(settings, '{}'::jsonb) || p_settings_patch
   WHERE id = p_company_id
  RETURNING settings;
$$;

REVOKE EXECUTE ON FUNCTION public.merge_company_settings(UUID, JSONB) FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION public.merge_company_settings(UUID, JSONB) TO service_role;
GRANT  EXECUTE ON FUNCTION public.merge_company_settings(UUID, JSONB) TO authenticated;

COMMENT ON FUNCTION public.merge_company_settings(UUID, JSONB) IS
  'Atomic JSONB merge into companies.settings. Replaces SELECT-then-UPDATE patterns that lose concurrent writes. RLS-enforced (SECURITY INVOKER).';

-- ----------------------------------------------------------------------------
-- create_product_area: atomic next-display-order + insert
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_product_area(
  p_company_id UUID,
  p_name TEXT,
  p_description TEXT DEFAULT NULL,
  p_owner_id UUID DEFAULT NULL
) RETURNS TABLE (
  id UUID,
  name TEXT,
  description TEXT,
  display_order INTEGER,
  owner_id UUID
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  v_next_order INTEGER;
BEGIN
  -- Transaction-scoped advisory lock per (company_id, 'product_areas') key
  -- serializes concurrent POSTs from the same company so MAX+1 is computed
  -- under exclusive access. Mirrors the per-company lock pattern in
  -- find_or_create_insight() and version_company_context().
  PERFORM pg_advisory_xact_lock(hashtext('product_areas:' || p_company_id::text));

  SELECT COALESCE(MAX(pa.display_order), -1) + 1
    INTO v_next_order
    FROM product_areas pa
   WHERE pa.company_id = p_company_id;

  RETURN QUERY
  INSERT INTO product_areas (company_id, name, description, owner_id, display_order)
  VALUES (p_company_id, p_name, p_description, p_owner_id, v_next_order)
  RETURNING product_areas.id,
            product_areas.name,
            product_areas.description,
            product_areas.display_order,
            product_areas.owner_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_product_area(UUID, TEXT, TEXT, UUID) FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION public.create_product_area(UUID, TEXT, TEXT, UUID) TO service_role;
GRANT  EXECUTE ON FUNCTION public.create_product_area(UUID, TEXT, TEXT, UUID) TO authenticated;

COMMENT ON FUNCTION public.create_product_area(UUID, TEXT, TEXT, UUID) IS
  'Atomic product_area create — serializes per-company display_order computation via advisory lock. Replaces racy SELECT MAX → INSERT pattern. RLS-enforced (SECURITY INVOKER).';
