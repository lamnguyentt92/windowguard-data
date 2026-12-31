-- Fix get_unit_economics grants
--
-- The original migration (20250215000001) revoked from PUBLIC but not from
-- authenticated/anon explicitly. Supabase's ALTER DEFAULT PRIVILEGES grants
-- EXECUTE to authenticated and anon on any function created in the public
-- schema, so revoking from PUBLIC alone is insufficient.

REVOKE EXECUTE ON FUNCTION public.get_unit_economics(INTEGER) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.get_unit_economics(INTEGER) FROM anon;
