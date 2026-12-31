-- Add detailed semester windows and expose Semester menu.

alter table public.tahun_akademik
  add column if not exists tanggal_krs_mulai date,
  add column if not exists tanggal_krs_selesai date,
  add column if not exists tanggal_nilai_mulai date,
  add column if not exists tanggal_nilai_selesai date;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'tahun_akademik_krs_date_order_check'
  ) then
    alter table public.tahun_akademik
      add constraint tahun_akademik_krs_date_order_check
      check (
        tanggal_krs_mulai is null
        or tanggal_krs_selesai is null
        or tanggal_krs_selesai >= tanggal_krs_mulai
      );
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'tahun_akademik_nilai_date_order_check'
  ) then
    alter table public.tahun_akademik
      add constraint tahun_akademik_nilai_date_order_check
      check (
        tanggal_nilai_mulai is null
        or tanggal_nilai_selesai is null
        or tanggal_nilai_selesai >= tanggal_nilai_mulai
      );
  end if;
end $$;

insert into public.menus (key, label, href, icon, parent_key, sort_order, roles, is_active)
values (
  'master-data.semester',
  'Semester',
  '/dashboard/semester',
  'Calendar',
  'master-data',
  25,
  array['Admin', 'Prodi', 'Staff']::text[],
  true
)
on conflict (key) do update set
  label = excluded.label,
  href = excluded.href,
  icon = excluded.icon,
  parent_key = excluded.parent_key,
  sort_order = excluded.sort_order,
  roles = excluded.roles,
  is_active = true,
  deleted_at = null,
  updated_at = now();
