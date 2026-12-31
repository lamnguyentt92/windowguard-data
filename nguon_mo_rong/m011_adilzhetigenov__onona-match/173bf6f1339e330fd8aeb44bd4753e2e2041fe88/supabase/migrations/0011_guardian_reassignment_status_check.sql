-- Close the residual gap the whole-branch re-review found in
-- guardian_links_prevent_reassignment: the exemption for guardian_user_id/
-- accepted_at changes checked old.status='pending' and the relevant column
-- transitioning from null, but never required new.status='active' -- so a
-- primary user revoking a still-pending invite (status: pending -> revoked)
-- could still smuggle an arbitrary guardian_user_id into the same UPDATE.
-- Confirmed harmless in practice (every guardian-read policy and
-- listGuardianships require status='active', and reactivation is already
-- blocked, so no capability is conferred) -- but it left the exact
-- invariant this trigger's own comment claims to enforce, "only during
-- redemption, i.e. the transition to status='active'", unenforced on the
-- pending path. Verified via exhaustive case analysis that adding
-- `and new.status = 'active'` to both exemptions closes this without
-- regressing legitimate redemption, active-link revoke, or pending-invite
-- revoke.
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
     and not (old.guardian_user_id is null and old.status = 'pending' and new.status = 'active' and new.guardian_user_id is not null) then
    raise exception 'guardian_user_id can only be set once, during redemption of a pending invite';
  end if;
  if new.accepted_at is distinct from old.accepted_at
     and not (old.accepted_at is null and new.accepted_at is not null and old.status = 'pending' and new.status = 'active') then
    raise exception 'accepted_at can only be set once, during redemption of a pending invite';
  end if;
  return new;
end;
$$;
