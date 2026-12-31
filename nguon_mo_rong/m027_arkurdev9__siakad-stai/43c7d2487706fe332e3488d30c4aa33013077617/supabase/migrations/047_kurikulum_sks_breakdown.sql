-- Add detailed curriculum duration and SKS breakdown fields.

alter table public.kurikulum
  add column if not exists masa_studi_ideal integer not null default 8,
  add column if not exists sks_lulus integer not null default 0,
  add column if not exists sks_wajib integer not null default 0,
  add column if not exists sks_pilihan integer not null default 0;

update public.kurikulum
set
  sks_lulus = case when sks_lulus = 0 then coalesce(total_sks, 0) else sks_lulus end,
  sks_wajib = case when sks_wajib = 0 then coalesce(total_sks, 0) else sks_wajib end,
  sks_pilihan = coalesce(sks_pilihan, 0),
  masa_studi_ideal = coalesce(nullif(masa_studi_ideal, 0), 8)
where deleted_at is null;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'kurikulum_masa_studi_ideal_check'
  ) then
    alter table public.kurikulum
      add constraint kurikulum_masa_studi_ideal_check
      check (masa_studi_ideal between 1 and 20);
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'kurikulum_sks_non_negative_check'
  ) then
    alter table public.kurikulum
      add constraint kurikulum_sks_non_negative_check
      check (sks_lulus >= 0 and sks_wajib >= 0 and sks_pilihan >= 0);
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'kurikulum_sks_breakdown_check'
  ) then
    alter table public.kurikulum
      add constraint kurikulum_sks_breakdown_check
      check (sks_wajib + sks_pilihan <= sks_lulus);
  end if;
end $$;
