-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE api_logs, approval_logs, arus_kas, audit_logs, auth.identities, auth.users, auth_rate_limits, auth_sessions, beasiswa_diskon, campus_bank_accounts, chart_of_accounts, dispensasi, dosen, dosen_wali, edom_questionnaires, edom_questions, edom_response_answers, edom_responses, fakultas, gedung, institutions, jadwal_kuliah, kalender_akademik, kampus, kategori_keuangan, kelas, krs_detail, krs_header, kuesioner, kuesioner_jawaban, kurikulum, lms_forum_komentar, lms_forum_topik, lms_materi, lms_pengumpulan, lms_tugas, mahasiswa, master_biaya, mata_kuliah, mata_kuliah_prasyarat, menus, nilai_akhir, nilai_akhir_revisions, nilai_komponen, notification_queue, notification_templates, notifikasi, payment_bank_integrations, payment_deposit_ledger, payment_methods, payment_va_transactions, payment_virtual_accounts, pembayaran, pengumuman, pmb_biaya, pmb_jadwal_seleksi, pmb_komponen_seleksi, pmb_nilai_seleksi, pmb_passing_grade, pmb_pembayaran, pmb_pendaftaran, presensi_mahasiswa, presensi_pertemuan, program_studi, queue_jobs, realtime.messages, registrasi_semester, riwayat_status_mahasiswa, role_menu_permissions, ruangan, scheduled_jobs, settings, storage.buckets, storage.objects, student_virtual_accounts, surat_pengajuan, tagihan, tahun_akademik, user_menu_permissions, user_roles, users, webhook_events CASCADE;











INSERT INTO public.institutions VALUES
	('00000000-0000-4000-9000-000000000001', 'STAI', 'STAI Al-Ittihad', 'Asia/Jakarta', true, '2026-12-31 11:21:47.156053+07', '2026-12-31 11:21:47.156053+07');















INSERT INTO public.kategori_keuangan VALUES
	('0ae49526-1816-452d-8f5c-fc234c1ec668', 'Gaji Dosen & Staff', 'Pengeluaran', NULL, true, '2026-12-31 11:21:46.844288+07', NULL, '2026-12-31 11:21:47.026337+07', NULL, NULL, NULL),
	('9170e726-f2b3-4d4f-a029-b177daa6bfa2', 'SPP / UKT Mahasiswa', 'Pemasukan', NULL, true, '2026-12-31 11:21:46.844288+07', NULL, '2026-12-31 11:21:47.026337+07', NULL, NULL, NULL),
	('7a7582a5-1e26-43c6-9030-a41b6e4bcebf', 'Biaya Pendaftaran PMB', 'Pemasukan', NULL, true, '2026-12-31 11:21:46.844288+07', NULL, '2026-12-31 11:21:47.026337+07', NULL, NULL, NULL),
	('b0a30f03-439e-44f3-ba72-33e04b3a7582', 'Pemeliharaan Gedung', 'Pengeluaran', NULL, true, '2026-12-31 11:21:46.844288+07', NULL, '2026-12-31 11:21:47.026337+07', NULL, NULL, NULL),
	('8fefa381-e071-4b29-996b-73b50c19c7cf', 'Operasional Kampus', 'Pengeluaran', NULL, true, '2026-12-31 11:21:46.844288+07', NULL, '2026-12-31 11:21:47.026337+07', NULL, NULL, NULL);



INSERT INTO public.tahun_akademik VALUES
	('00000000-0000-0000-0000-000000000201', '2026G', '2026/2027 Ganjil', 'Ganjil', '2026-08-15', '2027-01-15', true, true, '2026-12-31 11:21:47.30799+07', '2026-12-31 11:21:47.30799+07', NULL, NULL, NULL, NULL, '00000000-0000-4000-9000-000000000001');















INSERT INTO public.fakultas VALUES
	('f2c2ae0f-f231-4b59-b655-b32347f1cd4e', 'FAI', 'Fakultas Agama Islam', 'Dr. Ahmad Fauzi', 'Pengelolaan prodi keagamaan dan studi Islam.', true, '2026-12-31 11:21:46.837105+07', '2026-12-31 11:21:47.160917+07', '00000000-0000-4000-9000-000000000001'),
	('cf7884ca-9446-4460-8a60-59602500e939', 'FEB', 'Fakultas Ekonomi dan Bisnis', 'Dr. Siti Khadijah', 'Pembinaan prodi ekonomi, akuntansi, dan bisnis.', true, '2026-12-31 11:21:46.837105+07', '2026-12-31 11:21:47.160917+07', '00000000-0000-4000-9000-000000000001');



