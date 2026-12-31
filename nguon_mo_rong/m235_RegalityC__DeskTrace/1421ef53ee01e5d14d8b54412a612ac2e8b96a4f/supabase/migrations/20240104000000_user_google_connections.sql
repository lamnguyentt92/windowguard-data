-- Per-user Google OAuth connections and user-owned workspace data.

create table if not exists google_connections (
  id            uuid primary key default uuid_generate_v4(),
  user_id       uuid not null unique references auth.users(id) on delete cascade,
  google_email  text,
  scopes        text[] not null default '{}',
  access_token  text not null,
  refresh_token text,
  expires_at    timestamptz,
  connected_at  timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index if not exists google_connections_user_id_idx on google_connections(user_id);

alter table google_connections enable row level security;

drop policy if exists "service role all" on google_connections;
create policy "service role all" on google_connections
  for all
  using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

alter table meetings
  add column if not exists user_id uuid references auth.users(id) on delete set null;

alter table batons
  add column if not exists user_id uuid references auth.users(id) on delete set null;

alter table pomo_sessions
  add column if not exists user_id uuid references auth.users(id) on delete set null;

create index if not exists meetings_user_id_scheduled_at_idx on meetings(user_id, scheduled_at);
create index if not exists batons_user_id_created_at_idx on batons(user_id, created_at desc);
create index if not exists pomo_sessions_user_id_created_at_idx on pomo_sessions(user_id, created_at desc);
