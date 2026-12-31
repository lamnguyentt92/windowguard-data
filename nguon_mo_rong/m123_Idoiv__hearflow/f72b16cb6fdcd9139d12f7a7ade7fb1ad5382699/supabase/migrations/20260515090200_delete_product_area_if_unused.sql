-- ============================================================================
-- Migration: delete_product_area_if_unused RPC
-- ============================================================================
-- DELETE /api/v1/product-areas/[id] does a read-then-delete:
--   1) COUNT insights WHERE product_area_id = id
--   2) If count = 0, DELETE FROM product_areas WHERE id = id
-- The FK from insights.product_area_id is ON DELETE SET NULL, so if a
-- concurrent transaction assigns an insight to this product area between
-- (1) and (2), Postgres accepts the DELETE and silently nulls the FK on
-- the just-created insight. The 23503 FK-violation handler in the route
-- is unreachable for that reason.
--
-- This RPC closes the race by acquiring FOR UPDATE on the product_areas
-- row before the usage check. A concurrent INSERT into insights or
-- evidence acquires FOR KEY SHARE on the parent row to validate the FK,
-- which blocks behind the FOR UPDATE lock. The transaction order then
-- becomes deterministic:
--   * RPC commits first: child INSERT wakes up, FK check fails because
--     the parent row is gone -> child gets 23503 and retries cleanly.
--   * Child INSERT commits first: RPC's usage count sees the new row and
--     returns `in_use`.
--
-- ROLLBACK: DROP FUNCTION public.delete_product_area_if_unused(uuid, uuid);
-- ============================================================================

CREATE OR REPLACE FUNCTION public.delete_product_area_if_unused(
  p_company_id uuid,
  p_product_area_id uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  locked_id uuid;
  insight_count integer;
  evidence_count integer;
BEGIN
  -- Acquire FOR UPDATE on the parent row. Concurrent INSERTs into child
  -- tables (insights, evidence) that reference this product_area_id will
  -- block on their FK validation FOR KEY SHARE acquisition until this
  -- transaction commits or rolls back.
  SELECT id
    INTO locked_id
    FROM public.product_areas
    WHERE id = p_product_area_id
      AND company_id = p_company_id
    FOR UPDATE;

  IF locked_id IS NULL THEN
    RETURN jsonb_build_object('action', 'not_found');
  END IF;

  SELECT count(*)
    INTO insight_count
    FROM public.insights
    WHERE company_id = p_company_id
      AND product_area_id = p_product_area_id;

  SELECT count(*)
    INTO evidence_count
    FROM public.evidence
    WHERE company_id = p_company_id
      AND product_area_id = p_product_area_id;

  IF insight_count > 0 OR evidence_count > 0 THEN
    RETURN jsonb_build_object(
      'action', 'in_use',
      'insight_count', insight_count,
      'evidence_count', evidence_count
    );
  END IF;

  DELETE FROM public.product_areas
   WHERE id = p_product_area_id
     AND company_id = p_company_id;

  RETURN jsonb_build_object('action', 'deleted');
END;
$$;

COMMENT ON FUNCTION public.delete_product_area_if_unused(uuid, uuid) IS
  'Atomically checks product_area usage and deletes if unused. Holds '
  'FOR UPDATE on the parent row so concurrent insight/evidence INSERTs '
  'cannot slip in between the check and the delete.';

REVOKE EXECUTE ON FUNCTION public.delete_product_area_if_unused(uuid, uuid)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.delete_product_area_if_unused(uuid, uuid)
  TO authenticated, service_role;
