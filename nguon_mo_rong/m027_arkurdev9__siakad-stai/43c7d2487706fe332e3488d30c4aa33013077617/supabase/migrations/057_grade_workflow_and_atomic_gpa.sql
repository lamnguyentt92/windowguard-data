alter table public.nilai_akhir
  add column if not exists workflow_status text not null default 'Draft',
  add column if not exists submitted_at timestamptz,
  add column if not exists approved_by uuid references public.users(id) on delete set null,
  add column if not exists revision_number integer not null default 1;

alter table public.nilai_akhir
  drop constraint if exists nilai_akhir_workflow_status_check;
alter table public.nilai_akhir
  add constraint nilai_akhir_workflow_status_check
  check (workflow_status in ('Draft', 'Submitted', 'Published', 'Locked'));

create table if not exists public.nilai_akhir_revisions (
  id uuid primary key default gen_random_uuid(),
  nilai_akhir_id uuid not null references public.nilai_akhir(id) on delete restrict,
  revision_number integer not null,
  actor_id uuid references public.users(id) on delete set null,
  reason text,
  old_data jsonb,
  new_data jsonb not null,
  created_at timestamptz not null default now(),
  unique (nilai_akhir_id, revision_number)
);

alter table public.nilai_akhir_revisions enable row level security;
revoke all on table public.nilai_akhir_revisions from anon, authenticated;
grant all on table public.nilai_akhir_revisions to service_role;

