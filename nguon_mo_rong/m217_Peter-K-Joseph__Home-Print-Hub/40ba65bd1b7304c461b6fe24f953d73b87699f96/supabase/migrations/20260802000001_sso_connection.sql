-- Network Print Hub — SSO connection
-- =====================================================================
-- Stores the single OIDC connection to the central Identity (SSO) app,
-- established via the runtime "connect" handshake (Settings → Single
-- Sign-On). Holds the client credentials + discovered endpoints so the
-- app can run the authorization-code login flow directly against the SSO.
--
-- This row carries a client_secret, so it is service-role only: RLS is
-- ENABLED with NO policies, meaning anon/authenticated roles can't read
-- or write it. All access goes through createServiceClient() on the
-- server (see src/lib/sso.ts).
-- =====================================================================

create table public.sso_connection (
  -- Singleton row: id is always true.
  id                     boolean primary key default true,
  sso_base_url           text not null,   -- what the admin typed (exchange host)
  issuer                 text not null,   -- OIDC issuer (from discovery)
  client_id              text not null,
  client_secret          text not null,
  authorization_endpoint text not null,
  token_endpoint         text not null,
  userinfo_endpoint      text,
  jwks_uri               text not null,
  scopes                 text[] not null default '{openid,profile,email}',
  connected_at           timestamptz not null default now(),
  connected_by           uuid references auth.users (id),
  constraint sso_connection_singleton check (id)
);

comment on table public.sso_connection is
  'Singleton OIDC connection to the central Identity app. Service-role only (RLS on, no policies) — carries a client_secret.';

alter table public.sso_connection enable row level security;
-- Intentionally NO policies: only the service role may touch this table.

-- Table privileges: only the service role. RLS (above) already blocks
-- anon/authenticated, but we also withhold the table grants from them so the
-- client_secret is never reachable from a browser session.
grant select, insert, update, delete on public.sso_connection to service_role;
revoke all on public.sso_connection from anon, authenticated;
