-- Propagate the institution boundary to period-sensitive business tables.
-- Application filters remain important, but these triggers make cross-tenant
-- writes fail closed at the database boundary.

do $$
declare
  table_name text;
begin
  foreach table_name in array array[
    'mahasiswa', 'dosen', 'kurikulum', 'mata_kuliah',
    'jadwal_kuliah', 'kalender_akademik', 'edom_questionnaires',
    'registrasi_semester', 'krs_header', 'tagihan', 'pmb_biaya',
    'pmb_pendaftaran', 'pmb_jadwal_seleksi', 'pmb_nilai_seleksi', 'arus_kas'
  ] loop
    execute format(
      'alter table public.%I add column if not exists institution_id uuid references public.institutions(id) on delete restrict',
      table_name
    );
  end loop;
end
$$;

-- Master entities inherit their institution from their owning user/prodi.
update public.mahasiswa m
set institution_id = coalesce(
  (select u.institution_id from public.users u where u.id = m.user_id),
  (select p.institution_id from public.program_studi p where p.id = m.prodi_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where m.institution_id is null;

update public.dosen d
set institution_id = coalesce(
  (select u.institution_id from public.users u where u.id = d.user_id),
  (select p.institution_id from public.program_studi p where p.id = d.homebase_prodi_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where d.institution_id is null;

update public.kurikulum k
set institution_id = coalesce(
  (select p.institution_id from public.program_studi p where p.id = k.prodi_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where k.institution_id is null;

update public.mata_kuliah m
set institution_id = coalesce(
  (select p.institution_id from public.program_studi p where p.id = m.prodi_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where m.institution_id is null;

-- Periodic entities inherit their institution from tahun_akademik.
update public.jadwal_kuliah x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.kalender_akademik x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.edom_questionnaires x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.registrasi_semester x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.krs_header x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.id_tahun_akademik), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.tagihan x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.pmb_biaya x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.pmb_pendaftaran x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.pmb_jadwal_seleksi x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.pmb_nilai_seleksi x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;
update public.arus_kas x set institution_id = coalesce((select t.institution_id from public.tahun_akademik t where t.id = x.tahun_akademik_id), '00000000-0000-4000-9000-000000000001'::uuid) where institution_id is null;

do $$
declare
  table_name text;
begin
  foreach table_name in array array[
    'mahasiswa', 'dosen', 'kurikulum', 'mata_kuliah',
    'jadwal_kuliah', 'kalender_akademik', 'edom_questionnaires',
    'registrasi_semester', 'krs_header', 'tagihan', 'pmb_biaya',
    'pmb_pendaftaran', 'pmb_jadwal_seleksi', 'pmb_nilai_seleksi', 'arus_kas'
  ] loop
    execute format(
      'alter table public.%I alter column institution_id set default %L::uuid, alter column institution_id set not null',
      table_name,
      '00000000-0000-4000-9000-000000000001'
    );
    execute format(
      'create index if not exists %I on public.%I(institution_id)',
      'idx_' || table_name || '_institution',
      table_name
    );
  end loop;
end
$$;

create or replace function public.enforce_period_row_institution()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  period_id uuid;
  expected_institution_id uuid;
begin
  period_id := nullif(to_jsonb(new) ->> tg_argv[0], '')::uuid;
  if period_id is null then
    return new;
  end if;

  select institution_id into expected_institution_id
  from public.tahun_akademik
  where id = period_id;

  if expected_institution_id is null then
    raise exception 'Academic period does not exist.' using errcode = '23503';
  end if;

  if new.institution_id is null then
    new.institution_id := expected_institution_id;
  elsif new.institution_id <> expected_institution_id then
    raise exception 'Business row institution does not match its academic period.' using errcode = '42501';
  end if;

  return new;
end;
$$;

do $$
declare
  item text[];
  trigger_name text;
begin
  foreach item slice 1 in array array[
    array['jadwal_kuliah', 'tahun_akademik_id'],
    array['kalender_akademik', 'tahun_akademik_id'],
    array['edom_questionnaires', 'tahun_akademik_id'],
    array['registrasi_semester', 'tahun_akademik_id'],
    array['krs_header', 'id_tahun_akademik'],
    array['tagihan', 'tahun_akademik_id'],
    array['pmb_biaya', 'tahun_akademik_id'],
    array['pmb_pendaftaran', 'tahun_akademik_id'],
    array['pmb_jadwal_seleksi', 'tahun_akademik_id'],
    array['pmb_nilai_seleksi', 'tahun_akademik_id'],
    array['arus_kas', 'tahun_akademik_id']
  ] loop
    trigger_name := 'trg_' || item[1] || '_institution_guard';
    execute format('drop trigger if exists %I on public.%I', trigger_name, item[1]);
    execute format(
      'create trigger %I before insert or update of %I, institution_id on public.%I for each row execute function public.enforce_period_row_institution(%L)',
      trigger_name,
      item[2],
      item[1],
      item[2]
    );
  end loop;
end
$$;

comment on function public.enforce_period_row_institution() is
  'Rejects period-sensitive writes whose institution_id differs from the selected academic period tenant.';
