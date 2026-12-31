create or replace function public.submit_krs_atomic(
  p_mahasiswa_id uuid,
  p_tahun_akademik_id uuid,
  p_jadwal_ids uuid[],
  p_max_sks integer default 24
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_mahasiswa public.mahasiswa%rowtype;
  v_tahun public.tahun_akademik%rowtype;
  v_krs_id uuid;
  v_krs_status text;
  v_total_sks integer;
begin
  if coalesce(array_length(p_jadwal_ids, 1), 0) = 0 then
    raise exception 'Pilih minimal satu mata kuliah';
  end if;
  if p_max_sks < 1 or p_max_sks > 40 then
    raise exception 'Batas SKS tidak valid';
  end if;
  if (select count(*) from unnest(p_jadwal_ids)) <>
     (select count(distinct id) from unnest(p_jadwal_ids) as selected(id)) then
    raise exception 'Jadwal duplikat tidak diizinkan';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    'siakad:krs:' || p_mahasiswa_id::text || ':' || p_tahun_akademik_id::text,
    0
  ));

  select * into v_mahasiswa
  from public.mahasiswa
  where id = p_mahasiswa_id and deleted_at is null
  for update;
  if not found or v_mahasiswa.status_mahasiswa <> 'AKTIF' then
    raise exception 'Mahasiswa tidak aktif atau tidak ditemukan';
  end if;

  select * into v_tahun
  from public.tahun_akademik
  where id = p_tahun_akademik_id
  for update;
  if not found or not v_tahun.is_aktif or not v_tahun.is_krs_open then
    raise exception 'Periode KRS tidak aktif atau sudah ditutup';
  end if;

  if not exists (
    select 1 from public.registrasi_semester r
    where r.mahasiswa_id = p_mahasiswa_id
      and r.tahun_akademik_id = p_tahun_akademik_id
      and r.status in ('LUNAS', 'DISPENSASI')
  ) then
    raise exception 'Registrasi semester belum lunas atau belum mendapat dispensasi';
  end if;

  perform 1
  from public.jadwal_kuliah j
  where j.id = any(p_jadwal_ids)
  order by j.id
  for update;

  if (select count(*) from public.jadwal_kuliah j where j.id = any(p_jadwal_ids)) <>
     array_length(p_jadwal_ids, 1) then
    raise exception 'Pilihan jadwal tidak lengkap atau tidak ditemukan';
  end if;

  if exists (
    select 1
    from public.jadwal_kuliah j
    join public.mata_kuliah mk on mk.id = j.mata_kuliah_id
    where j.id = any(p_jadwal_ids)
      and (
        j.tahun_akademik_id <> p_tahun_akademik_id
        or mk.prodi_id <> v_mahasiswa.prodi_id
        or not mk.is_active
      )
  ) then
    raise exception 'Jadwal tidak sesuai periode, program studi, atau status mata kuliah';
  end if;

  if exists (
    select j.mata_kuliah_id
    from public.jadwal_kuliah j
    where j.id = any(p_jadwal_ids)
    group by j.mata_kuliah_id
    having count(*) > 1
  ) then
    raise exception 'Satu mata kuliah hanya boleh dipilih satu kelas';
  end if;

  if exists (
    select 1
    from public.jadwal_kuliah left_j
    join public.jadwal_kuliah right_j
      on left_j.id < right_j.id
     and left_j.hari = right_j.hari
     and left_j.jam_mulai < right_j.jam_selesai
     and left_j.jam_selesai > right_j.jam_mulai
    where left_j.id = any(p_jadwal_ids)
      and right_j.id = any(p_jadwal_ids)
  ) then
    raise exception 'Ada jadwal kuliah yang bentrok';
  end if;

  if exists (
    select 1
    from public.jadwal_kuliah j
    join public.mata_kuliah mk on mk.id = j.mata_kuliah_id
    where j.id = any(p_jadwal_ids)
      and (
        (lower(v_tahun.semester) like '%ganjil%' and mod(mk.semester, 2) = 0)
        or (lower(v_tahun.semester) like '%genap%' and mod(mk.semester, 2) = 1)
      )
  ) then
    raise exception 'Mata kuliah tidak sesuai semester akademik';
  end if;

  select coalesce(sum(mk.sks), 0)::integer into v_total_sks
  from public.jadwal_kuliah j
  join public.mata_kuliah mk on mk.id = j.mata_kuliah_id
  where j.id = any(p_jadwal_ids);
  if v_total_sks > p_max_sks then
    raise exception 'Total SKS melebihi batas maksimal';
  end if;

  if exists (
    select 1
    from public.jadwal_kuliah j
    where j.id = any(p_jadwal_ids)
      and (
        select count(*)
        from public.krs_detail kd
        join public.krs_header kh on kh.id = kd.id_krs_header
        where kd.id_jadwal = j.id
          and kh.status in ('Diajukan', 'Disetujui')
          and kh.id_mahasiswa <> p_mahasiswa_id
      ) >= j.kapasitas
  ) then
    raise exception 'Terdapat kelas yang sudah penuh';
  end if;

  if exists (
    select 1
    from public.jadwal_kuliah selected_jadwal
    join public.mata_kuliah_prasyarat prerequisite
      on prerequisite.id_mk = selected_jadwal.mata_kuliah_id
    where selected_jadwal.id = any(p_jadwal_ids)
      and not exists (
        select 1
        from public.nilai_akhir grade
        join public.jadwal_kuliah previous_jadwal on previous_jadwal.id = grade.jadwal_id
        where grade.mahasiswa_id = p_mahasiswa_id
          and previous_jadwal.mata_kuliah_id = prerequisite.id_mk_prasyarat
          and grade.published_at is not null
          and coalesce(grade.nilai_huruf, 'E') not in ('D', 'E')
      )
  ) then
    raise exception 'Mata kuliah prasyarat belum lulus';
  end if;

  select id, status into v_krs_id, v_krs_status
  from public.krs_header
  where id_mahasiswa = p_mahasiswa_id
    and id_tahun_akademik = p_tahun_akademik_id
  for update;

  if v_krs_status = 'Disetujui' then
    raise exception 'KRS yang sudah disetujui tidak dapat diubah';
  end if;

  if v_krs_id is null then
    insert into public.krs_header (
      id_mahasiswa, id_tahun_akademik, status, total_sks
    ) values (
      p_mahasiswa_id, p_tahun_akademik_id, 'Diajukan', v_total_sks
    ) returning id into v_krs_id;
  else
    update public.krs_header
    set status = 'Diajukan', total_sks = v_total_sks,
        approved_by = null, approved_at = null, catatan_dosen = null,
        updated_at = now()
    where id = v_krs_id;

    delete from public.krs_detail where id_krs_header = v_krs_id;
  end if;

  insert into public.krs_detail (id_krs_header, id_jadwal)
  select v_krs_id, selected.id
  from unnest(p_jadwal_ids) as selected(id);

  return v_krs_id;
end;
$$;

revoke all on function public.submit_krs_atomic(uuid, uuid, uuid[], integer) from public, anon, authenticated;
grant execute on function public.submit_krs_atomic(uuid, uuid, uuid[], integer) to service_role;

