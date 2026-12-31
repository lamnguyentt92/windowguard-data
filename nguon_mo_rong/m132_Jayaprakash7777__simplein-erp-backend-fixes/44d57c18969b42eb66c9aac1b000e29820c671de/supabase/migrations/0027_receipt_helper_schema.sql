-- SIMPLEIN SCHOOL ERP · Move fee receipt storage helpers to internal schema.
-- Forward-only; re-runnable.
--
-- WHY:
--   * 0026 placed fee_receipt_upload_allowed(TEXT) and fee_receipt_is_referenced(TEXT)
--     in the public schema and granted EXECUTE to authenticated.
--   * PostgREST exposes all functions in public schema as RPC endpoints (/rest/v1/rpc/...).
--   * Any authenticated user (including students and teachers) could invoke
--     /rest/v1/rpc/fee_receipt_upload_allowed with arbitrary UUIDs to probe
--     whether a payment exists, belongs to their school, and is unverified.
--   * Moving these helper functions to an `internal` schema prevents PostgREST from
--     exposing them as RPC endpoints (since only 'public' and 'graphql_public' are exposed),
--     while allowing storage RLS policies to invoke them.
--
-- RULES:
--   * Create schema `internal` if not exists.
--   * Re-create fee_receipt_upload_allowed and fee_receipt_is_referenced in schema `internal`.
--   * Revoke execute on public functions, drop public functions.
--   * Update storage policies fee_receipts_admin_insert and fee_receipts_admin_delete to
--     call the internal functions.
--   * Grant USAGE on schema `internal` and EXECUTE on both internal functions to `authenticated`
--     and `service_role` so storage RLS policies can evaluate them during user sessions.

CREATE SCHEMA IF NOT EXISTS internal;
REVOKE ALL ON SCHEMA internal FROM PUBLIC;
GRANT USAGE ON SCHEMA internal TO authenticated;
GRANT USAGE ON SCHEMA internal TO service_role;

-- 1. Create internal helpers --------------------------------------------------

CREATE OR REPLACE FUNCTION internal.fee_receipt_upload_allowed(payment_folder TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT payment_folder ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    AND EXISTS (
      SELECT 1 FROM public.fee_payment_records r
      WHERE r.id = payment_folder::uuid
        AND r.school_id = public.current_school_id()
        AND r.verified_by IS NULL
        AND NOT r.is_voided
    );
$$;

CREATE OR REPLACE FUNCTION internal.fee_receipt_is_referenced(object_name TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.fee_payment_records r
    WHERE r.receipt_path = object_name
      AND r.school_id = public.current_school_id()
  );
$$;

REVOKE ALL ON FUNCTION internal.fee_receipt_upload_allowed(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION internal.fee_receipt_is_referenced(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION internal.fee_receipt_upload_allowed(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION internal.fee_receipt_is_referenced(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION internal.fee_receipt_upload_allowed(TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION internal.fee_receipt_is_referenced(TEXT) TO service_role;

-- 2. Update storage policies to reference internal schema --------------------

DROP POLICY IF EXISTS fee_receipts_admin_insert ON storage.objects;
CREATE POLICY fee_receipts_admin_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'fee-receipts'
    AND (storage.foldername(name))[1] = 'schools'
    AND (storage.foldername(name))[2] = public.current_school_id()::text
    AND (storage.foldername(name))[3] = 'fee-receipts'
    AND cardinality(storage.foldername(name)) = 4
    AND public.is_school_admin()
    AND internal.fee_receipt_upload_allowed((storage.foldername(name))[4])
  );

DROP POLICY IF EXISTS fee_receipts_admin_delete ON storage.objects;
CREATE POLICY fee_receipts_admin_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'fee-receipts'
    AND (storage.foldername(name))[1] = 'schools'
    AND (storage.foldername(name))[2] = public.current_school_id()::text
    AND public.is_school_admin()
    AND NOT internal.fee_receipt_is_referenced(name)
  );

-- 3. Clean up public functions ------------------------------------------------

DROP FUNCTION IF EXISTS public.fee_receipt_upload_allowed(TEXT);
DROP FUNCTION IF EXISTS public.fee_receipt_is_referenced(TEXT);
