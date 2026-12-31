create function public.is_selfie_verified(uid uuid) returns boolean
  language sql security definer stable set search_path = public as $$
    select exists (
      select 1 from public.verification_status v
      where v.user_id = uid and v.selfie_status = 'passed'
    );
  $$;

revoke execute on function public.is_selfie_verified(uuid) from public, anon;
grant execute on function public.is_selfie_verified(uuid) to authenticated;

create policy "profiles_select_discoverable" on public.profiles
  for select to authenticated using (public.is_selfie_verified(profiles.id));
