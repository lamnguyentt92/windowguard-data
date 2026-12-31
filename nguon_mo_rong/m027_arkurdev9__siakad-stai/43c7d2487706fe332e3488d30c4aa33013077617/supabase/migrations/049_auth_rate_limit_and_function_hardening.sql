-- Production authentication hardening.

create table if not exists public.auth_rate_limits (
  key_hash text primary key,
  attempts integer not null default 0 check (attempts >= 0),
  window_started_at timestamptz not null default now(),
  blocked_until timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.auth_rate_limits enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'auth_rate_limits'
      and policyname = 'Service role manage auth rate limits'
  ) then
    create policy "Service role manage auth rate limits"
      on public.auth_rate_limits
      for all
      to service_role
      using (true)
      with check (true);
  end if;
end
$$;

create or replace function public.consume_auth_rate_limit(
  p_key_hash text,
  p_max_attempts integer default 5,
  p_window_seconds integer default 900,
  p_block_seconds integer default 900
)
returns table (allowed boolean, retry_after_seconds integer)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_row public.auth_rate_limits%rowtype;
  current_time timestamptz := clock_timestamp();
  next_attempts integer;
begin
  if p_key_hash is null
    or length(p_key_hash) < 32
    or p_max_attempts < 1
    or p_window_seconds < 1
    or p_block_seconds < 1
  then
    raise exception 'Invalid rate-limit parameters';
  end if;

  select *
  into current_row
  from public.auth_rate_limits
  where key_hash = p_key_hash
  for update;

  if not found then
    insert into public.auth_rate_limits (key_hash, attempts, window_started_at, updated_at)
    values (p_key_hash, 1, current_time, current_time);
    return query select true, 0;
    return;
  end if;

  if current_row.blocked_until is not null and current_row.blocked_until > current_time then
    return query
      select false, greatest(1, ceil(extract(epoch from current_row.blocked_until - current_time))::integer);
    return;
  end if;

  if current_row.window_started_at + make_interval(secs => p_window_seconds) <= current_time then
    update public.auth_rate_limits
    set attempts = 1,
        window_started_at = current_time,
        blocked_until = null,
        updated_at = current_time
    where key_hash = p_key_hash;

    return query select true, 0;
    return;
  end if;

  next_attempts := current_row.attempts + 1;

  if next_attempts > p_max_attempts then
    update public.auth_rate_limits
    set attempts = next_attempts,
        blocked_until = current_time + make_interval(secs => p_block_seconds),
        updated_at = current_time
    where key_hash = p_key_hash;

    return query select false, p_block_seconds;
    return;
  end if;

  update public.auth_rate_limits
  set attempts = next_attempts,
      blocked_until = null,
      updated_at = current_time
  where key_hash = p_key_hash;

  return query select true, 0;
end;
$$;

create or replace function public.clear_auth_rate_limit(p_key_hash text)
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
  delete from public.auth_rate_limits where key_hash = p_key_hash;
$$;

revoke all on function public.consume_auth_rate_limit(text, integer, integer, integer) from public, anon, authenticated;
revoke all on function public.clear_auth_rate_limit(text) from public, anon, authenticated;
grant execute on function public.consume_auth_rate_limit(text, integer, integer, integer) to service_role;
grant execute on function public.clear_auth_rate_limit(text) to service_role;

-- Existing SECURITY DEFINER trigger function must not inherit a mutable search_path.
alter function public.handle_new_profile() set search_path = public, auth, pg_temp;

