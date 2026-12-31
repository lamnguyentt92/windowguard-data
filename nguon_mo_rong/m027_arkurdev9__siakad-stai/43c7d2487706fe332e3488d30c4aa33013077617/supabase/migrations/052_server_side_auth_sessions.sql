create table if not exists public.auth_sessions (
  id uuid primary key default gen_random_uuid(),
  token_hash text not null unique,
  user_id uuid not null references public.users(id) on delete cascade,
  active_role text not null,
  user_agent_hash text,
  ip_hash text,
  created_at timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  revoke_reason text,
  constraint auth_sessions_expiry_after_creation check (expires_at > created_at)
);

create index if not exists idx_auth_sessions_user_active
  on public.auth_sessions (user_id, last_activity_at desc)
  where revoked_at is null;

create index if not exists idx_auth_sessions_expiry
  on public.auth_sessions (expires_at)
  where revoked_at is null;

alter table public.auth_sessions enable row level security;

comment on table public.auth_sessions is
  'Server-side revocable application sessions. Browser cookies only contain the opaque token.';

revoke all on table public.auth_sessions from anon, authenticated;

