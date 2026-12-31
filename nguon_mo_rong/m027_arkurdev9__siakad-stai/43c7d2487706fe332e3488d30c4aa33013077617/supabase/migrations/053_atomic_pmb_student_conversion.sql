create or replace function public.finalize_pmb_student(
  p_pendaftaran_id uuid,
  p_user_id uuid,
  p_angkatan integer
)
returns table (nim text, mahasiswa_id uuid)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_pmb public.pmb_pendaftaran%rowtype;
  v_nim text;
  v_sequence integer;
  v_mahasiswa_id uuid;
begin
  if p_angkatan < 2000 or p_angkatan > 2200 then
    raise exception 'Angkatan tidak valid';
  end if;

  select * into v_pmb
  from public.pmb_pendaftaran
  where id = p_pendaftaran_id
  for update;

  if not found then
    raise exception 'Data pendaftaran tidak ditemukan';
  end if;
  if v_pmb.status_seleksi <> 'LULUS' then
    raise exception 'Pendaftar belum lulus';
  end if;
  if v_pmb.user_id is null or v_pmb.user_id <> p_user_id then
    raise exception 'Akun pendaftar tidak valid';
  end if;
  if v_pmb.prodi_pilihan_id is null then
    raise exception 'Program studi pendaftar belum dipilih';
  end if;

  perform pg_advisory_xact_lock(hashtextextended('siakad:nim:' || p_angkatan::text, 0));

  v_nim := v_pmb.generated_nim;
  if v_nim is null then
    select coalesce(max(right(m.nim, 4)::integer), 0) + 1
      into v_sequence
    from public.mahasiswa m
    where m.angkatan = p_angkatan
      and m.nim ~ ('^' || p_angkatan::text || '[0-9]{4}$');

    v_nim := p_angkatan::text || lpad(v_sequence::text, 4, '0');
  end if;

  insert into public.mahasiswa (
    user_id, nim, angkatan, prodi_id, nama_ibu_kandung,
    tempat_lahir, tanggal_lahir, status_mahasiswa
  ) values (
    p_user_id, v_nim, p_angkatan, v_pmb.prodi_pilihan_id, v_pmb.nama_ibu,
    v_pmb.tempat_lahir, v_pmb.tanggal_lahir, 'AKTIF'
  )
  on conflict (user_id) do update set
    nim = coalesce(mahasiswa.nim, excluded.nim),
    status_mahasiswa = 'AKTIF',
    updated_at = now()
  returning id, mahasiswa.nim into v_mahasiswa_id, v_nim;

  update public.users
  set role = 'Mahasiswa', updated_at = now()
  where id = p_user_id;

  delete from public.user_roles
  where user_id = p_user_id and role = 'Calon Mahasiswa';

  insert into public.user_roles (user_id, role)
  values (p_user_id, 'Mahasiswa')
  on conflict (user_id, role) do nothing;

  update public.pmb_pendaftaran
  set generated_nim = v_nim,
      status_pendaftaran = 'Registered',
      registered_at = coalesce(registered_at, now()),
      user_id = p_user_id,
      updated_at = now()
  where id = p_pendaftaran_id;

  return query select v_nim, v_mahasiswa_id;
end;
$$;

revoke all on function public.finalize_pmb_student(uuid, uuid, integer) from public, anon, authenticated;
grant execute on function public.finalize_pmb_student(uuid, uuid, integer) to service_role;
