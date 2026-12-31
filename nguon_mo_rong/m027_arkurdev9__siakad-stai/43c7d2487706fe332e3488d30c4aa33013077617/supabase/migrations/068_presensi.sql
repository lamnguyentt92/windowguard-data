-- 068_presensi.sql
-- Module: Presensi Mahasiswa dan Dosen

create table if not exists public.presensi_pertemuan (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete restrict,
  jadwal_id uuid not null references public.jadwal_kuliah(id) on delete cascade,
  pertemuan_ke smallint not null,
  tanggal date not null,
  jam_mulai time not null,
  jam_selesai time not null,
  materi text,
  status varchar(20) not null default 'SCHEDULED' check (status in ('SCHEDULED', 'DONE', 'CANCELLED')),
  dosen_pengganti_id uuid references public.dosen(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(jadwal_id, pertemuan_ke)
);

create trigger trg_presensi_pertemuan_updated
before update on public.presensi_pertemuan
for each row execute function public.set_updated_at();

alter table public.presensi_pertemuan enable row level security;

create policy "Service role manage presensi_pertemuan"
on public.presensi_pertemuan for all to service_role
using (true) with check (true);

create policy "Authenticated read presensi_pertemuan"
on public.presensi_pertemuan for select to authenticated
using (institution_id = coalesce((select institution_id from public.users where id = auth.uid()), institution_id));

create trigger trg_audit_presensi_pertemuan
after insert or update or delete on public.presensi_pertemuan
for each row execute function public.handle_user_audit();

create table if not exists public.presensi_mahasiswa (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete restrict,
  pertemuan_id uuid not null references public.presensi_pertemuan(id) on delete cascade,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  status varchar(20) not null default 'ALPA' check (status in ('HADIR', 'IZIN', 'SAKIT', 'ALPA', 'TERLAMBAT')),
  catatan text,
  recorded_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(pertemuan_id, mahasiswa_id)
);

create trigger trg_presensi_mahasiswa_updated
before update on public.presensi_mahasiswa
for each row execute function public.set_updated_at();

alter table public.presensi_mahasiswa enable row level security;

create policy "Service role manage presensi_mahasiswa"
on public.presensi_mahasiswa for all to service_role
using (true) with check (true);

create policy "Authenticated read presensi_mahasiswa"
on public.presensi_mahasiswa for select to authenticated
using (institution_id = coalesce((select institution_id from public.users where id = auth.uid()), institution_id));

create trigger trg_audit_presensi_mahasiswa
after insert or update or delete on public.presensi_mahasiswa
for each row execute function public.handle_user_audit();



-- Setup Menu Presensi
insert into public.menus (key, label, href, icon, parent_key, sort_order) 
values ('presensi', 'Presensi', '/dashboard/presensi', 'HardHat', 'perkuliahan', 50) 
on conflict (key) do nothing;

insert into public.role_menu_permissions (role, menu_key, is_allowed) 
values 
  ('Admin', 'presensi', true),
  ('Prodi', 'presensi', true),
  ('Dosen', 'presensi', true),
  ('Mahasiswa', 'presensi', true)
on conflict do nothing;
