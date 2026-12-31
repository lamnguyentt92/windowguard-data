create type guardian_link_status as enum ('pending', 'active', 'revoked');

create table public.guardian_links (
  id uuid primary key default gen_random_uuid(),
  primary_user_id uuid not null references auth.users(id) on delete cascade,
  guardian_user_id uuid references auth.users(id) on delete cascade,
  invite_code text not null unique,
  status guardian_link_status not null default 'pending',
  expires_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  constraint guardian_links_no_self_guardian
    check (guardian_user_id is null or guardian_user_id <> primary_user_id),
  constraint guardian_links_active_requires_guardian
    check (status <> 'active' or guardian_user_id is not null)
);

alter table public.guardian_links enable row level security;

create policy "guardian_links_select_related" on public.guardian_links
  for select to authenticated using (
    auth.uid() = primary_user_id or auth.uid() = guardian_user_id
  );

create policy "guardian_links_insert_own" on public.guardian_links
  for insert to authenticated with check (
    auth.uid() = primary_user_id and guardian_user_id is null and status = 'pending'
  );

-- Revocation: only the primary user, at any time, regardless of current status. This is
-- now the ONLY UPDATE policy a normal authenticated client can reach — redemption goes
-- through the security definer function below instead — so there is no second permissive
-- policy for its WITH CHECK to be OR-ed against.
create policy "guardian_links_update_revoke" on public.guardian_links
  for update to authenticated
  using (auth.uid() = primary_user_id)
  with check (auth.uid() = primary_user_id and status = 'revoked');

-- Redemption: the caller must supply the actual invite_code (the real capability token,
-- verified server-side against this exact value — not just "some pending row exists").
-- security definer makes this function's internal UPDATE run as the function's owner (the
-- table owner), which is exempt from RLS since this table is never FORCE ROW LEVEL
-- SECURITY — so the legitimate caller doesn't need SELECT visibility on a row they don't
-- participate in yet, closing the "matches zero rows" defect the old UPDATE-policy design
-- had. The function's own WHERE clause is the real security boundary here, not RLS.
-- `set search_path = ''` is a separate hardening: it closes a search-path-hijack vector
-- (an attacker-controlled schema shadowing an unqualified name) — it does not itself grant
-- or contribute to the RLS bypass above. Every reference in this function is already
-- schema-qualified or a pg_catalog builtin, so the empty path costs nothing.
create or replace function public.redeem_guardian_invite(p_invite_code text)
  returns public.guardian_links
  language plpgsql security definer set search_path = '' as $$
declare
  v_row public.guardian_links;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  update public.guardian_links
  set guardian_user_id = auth.uid(), status = 'active', accepted_at = now()
  where invite_code = p_invite_code
    and status = 'pending'
    and expires_at > now()
    and guardian_user_id is null
    and primary_user_id <> auth.uid()
  returning * into v_row;

  if not found then
    raise exception 'invalid, expired, or already-claimed invite code';
  end if;

  return v_row;
end;
$$;

revoke all on function public.redeem_guardian_invite(text) from public, anon;
grant execute on function public.redeem_guardian_invite(text) to authenticated;

-- RLS `with check` only validates the NEW row — it cannot see the OLD row's values, so it
-- cannot by itself stop a revoking user from also smuggling changed identity/timing columns
-- into their UPDATE. This trigger closes that gap. It fires on every UPDATE regardless of
-- how it was issued (the client-facing revoke policy, or this function's own internal
-- UPDATE), since trigger dispatch is independent of RLS.
create or replace function public.guardian_links_prevent_reassignment() returns trigger
  language plpgsql set search_path = '' as $$
begin
  if new.primary_user_id is distinct from old.primary_user_id
     or new.invite_code is distinct from old.invite_code
     or new.id is distinct from old.id
     or new.created_at is distinct from old.created_at
     or new.expires_at is distinct from old.expires_at then
    raise exception 'primary_user_id, invite_code, id, created_at, and expires_at cannot be changed';
  end if;
  if old.status = 'revoked' and new.status <> 'revoked' then
    raise exception 'a revoked guardian link cannot be reactivated';
  end if;
  return new;
end;
$$;

create trigger guardian_links_prevent_reassignment_trigger
  before update on public.guardian_links
  for each row execute function public.guardian_links_prevent_reassignment();

-- Task 11's guardian-visibility policies on matches/conversations/messages each join
-- through guardian_links filtered on guardian_user_id + status = 'active' — index that
-- exact access pattern now rather than after Task 11 lands.
create index on public.guardian_links (guardian_user_id) where status = 'active';
create index on public.guardian_links (primary_user_id);
