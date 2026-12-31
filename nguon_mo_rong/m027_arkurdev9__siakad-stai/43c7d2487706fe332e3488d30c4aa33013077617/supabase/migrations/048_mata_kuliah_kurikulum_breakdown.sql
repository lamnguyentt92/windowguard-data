-- Add curriculum relation and SKS breakdown fields for mata kuliah.

alter table public.mata_kuliah
  add column if not exists kurikulum_id uuid references public.kurikulum(id) on delete set null,
  add column if not exists sks_tatap_muka integer not null default 0,
  add column if not exists sks_praktikum integer not null default 0,
  add column if not exists sks_lapangan integer not null default 0,
  add column if not exists kelompok_mk text;

update public.mata_kuliah
set
  sks_tatap_muka = case when sks_tatap_muka = 0 then coalesce(sks, 0) else sks_tatap_muka end,
  sks_praktikum = coalesce(sks_praktikum, 0),
  sks_lapangan = coalesce(sks_lapangan, 0),
  kelompok_mk = coalesce(kelompok_mk, 'MKU/MKDU')
where deleted_at is null;

create index if not exists idx_mata_kuliah_kurikulum on public.mata_kuliah(kurikulum_id) where deleted_at is null;
create index if not exists idx_mata_kuliah_prodi_semester on public.mata_kuliah(prodi_id, semester) where deleted_at is null;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'mata_kuliah_sks_breakdown_check'
  ) then
    alter table public.mata_kuliah
      add constraint mata_kuliah_sks_breakdown_check
      check (sks_tatap_muka >= 0 and sks_praktikum >= 0 and sks_lapangan >= 0);
  end if;
end $$;
