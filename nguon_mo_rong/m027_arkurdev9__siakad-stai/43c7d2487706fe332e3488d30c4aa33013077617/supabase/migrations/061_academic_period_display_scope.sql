-- Make the academic period an explicit display/query dimension for workflows
-- that previously relied on global active-year lookups or indirect dates.

alter table public.pmb_pendaftaran
  add column if not exists tahun_akademik_id uuid
  references public.tahun_akademik(id) on delete restrict;

update public.pmb_pendaftaran p
set tahun_akademik_id = b.tahun_akademik_id
from public.pmb_biaya b
where b.id = p.pmb_biaya_id
  and p.tahun_akademik_id is null;

update public.pmb_pendaftaran p
set tahun_akademik_id = (
  select ta.id
  from public.tahun_akademik ta
  where p.created_at::date between ta.tanggal_mulai and ta.tanggal_selesai
  order by ta.tanggal_mulai desc
  limit 1
)
where p.tahun_akademik_id is null;

update public.pmb_pendaftaran p
set tahun_akademik_id = (
  select ta.id from public.tahun_akademik ta
  where ta.is_aktif = true
  order by ta.tanggal_mulai desc
  limit 1
)
where p.tahun_akademik_id is null;

create index if not exists idx_pmb_pendaftaran_academic_period
  on public.pmb_pendaftaran(tahun_akademik_id, created_at desc);

alter table public.pmb_jadwal_seleksi
  add column if not exists tahun_akademik_id uuid
  references public.tahun_akademik(id) on delete restrict;
update public.pmb_jadwal_seleksi s
set tahun_akademik_id = p.tahun_akademik_id
from public.pmb_pendaftaran p
where p.id = s.pmb_pendaftaran_id
  and s.tahun_akademik_id is distinct from p.tahun_akademik_id;
create index if not exists idx_pmb_jadwal_seleksi_academic_period
  on public.pmb_jadwal_seleksi(tahun_akademik_id, scheduled_at);

alter table public.pmb_nilai_seleksi
  add column if not exists tahun_akademik_id uuid
  references public.tahun_akademik(id) on delete restrict;
update public.pmb_nilai_seleksi n
set tahun_akademik_id = p.tahun_akademik_id
from public.pmb_pendaftaran p
where p.id = n.pmb_pendaftaran_id
  and n.tahun_akademik_id is distinct from p.tahun_akademik_id;
create index if not exists idx_pmb_nilai_seleksi_academic_period
  on public.pmb_nilai_seleksi(tahun_akademik_id, created_at desc);

create or replace function public.enforce_pmb_academic_period()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  expected_period_id uuid;
begin
  select tahun_akademik_id into expected_period_id
  from public.pmb_pendaftaran
  where id = new.pmb_pendaftaran_id;

  if expected_period_id is null then
    raise exception 'PMB registration does not have an academic period.';
  end if;

  if new.tahun_akademik_id is null then
    new.tahun_akademik_id := expected_period_id;
  elsif new.tahun_akademik_id <> expected_period_id then
    raise exception 'PMB selection period does not match its registration.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_pmb_jadwal_seleksi_period_guard on public.pmb_jadwal_seleksi;
create trigger trg_pmb_jadwal_seleksi_period_guard
  before insert or update of pmb_pendaftaran_id, tahun_akademik_id
  on public.pmb_jadwal_seleksi
  for each row execute function public.enforce_pmb_academic_period();

drop trigger if exists trg_pmb_nilai_seleksi_period_guard on public.pmb_nilai_seleksi;
create trigger trg_pmb_nilai_seleksi_period_guard
  before insert or update of pmb_pendaftaran_id, tahun_akademik_id
  on public.pmb_nilai_seleksi
  for each row execute function public.enforce_pmb_academic_period();

alter table public.arus_kas
  add column if not exists tahun_akademik_id uuid
  references public.tahun_akademik(id) on delete restrict;

update public.arus_kas a
set tahun_akademik_id = t.tahun_akademik_id
from public.pembayaran p
join public.tagihan t on t.id = p.tagihan_id
where a.referensi_id = p.id
  and a.tahun_akademik_id is null;

update public.arus_kas a
set tahun_akademik_id = (
  select ta.id
  from public.tahun_akademik ta
  where a.tanggal between ta.tanggal_mulai and ta.tanggal_selesai
  order by ta.tanggal_mulai desc
  limit 1
)
where a.tahun_akademik_id is null;

create index if not exists idx_arus_kas_academic_period_date
  on public.arus_kas(tahun_akademik_id, tanggal desc);

comment on column public.pmb_pendaftaran.tahun_akademik_id is
  'Admission cohort/period used by all PMB dashboard and reporting queries.';
comment on column public.arus_kas.tahun_akademik_id is
  'Academic reporting period for cash-flow display; operational categories remain global master data.';