INSERT INTO public.program_studi VALUES
	('00000000-0000-0000-0000-000000000101', 'IF', 'Informatika', 'S1', NULL, true, NULL, '2026-12-31 11:21:47.306869+07', '2026-12-31 11:21:47.306869+07', NULL, '00000000-0000-4000-9000-000000000001'),
	('00000000-0000-0000-0000-000000000102', 'SI', 'Sistem Informasi', 'S1', NULL, true, NULL, '2026-12-31 11:21:47.306869+07', '2026-12-31 11:21:47.306869+07', NULL, '00000000-0000-4000-9000-000000000001');












INSERT INTO public.master_biaya VALUES
	('c3b7b33c-4515-45bc-aa63-e33b67e612db', 'UKT Standar', NULL, NULL, 2024, 2500000.00, true, '2026-12-31 11:21:46.847594+07', '2026-12-31 11:21:46.847594+07', NULL, NULL, NULL, 'Semua', NULL, NULL, 'Sekali', false, false, false, NULL, true, NULL, NULL, NULL);














































































INSERT INTO public.menus VALUES
	('7db087c3-3232-4fd3-a579-d3992439e678', 'edom', 'EDOM', '/dashboard/edom', 'Star', NULL, 55, '{Admin,Mahasiswa,Dosen,Prodi}', true, NULL, '2026-12-31 11:21:47.012734+07', '2026-12-31 11:21:47.012734+07'),
	('f2fbc789-10d3-4d46-86af-e3ec460bcfa4', 'keuangan.mahasiswa', 'Mahasiswa & VA', '/dashboard/keuangan/mahasiswa', 'Users', 'keuangan', 145, '{Admin,Keuangan,Bendahara}', true, NULL, '2026-12-31 11:21:47.108238+07', '2026-12-31 11:21:47.108238+07'),
	('e1d6589d-a9c3-4057-be8d-fda8c394b2ca', 'sarana', 'Sarana', '/dashboard/sarana', 'Building2', NULL, 25, '{Admin,Prodi,Staff}', true, NULL, '2026-12-31 11:21:47.123118+07', '2026-12-31 11:21:47.123118+07'),
	('27a919ba-995f-40a9-b56d-1a71a07f9108', 'master-data.semester', 'Semester', '/dashboard/semester', 'Calendar', 'master-data', 25, '{Admin,Prodi,Staff}', true, NULL, '2026-12-31 11:21:47.125429+07', '2026-12-31 11:21:47.125429+07'),
	('9e356499-9ef3-4b23-b3d3-76f697e3849c', 'keuangan.rekonsiliasi', 'Rekonsiliasi & Deposit', '/dashboard/keuangan/rekonsiliasi', 'RefreshCw', 'keuangan', 35, '{Admin,Keuangan,Bendahara,Pimpinan}', true, NULL, '2026-12-31 11:21:47.136046+07', '2026-12-31 11:21:47.136046+07'),
	('62ecb4da-f7c4-4612-9794-6961120b9677', 'presensi', 'Presensi', '/dashboard/presensi', 'HardHat', 'perkuliahan', 50, '{}', true, NULL, '2026-12-31 11:21:47.299187+07', '2026-12-31 11:21:47.299187+07');















