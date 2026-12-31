-- Repair API access for PMB selection tables created after the global service_role grants.

grant all privileges on table public.pmb_passing_grade to service_role;
grant all privileges on table public.pmb_jadwal_seleksi to service_role;
grant all privileges on table public.pmb_komponen_seleksi to service_role;
grant all privileges on table public.pmb_nilai_seleksi to service_role;

grant select on table public.pmb_passing_grade to authenticated;
grant select on table public.pmb_jadwal_seleksi to authenticated;
grant select on table public.pmb_komponen_seleksi to authenticated;
grant select on table public.pmb_nilai_seleksi to authenticated;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'pmb_passing_grade' and policyname = 'Service role manage pmb_passing_grade'
  ) then
    create policy "Service role manage pmb_passing_grade"
    on public.pmb_passing_grade for all
    to service_role
    using (true)
    with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'pmb_jadwal_seleksi' and policyname = 'Service role manage pmb_jadwal_seleksi'
  ) then
    create policy "Service role manage pmb_jadwal_seleksi"
    on public.pmb_jadwal_seleksi for all
    to service_role
    using (true)
    with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'pmb_komponen_seleksi' and policyname = 'Service role manage pmb_komponen_seleksi'
  ) then
    create policy "Service role manage pmb_komponen_seleksi"
    on public.pmb_komponen_seleksi for all
    to service_role
    using (true)
    with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'pmb_nilai_seleksi' and policyname = 'Service role manage pmb_nilai_seleksi'
  ) then
    create policy "Service role manage pmb_nilai_seleksi"
    on public.pmb_nilai_seleksi for all
    to service_role
    using (true)
    with check (true);
  end if;
end
$$;
