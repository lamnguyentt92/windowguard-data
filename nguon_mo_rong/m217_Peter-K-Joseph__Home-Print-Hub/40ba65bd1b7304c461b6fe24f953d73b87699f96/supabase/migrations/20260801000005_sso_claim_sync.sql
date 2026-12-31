-- =====================================================================
-- SSO claim propagation (Identity Provider → Supabase → app)
--
-- When a user signs in via the external Identity Provider, GoTrue writes the
-- OIDC claims (incl. has_printer_app_access / is_print_auditor) into
-- auth.users.raw_user_meta_data. Keep public.profiles — the app's source of
-- truth for RLS + display — in step on EVERY login, and make the access-token
-- hook fall back to the IdP claims if the profile hasn't caught up yet.
-- The Identity app therefore stays the source of truth for access.
-- =====================================================================

-- Re-sync profile flags from the auth user's IdP metadata on every update
-- (GoTrue updates raw_user_meta_data on each external login).
create or replace function public.sync_profile_from_identity()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  update public.profiles p set
    has_printer_app_access = coalesce(
      (new.raw_user_meta_data ->> 'has_printer_app_access')::boolean,
      p.has_printer_app_access),
    is_print_auditor = coalesce(
      (new.raw_user_meta_data ->> 'is_print_auditor')::boolean,
      p.is_print_auditor),
    full_name = coalesce(
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      p.full_name),
    avatar_url = coalesce(
      new.raw_user_meta_data ->> 'avatar_url',
      p.avatar_url)
  where p.id = new.id;
  return new;
end;
$$;

drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated
  after update on auth.users
  for each row execute function public.sync_profile_from_identity();

-- Hook: prefer profiles, fall back to the IdP claims on the auth user.
create or replace function public.custom_access_token_hook(event jsonb)
returns jsonb
language plpgsql
stable
as $$
declare
  claims jsonb;
  uid uuid;
  has_access boolean;
  is_auditor boolean;
begin
  uid := (event ->> 'user_id')::uuid;

  select p.has_printer_app_access, p.is_print_auditor
    into has_access, is_auditor
  from public.profiles p
  where p.id = uid;

  -- Fall back to the IdP-provided metadata on the auth user.
  if not coalesce(has_access, false) or is_auditor is null then
    select
      coalesce((u.raw_user_meta_data ->> 'has_printer_app_access')::boolean, has_access, false),
      coalesce((u.raw_user_meta_data ->> 'is_print_auditor')::boolean, is_auditor, false)
      into has_access, is_auditor
    from auth.users u
    where u.id = uid;
  end if;

  claims := event -> 'claims';
  claims := jsonb_set(claims, '{has_printer_app_access}', to_jsonb(coalesce(has_access, false)));
  claims := jsonb_set(claims, '{is_print_auditor}', to_jsonb(coalesce(is_auditor, false)));
  event := jsonb_set(event, '{claims}', claims);
  return event;
end;
$$;

grant execute on function public.custom_access_token_hook(jsonb) to supabase_auth_admin;
revoke execute on function public.custom_access_token_hook(jsonb) from authenticated, anon, public;
