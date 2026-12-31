-- Close tenant leaks in workflow child tables and validate every critical
-- parent relationship at the database boundary. Application-side filters are
-- still required, but service-role mistakes can no longer create mixed-tenant
-- rows in PMB, registration, KRS, grades, or finance.

do $$
declare
  target_table text;
begin
  foreach target_table in array array[
    'krs_detail', 'nilai_akhir', 'pembayaran', 'pmb_pembayaran'
  ] loop
    execute format(
      'alter table public.%I add column if not exists institution_id uuid references public.institutions(id) on delete restrict',
      target_table
    );
  end loop;
end
$$;

update public.krs_detail child
set institution_id = parent.institution_id
from public.krs_header parent
where parent.id = child.id_krs_header
  and child.institution_id is null;

update public.nilai_akhir child
set institution_id = parent.institution_id
from public.jadwal_kuliah parent
where parent.id = child.jadwal_id
  and child.institution_id is null;

update public.pembayaran child
set institution_id = parent.institution_id
from public.tagihan parent
where parent.id = child.tagihan_id
  and child.institution_id is null;

update public.pmb_pembayaran child
set institution_id = parent.institution_id
from public.pmb_pendaftaran parent
where parent.id = child.pmb_pendaftaran_id
  and child.institution_id is null;

do $$
declare
  target_table text;
begin
  foreach target_table in array array[
    'krs_detail', 'nilai_akhir', 'pembayaran', 'pmb_pembayaran'
  ] loop
    if exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and information_schema.columns.table_name = target_table
        and column_name = 'institution_id'
    ) then
      execute format('alter table public.%I alter column institution_id set not null', target_table);
      execute format(
        'create index if not exists %I on public.%I(institution_id)',
        'idx_' || target_table || '_institution',
        target_table
      );
    end if;
  end loop;
end
$$;

-- Tenant values must be supplied by the application or derived by a BEFORE
-- trigger. A default pointing to the first institution would silently assign
-- rows from later tenants to the wrong owner.
do $$
declare
  table_name text;
begin
  foreach table_name in array array[
    'mahasiswa', 'dosen', 'kurikulum', 'mata_kuliah',
    'jadwal_kuliah', 'kalender_akademik', 'edom_questionnaires',
    'registrasi_semester', 'krs_header', 'krs_detail', 'nilai_akhir',
    'tagihan', 'pembayaran', 'pmb_biaya', 'pmb_pendaftaran',
    'pmb_jadwal_seleksi', 'pmb_nilai_seleksi', 'pmb_pembayaran', 'arus_kas'
  ] loop
    execute format('alter table public.%I alter column institution_id drop default', table_name);
  end loop;
end
$$;

create or replace function public.enforce_parent_row_institution()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  parent_id uuid;
  parent_institution_id uuid;
begin
  parent_id := nullif(to_jsonb(new) ->> tg_argv[0], '')::uuid;
  if parent_id is null then
    return new;
  end if;

  execute format('select institution_id from public.%I where id = $1', tg_argv[1])
    into parent_institution_id
    using parent_id;

  if parent_institution_id is null then
    raise exception 'Referenced % row does not exist.', tg_argv[1] using errcode = '23503';
  end if;

  if new.institution_id is null then
    new.institution_id := parent_institution_id;
  elsif new.institution_id <> parent_institution_id then
    raise exception 'Business row institution does not match its % parent.', tg_argv[1]
      using errcode = '42501';
  end if;

  return new;
end;
$$;

do $$
declare
  item record;
  trigger_name text;
begin
  for item in
    select * from (values
      ('mahasiswa', 'user_id', 'users'),
      ('mahasiswa', 'prodi_id', 'program_studi'),
      ('dosen', 'user_id', 'users'),
      ('dosen', 'homebase_prodi_id', 'program_studi'),
      ('kurikulum', 'prodi_id', 'program_studi'),
      ('mata_kuliah', 'prodi_id', 'program_studi'),
      ('mata_kuliah', 'kurikulum_id', 'kurikulum'),
      ('jadwal_kuliah', 'mata_kuliah_id', 'mata_kuliah'),
      ('jadwal_kuliah', 'dosen_id', 'dosen'),
      ('registrasi_semester', 'mahasiswa_id', 'mahasiswa'),
      ('registrasi_semester', 'tagihan_id', 'tagihan'),
      ('krs_header', 'id_mahasiswa', 'mahasiswa'),
      ('tagihan', 'mahasiswa_id', 'mahasiswa'),
      ('pmb_biaya', 'prodi_id', 'program_studi'),
      ('pmb_pendaftaran', 'prodi_pilihan_id', 'program_studi'),
      ('pmb_pendaftaran', 'pmb_biaya_id', 'pmb_biaya'),
      ('pmb_pendaftaran', 'user_id', 'users'),
      ('pmb_jadwal_seleksi', 'pmb_pendaftaran_id', 'pmb_pendaftaran'),
      ('pmb_nilai_seleksi', 'pmb_pendaftaran_id', 'pmb_pendaftaran'),
      ('krs_detail', 'id_krs_header', 'krs_header'),
      ('krs_detail', 'id_jadwal', 'jadwal_kuliah'),
      ('nilai_akhir', 'mahasiswa_id', 'mahasiswa'),
      ('nilai_akhir', 'jadwal_id', 'jadwal_kuliah'),
      ('pembayaran', 'tagihan_id', 'tagihan'),
      ('pmb_pembayaran', 'pmb_pendaftaran_id', 'pmb_pendaftaran')
    ) as guards(child_table, child_column, parent_table)
  loop
    trigger_name := 'trg_' || item.child_table || '_' || item.child_column || '_tenant_guard';
    execute format('drop trigger if exists %I on public.%I', trigger_name, item.child_table);
    execute format(
      'create trigger %I before insert or update of %I, institution_id on public.%I for each row execute function public.enforce_parent_row_institution(%L, %L)',
      trigger_name,
      item.child_column,
      item.child_table,
      item.child_column,
      item.parent_table
    );
  end loop;
