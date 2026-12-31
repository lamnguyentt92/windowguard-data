
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.has_role(UUID, app_role) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.place_trade(UUID, market_outcome, NUMERIC) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.resolve_market(UUID, market_outcome) FROM PUBLIC, anon;