create or replace function public.upsert_student_grade_atomic(
  p_mahasiswa_id uuid,
  p_jadwal_id uuid,
  p_score numeric,
  p_publish boolean,
  p_actor_id uuid,
  p_reason text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_existing public.nilai_akhir%rowtype;
  v_saved public.nilai_akhir%rowtype;
  v_letter text;
  v_revision integer;
  v_ipk numeric(4,2);
  v_ips numeric(4,2);
  v_period_id uuid;
begin
  if p_score < 0 or p_score > 100 then raise exception 'Nilai harus 0 sampai 100'; end if;

  if p_publish then
    if not exists (
      select 1 from public.users u
      where u.id = p_actor_id
        and (
          u.role = 'Admin'
          or exists (select 1 from public.user_roles ur where ur.user_id = u.id and ur.role = 'Admin')
          or exists (
            select 1
            from public.program_studi ps
            join public.mata_kuliah mk on mk.prodi_id = ps.id
            join public.jadwal_kuliah j on j.mata_kuliah_id = mk.id
            where ps.kaprodi_id = u.id and j.id = p_jadwal_id
          )
        )
    ) then
      raise exception 'Aktor tidak berwenang mempublikasikan nilai';
    end if;
  elsif not exists (
    select 1 from public.users u
    where u.id = p_actor_id
      and (
        u.role = 'Admin'
        or exists (select 1 from public.user_roles ur where ur.user_id = u.id and ur.role = 'Admin')
        or exists (
          select 1 from public.dosen d
          join public.jadwal_kuliah j on j.dosen_id = d.id
          where d.user_id = u.id and j.id = p_jadwal_id and d.deleted_at is null
        )
        or exists (
          select 1
          from public.program_studi ps
          join public.mata_kuliah mk on mk.prodi_id = ps.id
          join public.jadwal_kuliah j on j.mata_kuliah_id = mk.id
          where ps.kaprodi_id = u.id and j.id = p_jadwal_id
        )
      )
  ) then
    raise exception 'Aktor tidak berwenang mengubah nilai';
  end if;

  if not exists (
    select 1
    from public.krs_detail kd
    join public.krs_header kh on kh.id = kd.id_krs_header
    where kd.id_jadwal = p_jadwal_id
      and kh.id_mahasiswa = p_mahasiswa_id
      and kh.status = 'Disetujui'
  ) then
    raise exception 'Mahasiswa tidak terdaftar pada kelas yang disetujui';
  end if;

  select tahun_akademik_id into v_period_id
  from public.jadwal_kuliah
  where id = p_jadwal_id
  for update;
  if v_period_id is null then raise exception 'Jadwal kuliah tidak ditemukan'; end if;

  select * into v_existing
  from public.nilai_akhir
  where mahasiswa_id = p_mahasiswa_id and jadwal_id = p_jadwal_id
  for update;

  if found and (v_existing.finalized_at is not null or v_existing.workflow_status = 'Locked') then
    raise exception 'Nilai sudah dikunci dan tidak dapat diubah';
  end if;
  if found and v_existing.workflow_status = 'Published' and not p_publish then
    raise exception 'Nilai yang sudah dipublikasikan harus direvisi oleh pejabat berwenang';
  end if;

  v_letter := case
    when p_score >= 80 then 'A'
    when p_score >= 70 then 'B'
    when p_score >= 60 then 'C'
    when p_score >= 50 then 'D'
    else 'E'
  end;
  v_revision := case when found then v_existing.revision_number + 1 else 1 end;

  insert into public.nilai_akhir (
    mahasiswa_id, jadwal_id, nilai_angka, nilai_huruf, published_at,
    workflow_status, approved_by, revision_number, updated_at
  ) values (
    p_mahasiswa_id, p_jadwal_id, p_score, v_letter,
    case when p_publish then now() else null end,
    case when p_publish then 'Published' else 'Draft' end,
    case when p_publish then p_actor_id else null end,
    v_revision, now()
  )
  on conflict (mahasiswa_id, jadwal_id) do update set
    nilai_angka = excluded.nilai_angka,
    nilai_huruf = excluded.nilai_huruf,
    published_at = case when p_publish then coalesce(nilai_akhir.published_at, now()) else null end,
    workflow_status = excluded.workflow_status,
    approved_by = excluded.approved_by,
    revision_number = excluded.revision_number,
    updated_at = now()
  returning * into v_saved;

  insert into public.nilai_akhir_revisions (
    nilai_akhir_id, revision_number, actor_id, reason, old_data, new_data
  ) values (
    v_saved.id, v_saved.revision_number, p_actor_id, nullif(btrim(p_reason), ''),
    case when v_existing.id is null then null else to_jsonb(v_existing) end,
    to_jsonb(v_saved)
  );

  with published as (
    select na.nilai_angka, na.nilai_huruf, j.tahun_akademik_id, mk.id as mk_id, mk.sks
    from public.nilai_akhir na
    join public.jadwal_kuliah j on j.id = na.jadwal_id
    join public.mata_kuliah mk on mk.id = j.mata_kuliah_id
    where na.mahasiswa_id = p_mahasiswa_id and na.published_at is not null
  ), best as (
    select distinct on (mk_id) * from published order by mk_id, nilai_angka desc nulls last
  )
  select coalesce(round(sum(
    (case nilai_huruf when 'A' then 4 when 'B' then 3 when 'C' then 2 when 'D' then 1 else 0 end) * sks
  ) / nullif(sum(sks), 0), 2), 0)
  into v_ipk from best;

  select coalesce(round(sum(
    (case na.nilai_huruf when 'A' then 4 when 'B' then 3 when 'C' then 2 when 'D' then 1 else 0 end) * mk.sks
  ) / nullif(sum(mk.sks), 0), 2), 0)
  into v_ips
  from public.nilai_akhir na
  join public.jadwal_kuliah j on j.id = na.jadwal_id
  join public.mata_kuliah mk on mk.id = j.mata_kuliah_id
  where na.mahasiswa_id = p_mahasiswa_id
    and na.published_at is not null
    and j.tahun_akademik_id = v_period_id;

  update public.mahasiswa set ipk = v_ipk, ips = v_ips, updated_at = now()
  where id = p_mahasiswa_id;

  return v_saved.id;
end;
$$;

revoke all on function public.upsert_student_grade_atomic(uuid, uuid, numeric, boolean, uuid, text)
  from public, anon, authenticated;
grant execute on function public.upsert_student_grade_atomic(uuid, uuid, numeric, boolean, uuid, text)
  to service_role;
