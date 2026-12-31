-- Final-review fix wave: harden guardian_links against client-supplied
-- invite_code/expires_at values, close a defense-in-depth gap in the
-- reassignment-prevention trigger, add a DELETE policy so users can erase
-- their own Islamic profile details, and require the reader (not just the
-- subject) to be selfie-verified before islamic_profile_details is visible.

-- 1) invite_code and expires_at are now always server-generated, regardless
--    of what a client inserts. guardian_links_insert_own only ever
--    constrained which row could be inserted (primary_user_id/guardian_user_id/
--    status) -- it never constrained these two values, so a modified client
--    could previously set a short guessable invite_code or a far-future
--    expires_at on its own link. This trigger closes that gap the same way
--    guardian_links_prevent_reassignment closes the analogous UPDATE gap.
create or replace function public.guardian_links_pin_invite_fields() returns trigger
  language plpgsql set search_path = '' as $$
begin
  new.invite_code := gen_random_uuid()::text;
  new.expires_at := now() + interval '7 days';
  return new;
end;
$$;

create trigger guardian_links_pin_invite_fields_trigger
  before insert on public.guardian_links
  for each row execute function public.guardian_links_pin_invite_fields();

-- 2) Extend the reassignment-prevention trigger: guardian_user_id and
--    accepted_at were previously not in the frozen-column list. A revoking
--    primary user (the only client-reachable UPDATE path) could smuggle a
--    changed guardian_user_id into the same statement that sets
--    status = 'revoked'. Not currently exploitable -- the revoke policy's
--    WITH CHECK forces status = 'revoked', and every guardian read policy
--    requires status = 'active' -- but that safety is incidental, resting on
--    a different mechanism than the one that exists to freeze identity
--    columns. This makes it structural instead.
--
--    guardian_user_id and accepted_at may change ONLY during the exact
--    transition redeem_guardian_invite performs: from
--    (status = 'pending', guardian_user_id is null, accepted_at is null) to
--    (status = 'active', guardian_user_id = <claimer>, accepted_at = now()).
--    Any other attempt to change either column is rejected.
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
  if new.guardian_user_id is distinct from old.guardian_user_id
     and not (old.guardian_user_id is null and old.status = 'pending' and new.guardian_user_id is not null) then
    raise exception 'guardian_user_id can only be set once, during redemption of a pending invite';
  end if;
  if new.accepted_at is distinct from old.accepted_at
     and not (old.accepted_at is null and new.accepted_at is not null and old.status = 'pending') then
    raise exception 'accepted_at can only be set once, during redemption of a pending invite';
  end if;
  return new;
end;
$$;

-- 3) Users can erase their own Islamic profile details (no DELETE policy
--    existed previously -- turning Islamic Mode's expanded fields off was
--    impossible without deleting the whole account).
create policy "islamic_profile_details_delete_own" on public.islamic_profile_details
  for delete to authenticated using (auth.uid() = user_id);

-- 4) Reciprocal verification: islamic_profile_details_select_discoverable
--    previously gated only on the SUBJECT's verification. Religious
--    affiliation is more sensitive than a display name -- require the
--    READER to also be selfie-verified before they can see it, so an
--    unverified account (including a guardian-only account with no profile)
--    can no longer enumerate this data for every verified user.
drop policy "islamic_profile_details_select_discoverable" on public.islamic_profile_details;

create policy "islamic_profile_details_select_discoverable" on public.islamic_profile_details
  for select to authenticated using (
    public.is_selfie_verified(user_id) and public.is_selfie_verified(auth.uid())
  );
