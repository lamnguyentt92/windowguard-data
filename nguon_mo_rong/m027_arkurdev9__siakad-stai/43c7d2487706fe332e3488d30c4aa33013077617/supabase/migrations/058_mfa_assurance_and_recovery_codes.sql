alter table public.auth_sessions
  add column if not exists assurance_level text not null default 'aal1',
  add column if not exists step_up_at timestamptz;

alter table public.auth_sessions
  drop constraint if exists auth_sessions_assurance_level_check;
alter table public.auth_sessions
  add constraint auth_sessions_assurance_level_check
  check (assurance_level in ('aal1', 'aal2'));

create table if not exists public.user_mfa_recovery_codes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  code_hash text not null,
  used_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, code_hash)
);

create index if not exists idx_user_mfa_recovery_codes_available
  on public.user_mfa_recovery_codes(user_id, created_at)
  where used_at is null;

alter table public.user_mfa_recovery_codes enable row level security;
revoke all on table public.user_mfa_recovery_codes from anon, authenticated;
grant all on table public.user_mfa_recovery_codes to service_role;

create or replace function public.replace_mfa_recovery_codes(
  p_user_id uuid,
  p_code_hashes text[]
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if coalesce(array_length(p_code_hashes, 1), 0) < 1
     or coalesce(array_length(p_code_hashes, 1), 0) > 20 then
    raise exception 'invalid recovery code count';
  end if;

  delete from public.user_mfa_recovery_codes where user_id = p_user_id;
  insert into public.user_mfa_recovery_codes(user_id, code_hash)
  select p_user_id, value
  from unnest(p_code_hashes) as value;
end;
$$;

revoke all on function public.replace_mfa_recovery_codes(uuid, text[]) from public, anon, authenticated;
grant execute on function public.replace_mfa_recovery_codes(uuid, text[]) to service_role;

create or replace function public.consume_mfa_recovery_code(
  p_user_id uuid,
  p_code_hash text
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_code_id uuid;
begin
  select id into v_code_id
  from public.user_mfa_recovery_codes
  where user_id = p_user_id
    and code_hash = p_code_hash
    and used_at is null
  for update skip locked;

  if v_code_id is null then return false; end if;

  update public.user_mfa_recovery_codes
  set used_at = now()
  where id = v_code_id and used_at is null;

  return found;
end;
$$;

revoke all on function public.consume_mfa_recovery_code(uuid, text) from public, anon, authenticated;
grant execute on function public.consume_mfa_recovery_code(uuid, text) to service_role;
