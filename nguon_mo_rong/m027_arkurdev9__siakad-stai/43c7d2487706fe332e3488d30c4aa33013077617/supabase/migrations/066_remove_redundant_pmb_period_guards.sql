-- Migration 065 validates both the academic period and institution against the
-- PMB registration. Remove the older period-only triggers so every rejected
-- cross-scope mutation uses the same authorization SQLSTATE (42501).

drop trigger if exists trg_pmb_jadwal_seleksi_period_guard on public.pmb_jadwal_seleksi;
drop trigger if exists trg_pmb_nilai_seleksi_period_guard on public.pmb_nilai_seleksi;
drop function if exists public.enforce_pmb_academic_period();
