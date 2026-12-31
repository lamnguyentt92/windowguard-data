alter table public.auth_sessions
  add column if not exists device_label text,
  add column if not exists ip_hint text;

comment on column public.auth_sessions.device_label is
  'Coarse browser/operating-system label derived server-side; raw user-agent is not retained.';
comment on column public.auth_sessions.ip_hint is
  'Masked network hint for session recognition; the full IP address is not retained.';

create index if not exists idx_auth_sessions_user_created
  on public.auth_sessions(user_id, created_at desc);
