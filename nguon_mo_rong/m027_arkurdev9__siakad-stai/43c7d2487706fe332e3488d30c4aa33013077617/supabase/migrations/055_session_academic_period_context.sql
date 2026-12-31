alter table public.auth_sessions
  add column if not exists active_academic_period_id uuid
  references public.tahun_akademik(id) on delete set null;

create index if not exists idx_auth_sessions_academic_period
  on public.auth_sessions(active_academic_period_id)
  where revoked_at is null;