INSERT INTO public.notification_templates VALUES
	('039a5734-7b9b-4122-8768-248d9991cd69', 'schedule.changed.push', 'Perubahan Jadwal', 'push', 'schedule.changed', 'Jadwal kuliah berubah', 'Jadwal {{mata_kuliah}} kelas {{kelas}} berubah menjadi {{jadwal_baru}}.', '{mata_kuliah,kelas,jadwal_baru}', false, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:46.859355+07'),
	('69812c30-16e1-477b-a967-664b293de778', 'grade.published.in_app', 'Nilai Dipublish', 'in_app', 'grade.published', 'Nilai {{mata_kuliah}} sudah tersedia', 'Nilai akhir mata kuliah {{mata_kuliah}} telah dipublish dan dapat dilihat di portal mahasiswa.', '{mata_kuliah}', true, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:46.859355+07'),
	('952f4d79-c835-447c-a3b8-540bc8663138', 'krs.approved.in_app', 'KRS Disetujui', 'in_app', 'krs.approved', 'KRS semester {{semester}} disetujui', 'KRS Anda untuk {{tahun_akademik}} telah disetujui oleh dosen wali.', '{semester,tahun_akademik}', true, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:46.859355+07'),
	('5fe2f0d3-1bdb-4eb8-9951-3f9906154b15', 'announcement.broadcast.in_app', 'Pengumuman Broadcast', 'in_app', 'announcement.broadcast', '{{judul}}', '{{isi}}', '{judul,isi}', true, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:46.859355+07'),
	('44777513-a7ce-4f25-8598-3815baa8bc9f', 'billing.created.in_app', 'Tagihan Baru', 'in_app', 'billing.created', 'Tagihan baru tersedia', 'Tagihan {{jenis_tagihan}} sebesar {{nominal}} jatuh tempo {{jatuh_tempo}}.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:47.049479+07'),
	('36a8f357-0841-456c-b6eb-b66913189475', 'billing.bulk_created.in_app', 'Tagihan Massal', 'in_app', 'billing.bulk_created', 'Tagihan baru tersedia', '{{jumlah_tagihan}} tagihan {{jenis_tagihan}} telah dibuat untuk periode {{tahun_akademik}}.', '{jumlah_tagihan,jenis_tagihan,tahun_akademik}', true, '2026-12-31 11:21:47.049479+07', '2026-12-31 11:21:47.049479+07'),
	('0246020a-ef45-45df-b86e-60fe6e5f0a5a', 'billing.manual_reminder.in_app', 'Pengingat Tagihan', 'in_app', 'billing.manual_reminder', 'Pengingat pembayaran tagihan', 'Tagihan {{jenis_tagihan}} sebesar {{nominal}} masih perlu dibayar sebelum {{jatuh_tempo}}.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:47.049479+07', '2026-12-31 11:21:47.049479+07'),
	('8b1673ee-7b34-454a-afac-aad2af72a7d9', 'billing.overdue.in_app', 'Tagihan Lewat Tempo', 'in_app', 'billing.overdue', 'Tagihan sudah lewat tempo', 'Tagihan {{jenis_tagihan}} sebesar {{nominal}} telah melewati jatuh tempo {{jatuh_tempo}}.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:47.049479+07', '2026-12-31 11:21:47.049479+07'),
	('ec9d543f-0a13-49b9-a55e-404ec72c3e47', 'payment.success.in_app', 'Pembayaran Berhasil', 'in_app', 'payment.success', 'Pembayaran diverifikasi', 'Pembayaran {{jenis_tagihan}} sebesar {{nominal}} telah diverifikasi pada {{tanggal_bayar}}.', '{jenis_tagihan,nominal,tanggal_bayar}', true, '2026-12-31 11:21:46.859355+07', '2026-12-31 11:21:47.049479+07'),
	('3b2f3ed7-afc9-4364-b33a-0faa05288f6a', 'payment.rejected.in_app', 'Pembayaran Ditolak', 'in_app', 'payment.rejected', 'Pembayaran ditolak', 'Pembayaran {{jenis_tagihan}} sebesar {{nominal}} ditolak. Silakan cek kembali bukti pembayaran.', '{jenis_tagihan,nominal}', true, '2026-12-31 11:21:47.049479+07', '2026-12-31 11:21:47.049479+07'),
	('c7a3b7c0-cf85-4959-b29f-018b3a3aa617', 'billing.created.whatsapp', 'WhatsApp Tagihan Baru', 'whatsapp', 'billing.created', 'Tagihan baru tersedia', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} telah dibuat. Jatuh tempo: {{jatuh_tempo}}. Silakan bayar melalui VA BSI mahasiswa Anda.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:47.121157+07', '2026-12-31 11:21:47.121157+07'),
	('0e8be57a-9281-4c7d-a66a-5a61e00699a0', 'billing.manual_reminder.whatsapp', 'WhatsApp Pengingat Tagihan', 'whatsapp', 'billing.manual_reminder', 'Pengingat pembayaran tagihan', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} masih perlu dibayar sebelum {{jatuh_tempo}} melalui VA BSI mahasiswa Anda.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:47.121157+07', '2026-12-31 11:21:47.121157+07'),
	('4722dccb-9bcd-4a94-8408-b324c81d8f7a', 'billing.overdue.whatsapp', 'WhatsApp Tagihan Lewat Tempo', 'whatsapp', 'billing.overdue', 'Tagihan sudah lewat tempo', 'Assalamu alaikum, tagihan {{jenis_tagihan}} sebesar {{nominal}} telah melewati jatuh tempo {{jatuh_tempo}}. Mohon segera melakukan pembayaran melalui VA BSI.', '{jenis_tagihan,nominal,jatuh_tempo}', true, '2026-12-31 11:21:47.121157+07', '2026-12-31 11:21:47.121157+07'),
	('be7fde4a-4ae9-452e-a56b-7076482ebccd', 'payment.success.whatsapp', 'WhatsApp Pembayaran Terbayar', 'whatsapp', 'payment.success', 'Pembayaran diterima', 'Assalamu alaikum, pembayaran {{jenis_tagihan}} sebesar {{nominal}} telah diterima pada {{tanggal_bayar}}. Terima kasih.', '{jenis_tagihan,nominal,tanggal_bayar}', true, '2026-12-31 11:21:47.121157+07', '2026-12-31 11:21:47.121157+07'),
	('cf7669ce-06f8-4a44-8533-eab3c7a4a81a', 'payment.rejected.whatsapp', 'WhatsApp Pembayaran Ditolak', 'whatsapp', 'payment.rejected', 'Pembayaran ditolak', 'Assalamu alaikum, pembayaran {{jenis_tagihan}} sebesar {{nominal}} ditolak. Silakan cek kembali bukti pembayaran atau hubungi bagian keuangan.', '{jenis_tagihan,nominal}', true, '2026-12-31 11:21:47.121157+07', '2026-12-31 11:21:47.121157+07');






























INSERT INTO public.pengumuman VALUES
	('00000000-0000-0000-0000-000000000301', 'KRS Dibuka', 'Periode KRS dibuka mulai 20 April 2026.', 'Mahasiswa', true, '2026-12-31 11:21:47.308512+07'),
	('00000000-0000-0000-0000-000000000302', 'Rekonsiliasi UKT', 'Verifikasi pembayaran dilakukan maksimal H+1.', 'Keuangan', true, '2026-12-31 11:21:47.308512+07');






INSERT INTO public.pmb_komponen_seleksi VALUES
	('375a8c8a-763d-4912-a391-cdb7c302ab38', 'Wawancara', 60, 100, true, 1, '2026-12-31 11:21:47.068119+07', '2026-12-31 11:21:47.068119+07'),
	('998e3ac9-9134-4fad-bd2a-48656f320c07', 'SKD / Tes Dasar', 40, 100, true, 2, '2026-12-31 11:21:47.068119+07', '2026-12-31 11:21:47.068119+07');


















INSERT INTO public.queue_jobs VALUES
	('bca6070f-b7cc-4a78-a42c-fcddbf494154', 'notification', 'seed-template-preview', 'waiting', 0, '{"source": "phase1-admin-extension"}', NULL, '2026-12-31 11:21:46.860012+07', NULL, '2026-12-31 11:21:46.860012+07', '2026-12-31 11:21:46.860012+07');









INSERT INTO public.role_menu_permissions VALUES
	('8f8de64c-6950-4535-8b61-75fac81d7352', 'Admin', 'presensi', true, '2026-12-31 11:21:47.29984+07', '2026-12-31 11:21:47.29984+07', '00000000-0000-4000-9000-000000000001'),
	('8f1174f5-0811-49b9-9499-fdbd54bf6011', 'Prodi', 'presensi', true, '2026-12-31 11:21:47.29984+07', '2026-12-31 11:21:47.29984+07', '00000000-0000-4000-9000-000000000001'),
	('c7795a81-a21c-4d27-a075-9cd58399bfff', 'Dosen', 'presensi', true, '2026-12-31 11:21:47.29984+07', '2026-12-31 11:21:47.29984+07', '00000000-0000-4000-9000-000000000001'),
	('54622ac9-41a6-4645-9178-7d996c32e74d', 'Mahasiswa', 'presensi', true, '2026-12-31 11:21:47.29984+07', '2026-12-31 11:21:47.29984+07', '00000000-0000-4000-9000-000000000001');






INSERT INTO public.scheduled_jobs VALUES
	('9f1ab68b-5e63-4e8d-b34f-8f9dac5c7bbe', 'payment-reminder', 'jobs.paymentReminder', '0 8 * * *', false, NULL, NULL, '2026-12-31 11:21:46.859765+07', '2026-12-31 11:21:46.859765+07'),
	('11aadfff-d799-48fb-8bda-3e9ffb2ca6ca', 'krs-window-reminder', 'jobs.krsWindowReminder', '0 7 * * *', false, NULL, NULL, '2026-12-31 11:21:46.859765+07', '2026-12-31 11:21:46.859765+07'),
	('e1adcbc7-df3a-4c5d-86f7-b666c7c616f4', 'audit-retention-check', 'jobs.auditRetentionCheck', '0 2 * * 0', false, NULL, NULL, '2026-12-31 11:21:46.859765+07', '2026-12-31 11:21:46.859765+07');



INSERT INTO public.settings VALUES
	('dddaeb5d-d9a1-4bc3-9233-835eea041b95', 'campus.name', 'Nama Kampus', 'Nama resmi kampus yang ditampilkan di portal.', 'kampus', '{"value": "STAI"}', false, true, '2026-12-31 11:21:46.858931+07', '2026-12-31 11:21:46.858931+07'),
	('0af28fb2-0703-4d4d-b1c5-cbd48b7e77d5', 'campus.pmb_open', 'PMB Dibuka', 'Flag untuk mengaktifkan CTA dan alur pendaftaran PMB.', 'kampus', '{"value": true}', false, true, '2026-12-31 11:21:46.858931+07', '2026-12-31 11:21:46.858931+07'),
	('45b763b4-235b-4813-a43f-1a517bc570a4', 'notification.fcm.enabled', 'Firebase Cloud Messaging', 'Kontrol pengiriman push notification mobile.', 'notification', '{"value": false}', true, false, '2026-12-31 11:21:46.858931+07', '2026-12-31 11:21:46.858931+07'),
	('8e15f06a-2885-40a1-8b2e-6382599a1e44', 'payment.bsi.environment', 'BSI Environment', 'Lingkungan koneksi BSI: sandbox atau production.', 'va-billing-bsi', '{"value": "sandbox"}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('1b2de63d-6eb9-4b77-8eb2-86fe94d37f28', 'payment.bsi.base_url', 'BSI Base URL', 'Endpoint API BSI yang diakses server aplikasi, biasanya lewat VPN site-to-site.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('6972e40b-61d9-4ef5-87ef-ae1161fa906b', 'payment.bsi.client_id', 'BSI Client ID', 'Client ID dari dokumen onboarding/API BSI.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('f7e105d0-bff6-4a8e-832e-4c3ddd3caf94', 'notification.whatsapp.enabled', 'WhatsApp Notifikasi Aktif', 'Aktifkan antrean notifikasi WhatsApp untuk tagihan dan pembayaran.', 'notification.whatsapp', '{"value": false}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('f2437a85-743e-4700-b25c-e9c9207890e6', 'notification.whatsapp.admin_sender_number', 'Nomor Admin Pengirim', 'Nomor WhatsApp admin/gateway yang menjadi identitas pengirim notifikasi otomatis.', 'notification.whatsapp', '{"value": ""}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('a3eb3342-6b36-4882-ad4f-1535e44018fd', 'notification.whatsapp.provider', 'Provider WhatsApp', 'Nama provider/gateway WhatsApp yang akan memproses antrean notifikasi.', 'notification.whatsapp', '{"value": "manual_queue"}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('20c8f954-82c3-47c6-ac22-7e4c139385b1', 'notification.whatsapp.api_url', 'Endpoint API WhatsApp', 'Endpoint provider WhatsApp untuk worker pengirim notifikasi.', 'notification.whatsapp', '{"value": ""}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('f629aea1-02ad-4ff7-9a7b-5c61133c7eae', 'notification.whatsapp.api_token', 'Token API WhatsApp', 'Token rahasia provider WhatsApp. Nilai ini disamarkan pada audit dan tampilan.', 'notification.whatsapp', '{"value": ""}', true, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('9e1a1cf2-018b-4e2a-b2d2-f283ba3f8483', 'notification.whatsapp.send_billing_created', 'Kirim Saat Tagihan Dibuat', 'Kirim notifikasi WhatsApp ketika tagihan mahasiswa dibuat.', 'notification.whatsapp', '{"value": true}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('5bd1520d-6f58-4801-a46e-e892a1255670', 'notification.whatsapp.send_payment_success', 'Kirim Saat Pembayaran Terbayar', 'Kirim notifikasi WhatsApp ketika pembayaran berhasil diverifikasi atau diterima dari callback VA.', 'notification.whatsapp', '{"value": true}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('55e37849-8950-4146-9d3f-456619f937ab', 'notification.whatsapp.send_payment_rejected', 'Kirim Saat Pembayaran Ditolak', 'Kirim notifikasi WhatsApp ketika pembayaran manual ditolak.', 'notification.whatsapp', '{"value": true}', false, true, '2026-12-31 11:21:47.120896+07', '2026-12-31 11:21:47.120896+07'),
	('d579e338-4d3b-4977-8be2-77c8deb4763a', 'payment.va_bsi.billing_channel', 'VA Billing BSI Aktif', 'Kanal pembayaran utama PMB, tagihan SPP, dan tagihan mahasiswa melalui Virtual Account Bank BSI.', 'va-billing-bsi', '{"value": "bsi_va"}', false, true, '2026-12-31 11:21:47.121957+07', '2026-12-31 11:21:47.121957+07'),
	('d70972b9-88df-4f84-88ea-d3484423ab8b', 'payment.bsi.client_secret', 'BSI Client Secret', 'Client secret dari dokumen onboarding/API BSI.', 'va-billing-bsi', '{"value": ""}', true, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('4e93a146-7d7c-4e9b-b9f3-d59bc8cce2f6', 'payment.bsi.partner_id', 'BSI Partner ID', 'Partner ID atau kode institusi dari BSI.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('6636ea88-758d-41e4-8231-14a15de1d47a', 'payment.bsi.channel_id', 'BSI Channel ID', 'Channel ID yang disepakati dengan BSI.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('7ac2723f-daa2-46c2-9d77-90ce823917d9', 'payment.bsi.public_key', 'BSI Public Key', 'Public key BSI atau public key institusi sesuai skema signature.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('4e3ede01-1df5-4342-8746-e6a0820da9dd', 'payment.bsi.private_key', 'BSI Private Key', 'Private key institusi untuk signature request ke BSI.', 'va-billing-bsi', '{"value": ""}', true, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('5151a363-f268-43cd-9788-7c7043790075', 'payment.bsi.webhook_secret', 'BSI Webhook Secret', 'Secret untuk validasi callback/webhook dari BSI.', 'va-billing-bsi', '{"value": ""}', true, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('b98bb276-4565-42c3-9db0-52adaefb19dd', 'payment.bsi.vpn_local_subnet', 'VPN Local Subnet', 'Subnet private sisi aplikasi/institusi untuk kebutuhan VPN site-to-site.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('595469b3-6905-44d6-a0af-64675fd459f4', 'payment.bsi.vpn_remote_subnet', 'VPN Remote Subnet', 'Subnet private/API sisi BSI untuk kebutuhan routing VPN.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('16828659-95e2-4fd5-8d97-55fe8e57d0bf', 'payment.bsi.vpn_gateway_ip', 'VPN Gateway BSI', 'IP gateway/public peer VPN dari sisi BSI.', 'va-billing-bsi', '{"value": ""}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122131+07'),
	('97a0a849-46ce-429d-8fba-cbcf9097846b', 'payment.bsi.enabled', 'VA Billing BSI Aktif', 'Mengaktifkan VA Billing Bank BSI untuk PMB dan tagihan mahasiswa.', 'va-billing-bsi', '{"value": false}', false, true, '2026-12-31 11:21:47.10453+07', '2026-12-31 11:21:47.122446+07');




























