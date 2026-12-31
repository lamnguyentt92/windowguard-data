-- Restate function EXECUTE grants for recently replaced RPCs.
--
-- ROLLBACK: Restore prior broad PUBLIC EXECUTE grants if compatibility requires
-- it (not recommended): GRANT EXECUTE ON FUNCTION ... TO public;

-- validate_invitation_token is intentionally public-read for invite links, but
-- the grants must be explicit because the function is SECURITY DEFINER.
REVOKE ALL ON FUNCTION public.validate_invitation_token(TEXT) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) FROM service_role;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token(TEXT) TO service_role;

-- upsert_integration_within_limit runs as SECURITY INVOKER and is called from
-- authenticated OAuth/API-key connect flows. Keep anon and PUBLIC off it.
REVOKE ALL ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) FROM service_role;
GRANT EXECUTE ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) TO service_role;
