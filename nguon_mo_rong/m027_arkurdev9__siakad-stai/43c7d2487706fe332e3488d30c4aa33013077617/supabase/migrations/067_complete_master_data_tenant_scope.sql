-- Complete the direct tenant boundary for remaining master-data tables and
-- make human-readable codes unique inside an institution instead of globally.

alter table public.gedung
  add column if not exists institution_id uuid references public.institutions(id) on delete restrict;
alter table public.ruangan
  add column if not exists institution_id uuid references public.institutions(id) on delete restrict;
alter table public.kelas
  add column if not exists institution_id uuid references public.institutions(id) on delete restrict;

update public.gedung
set institution_id = '00000000-0000-4000-9000-000000000001'::uuid
where institution_id is null;

update public.ruangan room
set institution_id = coalesce(
  (select building.institution_id from public.gedung building where building.id = room.gedung_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where room.institution_id is null;

update public.kelas class
set institution_id = coalesce(
  (select program.institution_id from public.program_studi program where program.id = class.prodi_id),
  '00000000-0000-4000-9000-000000000001'::uuid
)
where class.institution_id is null;

alter table public.gedung alter column institution_id set not null;
alter table public.ruangan alter column institution_id set not null;
alter table public.kelas alter column institution_id set not null;

create index if not exists idx_gedung_institution on public.gedung(institution_id);
create index if not exists idx_ruangan_institution on public.ruangan(institution_id);
create index if not exists idx_kelas_institution on public.kelas(institution_id);

drop trigger if exists trg_ruangan_gedung_id_tenant_guard on public.ruangan;
create trigger trg_ruangan_gedung_id_tenant_guard
before insert or update of gedung_id, institution_id on public.ruangan
for each row execute function public.enforce_parent_row_institution('gedung_id', 'gedung');

drop trigger if exists trg_kelas_prodi_id_tenant_guard on public.kelas;
create trigger trg_kelas_prodi_id_tenant_guard
before insert or update of prodi_id, institution_id on public.kelas
for each row execute function public.enforce_parent_row_institution('prodi_id', 'program_studi');

alter table public.kampus drop constraint if exists kampus_kode_key;
alter table public.fakultas drop constraint if exists fakultas_kode_key;
alter table public.program_studi drop constraint if exists program_studi_kode_key;
alter table public.gedung drop constraint if exists gedung_kode_key;
alter table public.ruangan drop constraint if exists ruangan_kode_key;
alter table public.kelas drop constraint if exists kelas_kode_key;
alter table public.kurikulum drop constraint if exists kurikulum_kode_key;
alter table public.mata_kuliah drop constraint if exists mata_kuliah_kode_key;
alter table public.mahasiswa drop constraint if exists mahasiswa_nim_key;
alter table public.dosen drop constraint if exists dosen_nidn_key;

alter table public.kampus add constraint kampus_institution_kode_key unique (institution_id, kode);
alter table public.fakultas add constraint fakultas_institution_kode_key unique (institution_id, kode);
alter table public.program_studi add constraint program_studi_institution_kode_key unique (institution_id, kode);
alter table public.gedung add constraint gedung_institution_kode_key unique (institution_id, kode);
alter table public.ruangan add constraint ruangan_institution_kode_key unique (institution_id, kode);
alter table public.kelas add constraint kelas_institution_kode_key unique (institution_id, kode);
alter table public.kurikulum add constraint kurikulum_institution_kode_key unique (institution_id, kode);
alter table public.mata_kuliah add constraint mata_kuliah_institution_kode_key unique (institution_id, kode);
alter table public.mahasiswa add constraint mahasiswa_institution_nim_key unique (institution_id, nim);
alter table public.dosen add constraint dosen_institution_nidn_key unique (institution_id, nidn);

comment on column public.gedung.institution_id is 'Owning institution for building master data.';
comment on column public.ruangan.institution_id is 'Owning institution, validated against its building.';
comment on column public.kelas.institution_id is 'Owning institution, validated against its study program.';