end
$$;

create or replace function public.enforce_krs_detail_scope()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  header_period_id uuid;
  header_institution_id uuid;
  schedule_period_id uuid;
  schedule_institution_id uuid;
begin
  select id_tahun_akademik, institution_id
    into header_period_id, header_institution_id
  from public.krs_header
  where id = new.id_krs_header;

  select tahun_akademik_id, institution_id
    into schedule_period_id, schedule_institution_id
  from public.jadwal_kuliah
  where id = new.id_jadwal;

  if header_period_id is null or schedule_period_id is null then
    raise exception 'KRS header or class schedule does not exist.' using errcode = '23503';
  end if;

  if header_period_id <> schedule_period_id
     or header_institution_id <> schedule_institution_id then
    raise exception 'KRS detail must use a class from the same period and institution.'
      using errcode = '42501';
  end if;

  if new.institution_id is null then
    new.institution_id := header_institution_id;
  elsif new.institution_id <> header_institution_id then
    raise exception 'KRS detail institution does not match its header.' using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_krs_detail_scope_guard on public.krs_detail;
create trigger trg_krs_detail_scope_guard
before insert or update of id_krs_header, id_jadwal, institution_id
on public.krs_detail
for each row execute function public.enforce_krs_detail_scope();

create or replace function public.enforce_registration_billing_scope()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  bill_student_id uuid;
  bill_period_id uuid;
  bill_institution_id uuid;
begin
  if new.tagihan_id is null then
    return new;
  end if;

  select mahasiswa_id, tahun_akademik_id, institution_id
    into bill_student_id, bill_period_id, bill_institution_id
  from public.tagihan
  where id = new.tagihan_id;

  if bill_student_id is null then
    raise exception 'Registration bill does not exist.' using errcode = '23503';
  end if;

  if bill_student_id <> new.mahasiswa_id
     or bill_period_id <> new.tahun_akademik_id
     or bill_institution_id <> new.institution_id then
    raise exception 'Registration bill must belong to the same student, period, and institution.'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_registrasi_semester_billing_scope_guard on public.registrasi_semester;
create trigger trg_registrasi_semester_billing_scope_guard
before insert or update of mahasiswa_id, tahun_akademik_id, tagihan_id, institution_id
on public.registrasi_semester
for each row execute function public.enforce_registration_billing_scope();

create or replace function public.enforce_pmb_child_scope()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  registration_period_id uuid;
  registration_institution_id uuid;
begin
  select tahun_akademik_id, institution_id
    into registration_period_id, registration_institution_id
  from public.pmb_pendaftaran
  where id = new.pmb_pendaftaran_id;

  if registration_institution_id is null then
    raise exception 'PMB registration does not exist.' using errcode = '23503';
  end if;

  if new.tahun_akademik_id is null then
    new.tahun_akademik_id := registration_period_id;
  elsif registration_period_id is distinct from new.tahun_akademik_id then
    raise exception 'PMB child row period does not match its registration.' using errcode = '42501';
  end if;

  if new.institution_id is null then
    new.institution_id := registration_institution_id;
  elsif new.institution_id <> registration_institution_id then
    raise exception 'PMB child row institution does not match its registration.' using errcode = '42501';
  end if;

  return new;
end;
$$;

do $$
declare
  table_name text;
begin
  foreach table_name in array array['pmb_jadwal_seleksi', 'pmb_nilai_seleksi'] loop
    execute format('drop trigger if exists %I on public.%I', 'trg_' || table_name || '_scope_guard', table_name);
    execute format(
      'create trigger %I before insert or update of pmb_pendaftaran_id, tahun_akademik_id, institution_id on public.%I for each row execute function public.enforce_pmb_child_scope()',
      'trg_' || table_name || '_scope_guard',
      table_name
    );
  end loop;
end
$$;

-- Refuse to install the guards over already-corrupt relationships. This makes
-- a migration failure actionable instead of preserving hidden mixed scopes.
do $$
begin
  if exists (
    select 1
    from public.krs_detail detail
    join public.krs_header header on header.id = detail.id_krs_header
    join public.jadwal_kuliah schedule on schedule.id = detail.id_jadwal
    where header.institution_id <> schedule.institution_id
       or header.id_tahun_akademik <> schedule.tahun_akademik_id
  ) then
    raise exception 'Existing KRS detail rows cross an institution or academic-period boundary.';
  end if;

  if exists (
    select 1
    from public.registrasi_semester registration
    join public.tagihan bill on bill.id = registration.tagihan_id
    where registration.mahasiswa_id <> bill.mahasiswa_id
       or registration.tahun_akademik_id <> bill.tahun_akademik_id
       or registration.institution_id <> bill.institution_id
  ) then
    raise exception 'Existing semester registrations reference bills outside their scope.';
  end if;
end
$$;

comment on function public.enforce_parent_row_institution() is
  'Derives or validates institution_id against a referenced parent row.';
comment on function public.enforce_krs_detail_scope() is
  'Prevents a KRS detail from linking a header and class across tenant or period boundaries.';
