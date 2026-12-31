-- Prevent dynamic OAuth clients with no usable grant type.
--
-- The DCR route previously accepted `grant_types: []`, which stored an empty
-- array in oauth_clients. Token exchange checks treat NULL as a legacy
-- "unspecified" value, but an empty array means no grant is allowed and causes
-- all exchanges for that client to fail with unauthorized_client.
--
-- Normalize any existing empty arrays to the registration default, then add a
-- database constraint so future writes cannot reintroduce the state.

UPDATE public.oauth_clients
   SET grant_types = ARRAY['authorization_code']::text[]
 WHERE grant_types = ARRAY[]::text[];

ALTER TABLE public.oauth_clients
  ADD CONSTRAINT oauth_clients_grant_types_nonempty
  CHECK (cardinality(grant_types) > 0);

-- ROLLBACK:
-- ALTER TABLE public.oauth_clients
--   DROP CONSTRAINT IF EXISTS oauth_clients_grant_types_nonempty;
