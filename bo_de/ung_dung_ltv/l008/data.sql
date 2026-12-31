-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE accounts, auth.identities, auth.users, auth_failed_attempts, canh_bao, cau_hinh_ai, chi_dao, chi_dao_da_doc, chi_tieu_ket_qua, de_nghi_sua, dinh_chinh, direct_messages, dm_cap, dm_don_vi, dm_khoi_linh_vuc, dm_lich_su, dm_linh_vuc, dm_loai_thoi_han, dm_muc_tieu, dm_nganh, dm_ngay_nghi, dm_nguon_nhiem_vu, dm_nhom_muc_tieu, dm_san_pham, dm_tien_do, dong_nhap, gn_ky, gn_ky_dong, gn_nhiem_vu, ho_so_nhap, kl_cau_hinh, kl_chup_viec, lich_su, lo_nhap, minh_chung, minh_chung_lich_su, nhat_ky_ai, nhat_ky_dang_nhap, nhat_ky_he_thong, nhiem_vu, nhiem_vu_muc_tieu, nvq_cap_nhat, nvq_don_vi, nvq_ky, nvq_lanh_dao, nvq_lich_su, nvq_lo_nhap, nvq_nhac, nvq_nhiem_vu, nvq_phan_quyen, nvq_san_pham, nvq_so_lieu, nvq_tep, nvq_truc, nvq_tuan, nvq_tuan_anh, nvq_van_ban, nvq_y_kien, phan_hoi_goi_y, phu_trach_phong, quy_tac_muc_tieu, quyen_lich_su, realtime.messages, storage.buckets, storage.objects, tu_choi, tu_dien_nhap, van_ban_giao_viec, van_ban_muc_tieu CASCADE;





INSERT INTO auth.identities VALUES
	('dc2aa22c-bed5-4351-a4c1-d12503fbc51e', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', '{"sub": "00000000-0000-4000-8000-000000000001", "email": "demo_cvp@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('7cbaa8b9-511a-4454-a76f-ac7b62f0b83b', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000002', '{"sub": "00000000-0000-4000-8000-000000000002", "email": "demo_pcvp@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('54f6d76a-daa3-404b-af53-670ba785cbcf', '00000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000006', '{"sub": "00000000-0000-4000-8000-000000000006", "email": "demo_pcvp2@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('9e356f7d-3e5b-430d-8680-918dc918f9c6', '00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000003', '{"sub": "00000000-0000-4000-8000-000000000003", "email": "demo_truongphong@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('dec1960c-5dff-484a-ab2d-957eaae333f2', '00000000-0000-4000-8000-000000000004', '00000000-0000-4000-8000-000000000004', '{"sub": "00000000-0000-4000-8000-000000000004", "email": "demo_cv1@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('f1a01385-f956-495b-934a-298c871ad26e', '00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000005', '{"sub": "00000000-0000-4000-8000-000000000005", "email": "demo_cv2@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('a2f6971e-38f6-40fd-87fa-cbec253eaa7b', '00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000007', '{"sub": "00000000-0000-4000-8000-000000000007", "email": "smoke_test@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('dfc57539-e5b4-4ad0-aee3-136b573e7739', '00000000-0000-4000-8000-000000000008', '00000000-0000-4000-8000-000000000008', '{"sub": "00000000-0000-4000-8000-000000000008", "email": "demo_qtht@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('fd3762fa-c193-498d-a6ea-430754d6e270', '00000000-0000-4000-8000-000000000009', '00000000-0000-4000-8000-000000000009', '{"sub": "00000000-0000-4000-8000-000000000009", "email": "demo_a0@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('e101d4fe-038f-498c-9005-06eea27a258c', '00000000-0000-4000-8000-000000000010', '00000000-0000-4000-8000-000000000010', '{"sub": "00000000-0000-4000-8000-000000000010", "email": "demo_e2e_kl@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('8cc41481-5762-4e96-962f-17d3f296f22a', '00000000-0000-4000-8000-000000000011', '00000000-0000-4000-8000-000000000011', '{"sub": "00000000-0000-4000-8000-000000000011", "email": "demo_e2e_mc@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('f94af5fd-67b6-4aa5-a9b2-68b23e7b1062', '00000000-0000-4000-8000-000000000012', '00000000-0000-4000-8000-000000000012', '{"sub": "00000000-0000-4000-8000-000000000012", "email": "demo_e2e_nv@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('587fff92-7d4c-4b9b-a021-41ca69dda5a7', '00000000-0000-4000-8000-000000000013', '00000000-0000-4000-8000-000000000013', '{"sub": "00000000-0000-4000-8000-000000000013", "email": "demo_e2e_dh@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('67eb0a34-0cba-40fb-a923-b429ff1aada9', '00000000-0000-4000-8000-000000000014', '00000000-0000-4000-8000-000000000014', '{"sub": "00000000-0000-4000-8000-000000000014", "email": "demo_e2e_owner@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('f7923247-4696-48b1-8318-fc6219353c96', '00000000-0000-4000-8000-000000000015', '00000000-0000-4000-8000-000000000015', '{"sub": "00000000-0000-4000-8000-000000000015", "email": "demo_e2e_tp@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('57a576bf-3be4-4683-a818-ef957e1fcce8', '00000000-0000-4000-8000-000000000016', '00000000-0000-4000-8000-000000000016', '{"sub": "00000000-0000-4000-8000-000000000016", "email": "demo_e2e_cv@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('d5bd759d-6059-4b0e-b260-22f5f2496754', '00000000-0000-4000-8000-000000000017', '00000000-0000-4000-8000-000000000017', '{"sub": "00000000-0000-4000-8000-000000000017", "email": "demo_e2e_cv2@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('3f7c727c-2ed3-416b-b497-e3840401227f', '00000000-0000-4000-8000-000000000018', '00000000-0000-4000-8000-000000000018', '{"sub": "00000000-0000-4000-8000-000000000018", "email": "demo_e2e_tk@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('9b3412ca-eb11-42b8-a9e1-f1a00f648af2', '00000000-0000-4000-8000-000000000019', '00000000-0000-4000-8000-000000000019', '{"sub": "00000000-0000-4000-8000-000000000019", "email": "demo_e2e_anh@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL),
	('8ce882f9-e2e3-4066-a0de-48b4d43e5c9d', '00000000-0000-4000-8000-000000000020', '00000000-0000-4000-8000-000000000020', '{"sub": "00000000-0000-4000-8000-000000000020", "email": "demo_e2e_tq@vptu.caobang.local", "email_verified": true}', 'email', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', '2026-12-31 11:22:41.61374+07', NULL);



INSERT INTO auth.users VALUES
	('00000000-0000-4000-8000-000000000001', 'demo_cvp@vptu.caobang.local', '{"username": "demo_cvp"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$lPQQ/SvIHnD8pCt9Jf6fAOP3U.dK.MGuUw7oJQJT36pfNdGc5OqJy', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000002', 'demo_pcvp@vptu.caobang.local', '{"username": "demo_pcvp"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$Q7kbebqxsaD1DNBCzjo7a./sF6lyuTcAVUlo5RsP4mekKuSLKkB3S', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000006', 'demo_pcvp2@vptu.caobang.local', '{"username": "demo_pcvp2"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$zv6S1XKT3sjgb7AZlpXdROKUUGce5qreZgmNiVlGqo1fCy/h/wOR6', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000003', 'demo_truongphong@vptu.caobang.local', '{"username": "demo_truongphong"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$qgLNOkJlr/IyaciLejuqUOKJ3j2atovGq3/Ti1kUrx0uYpmLQLZQW', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000004', 'demo_cv1@vptu.caobang.local', '{"username": "demo_cv1"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$SOoQIkYKXLIQ4soyKzslR.Bzuhi49WOFp0xze.NUZHM03nV6CIfEO', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000005', 'demo_cv2@vptu.caobang.local', '{"username": "demo_cv2"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$BFT8eMgeiJwPvo6nhn4ZD.tVITY0a8FC/2tF0b4IQknmBaUP9mLJy', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000007', 'smoke_test@vptu.caobang.local', '{"username": "smoke_test"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$eATNnV.Snzmk.0DEsy/bge8k15VuObepTLfkXFUGm.fU4VRH4dt1i', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000008', 'demo_qtht@vptu.caobang.local', '{"username": "demo_qtht"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$t8T3oO6qoMNwdMygvVcwLOUw4XofHpRPixF85RmUKdwdRas.dQv0u', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000009', 'demo_a0@vptu.caobang.local', '{"username": "demo_a0"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$nZsOAyXq2BBa3sFkZvHkLuGhr/poIHfWwF6OrOVeFxU7yan1XPGIS', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000010', 'demo_e2e_kl@vptu.caobang.local', '{"username": "demo_e2e_kl"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$7pcl4wp8r4ufUrlD5DMQauDmdirpAO3j3niLt6dByWGVn.XDz5NsC', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000011', 'demo_e2e_mc@vptu.caobang.local', '{"username": "demo_e2e_mc"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$hg6jp/HXKb4ky7NLNXPvCuD0j3m28/zJz8mAFGSiJyDzCRFd97rLy', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000012', 'demo_e2e_nv@vptu.caobang.local', '{"username": "demo_e2e_nv"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$0zcxkhTuUxHfNtUw4paiyONQbU4Xpa6WAf2PSKCAG6Uhlo6Tr2LYy', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000013', 'demo_e2e_dh@vptu.caobang.local', '{"username": "demo_e2e_dh"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$mnUwQrd3FhZ1ws1jjdnoY.uVGvC0.UdIbCe5fn1ZZuaqLnhQx1clq', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000014', 'demo_e2e_owner@vptu.caobang.local', '{"username": "demo_e2e_owner"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$NkW1KOG5ZX/5hNnxmrfZIuZcE4hLqrOcH3e3o94hM93HC75nTh96m', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000015', 'demo_e2e_tp@vptu.caobang.local', '{"username": "demo_e2e_tp"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$gG/Zo/WS8OSjQzGODC2gsOXtWRiplM3vIM/e0NGANUBgcpOaWGp.W', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000016', 'demo_e2e_cv@vptu.caobang.local', '{"username": "demo_e2e_cv"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$drpbBCFCjULUqIAZCYzOiebaOt.LAtbqeVinfG8M2DwW.m/NyF5py', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000017', 'demo_e2e_cv2@vptu.caobang.local', '{"username": "demo_e2e_cv2"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$BEGtzkmDqfMXJNoHCjZIseSMrDanfAgXp/3i.u7osjQ35jtWI7Gaa', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000018', 'demo_e2e_tk@vptu.caobang.local', '{"username": "demo_e2e_tk"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$.pe/Ln08WjneCgafeB8aWeGh987s.Sk8o4MPA6PBjcnl12ngfNF3K', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000019', 'demo_e2e_anh@vptu.caobang.local', '{"username": "demo_e2e_anh"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$Z8a9cByImnRSF7QQZBFfBe0IDawiArCTHwmZ7qahKAtycL9KzdaaG', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL),
	('00000000-0000-4000-8000-000000000020', 'demo_e2e_tq@vptu.caobang.local', '{"username": "demo_e2e_tq"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:40.424962+07', '2026-12-31 11:22:40.424962+07', NULL, '2026-12-31 11:22:40.424962+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$PfE5dJPeM2C2kXNO3ZsIg.cjr79tzVmZiF.70PvaNzqrfktAZMT3K', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, '', '', NULL, NULL, '', NULL, NULL, '', NULL, false, NULL);



INSERT INTO public.accounts VALUES
	('00000000-0000-4000-8000-000000000001', 'demo_cvp', 'Demo Chánh Văn phòng', 'A1', 'Chánh Văn phòng', '2026-12-31 11:22:41.614938+07', NULL, 'LANH_DAO_VAN_PHONG', false, true, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000002', 'demo_pcvp', 'Demo Phó Chánh Văn phòng', 'A1', 'Phó Chánh Văn phòng (Phụ trách Tổng hợp)', '2026-12-31 11:22:41.614938+07', NULL, 'LANH_DAO_VAN_PHONG', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000006', 'demo_pcvp2', 'Demo Phó Chánh Văn phòng Hai', 'A1', 'Phó Chánh Văn phòng (Phụ trách Quản trị)', '2026-12-31 11:22:41.614938+07', NULL, 'LANH_DAO_VAN_PHONG', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000003', 'demo_truongphong', 'Demo Trưởng phòng', 'A2', 'Trưởng phòng', '2026-12-31 11:22:41.614938+07', '00000000-0000-4000-8000-000000000002', 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000004', 'demo_cv1', 'Demo Chuyên viên Một', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', '00000000-0000-4000-8000-000000000002', 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000005', 'demo_cv2', 'Demo Chuyên viên Hai', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', '00000000-0000-4000-8000-000000000006', 'QUAN_TRI', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000007', 'smoke_test', 'Tài khoản kiểm thử hệ thống', 'A3', 'Kiểm thử hệ thống', '2026-12-31 11:22:41.614938+07', NULL, 'CDS_CY', false, false, true, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000008', 'demo_qtht', 'Demo Quản trị hệ thống', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'CDS_CY', false, false, false, false, true, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000009', 'demo_a0', 'Demo Thường trực Tỉnh ủy', 'A0', 'Thường trực Tỉnh ủy', '2026-12-31 11:22:41.614938+07', NULL, NULL, false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000010', 'demo_e2e_kl', 'Demo E2E Chuyên viên KL', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000011', 'demo_e2e_mc', 'Demo E2E Chuyên viên MC', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000012', 'demo_e2e_nv', 'Demo E2E Chuyên viên NV', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000013', 'demo_e2e_dh', 'Demo E2E Chuyên viên DH', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000014', 'demo_e2e_owner', 'Demo E2E Chuyên viên Owner', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000015', 'demo_e2e_tp', 'Demo E2E Trưởng phòng RT', 'A2', 'Trưởng phòng', '2026-12-31 11:22:41.614938+07', NULL, 'E2E_RT', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000016', 'demo_e2e_cv', 'Demo E2E Chuyên viên RT', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'E2E_RT', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000017', 'demo_e2e_cv2', 'Demo E2E Chuyên viên GL', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'E2E_RT', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000018', 'demo_e2e_tk', 'Demo E2E Thư ký TT', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000019', 'demo_e2e_anh', 'Demo E2E Chuyên viên Ảnh', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'TONG_HOP', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false),
	('00000000-0000-4000-8000-000000000020', 'demo_e2e_tq', 'Demo E2E Toàn quyền', 'A3', 'Chuyên viên', '2026-12-31 11:22:41.614938+07', NULL, 'CDS_CY', false, false, false, false, false, NULL, NULL, '{}', NULL, false, false, false);






INSERT INTO public.dm_cap VALUES
	('THUONG_TRUC', 'Thường trực Tỉnh ủy', 1),
	('BAN_THUONG_VU', 'Ban Thường vụ Tỉnh ủy', 2),
	('CHANH_VAN_PHONG', 'Chánh Văn phòng', 3),
	('PHO_CHANH_VAN_PHONG', 'Phó Chánh Văn phòng', 4),
	('TRUONG_PHONG', 'Trưởng phòng', 5),
	('DON_VI_TRINH', 'Đơn vị trình', 6);



INSERT INTO public.dm_don_vi VALUES
	('BAN_TO_CHUC', '2. Ban Tổ chức Tỉnh ủy', 2, false, NULL, NULL),
	('UY_BAN_KIEM_TRA', '3. Ủy ban Kiểm tra Tỉnh ủy', 3, false, NULL, NULL),
	('BAN_NOI_CHINH', '4. Ban Nội chính Tỉnh ủy', 4, false, NULL, NULL),
	('BAN_TUYEN_GIAO', '5. Ban Tuyên giáo Tỉnh ủy', 5, false, NULL, NULL),
	('DANG_UY_UBND', '6. Đảng ủy Ủy ban nhân dân tỉnh', 6, false, NULL, NULL),
	('DANG_UY_HDND', '7. Đảng ủy Hội đồng nhân dân tỉnh', 7, false, NULL, NULL),
	('DANG_UY_MTTQ', '8. Đảng ủy Mặt trận Tổ quốc Việt Nam tỉnh', 8, false, NULL, NULL),
	('DANG_UY_CONG_AN', '9. Đảng ủy Công an tỉnh', 9, false, NULL, NULL),
	('DANG_UY_QUAN_SU', '10. Đảng ủy Quân sự tỉnh', 10, false, NULL, NULL),
	('TO_CONG_TAC_BCD', '11. Các tổ công tác/Ban chỉ đạo', 11, false, NULL, NULL),
	('BAN_THUONG_VU', '12. Ban Thường vụ Tỉnh ủy', 12, false, NULL, NULL),
	('CO_QUAN_KHAC', '13. Các cơ quan, đơn vị khác', 13, false, NULL, NULL),
	('VAN_PHONG_TINH_UY', '1. Văn phòng Tỉnh ủy', 1, true, NULL, NULL),
	('TONG_HOP', 'Phòng Tổng hợp', 14, true, 'TONG_HOP', NULL),
	('HC_LT', 'Phòng Hành chính - Lưu trữ', 15, true, 'HC_LT', NULL),
	('CDS_CY', 'Phòng Chuyển đổi số - Cơ yếu', 16, true, 'CDS_CY', NULL),
	('TAI_CHINH_DANG', 'Phòng Tài chính Đảng', 17, true, 'TAI_CHINH_DANG', NULL),
	('QUAN_TRI', 'Phòng Quản trị', 18, true, 'QUAN_TRI', NULL),
	('E2E_RT', 'Phòng E2E RT (E2E-SEED)', 19, true, 'E2E_RT', NULL);



INSERT INTO public.dm_khoi_linh_vuc VALUES
	('XAY_DUNG_DANG', 'Xây dựng Đảng và hệ thống chính trị', 1, true),
	('KINH_TE', 'Kinh tế', 2, true),
	('VAN_HOA_XA_HOI', 'Văn hóa – xã hội, khoa học công nghệ, chuyển đổi số', 3, true),
	('QUOC_PHONG_AN_NINH', 'Quốc phòng – an ninh, nội chính, tư pháp', 4, true),
	('THAM_MUU_VAN_PHONG', 'Tham mưu tổng hợp, công tác Văn phòng', 5, true),
	('KHONG_THUOC', 'Không thuộc lĩnh vực trọng tâm', 99, true);



INSERT INTO public.dm_nganh VALUES
	('THAM_MUU_TONG_HOP', '1. Tham mưu tổng hợp (sự kiện/vấn đề lớn, quan trọng của tỉnh)', 1, 'THAM_MUU_VAN_PHONG'),
	('TUYEN_GIAO', '2. Công tác tuyên giáo - Trường Chính trị', 2, 'XAY_DUNG_DANG'),
	('NOI_CHINH', '3. Nội chính - ANQP - Tư pháp', 3, 'QUOC_PHONG_AN_NINH'),
	('TO_CHUC_XAY_DUNG_DANG', '4. Tổ chức, xây dựng Đảng - Kiểm tra Đảng - Xây dựng chính quyền', 4, 'XAY_DUNG_DANG'),
	('CONG_NGHIEP_NANG_LUONG', '5. Công nghiệp - Năng lượng - Khu/cụm CN - Khu kinh tế - Đối ngoại Đảng', 5, 'KINH_TE'),
	('NONG_NGHIEP_MOI_TRUONG', '6. Nông nghiệp - Tài nguyên - Môi trường - PCTT', 6, 'KINH_TE'),
	('MTTQ_DOAN_THE', '7. MTTQ và các tổ chức chính trị xã hội', 7, 'XAY_DUNG_DANG'),
	('KINH_TE_TONG_HOP', '8. Kinh tế tổng hợp - Tài chính - Đầu tư - Ngân sách', 8, 'KINH_TE'),
	('XAY_DUNG_GIAO_THONG', '9. Xây dựng - Giao thông - Dự án giao thông trọng điểm', 9, 'KINH_TE'),
	('VAN_HOA_XA_HOI', '10. Văn hóa - Xã hội - KHCN - Chuyển đổi số', 10, 'VAN_HOA_XA_HOI'),
	('HOI_DONG_NHAN_DAN', '11. Công tác Hội đồng nhân dân', 11, 'XAY_DUNG_DANG'),
	('VAN_PHONG_TINH_UY', '12. Văn phòng Tỉnh ủy', 12, 'THAM_MUU_VAN_PHONG'),
	('KHONG_THUOC', 'Không thuộc ngành, lĩnh vực nào', 99, 'KHONG_THUOC');



INSERT INTO public.dm_linh_vuc VALUES
	('LV01_THAM_MUU_TONG_HOP', 'THAM_MUU_TONG_HOP', 'Tham mưu tổng hợp (sự kiện/vấn đề lớn, quan trọng của tỉnh)', 1, NULL),
	('LV02_CONG_TAC_TUYEN_GIAO', 'TUYEN_GIAO', 'Công tác tuyên giáo', 1, NULL),
	('LV02_TRUONG_CHINH_TRI', 'TUYEN_GIAO', 'Trường Chính trị', 2, NULL),
	('LV03_NOI_CHINH', 'NOI_CHINH', 'Nội chính', 1, NULL),
	('LV03_ANQP', 'NOI_CHINH', 'ANQP', 2, NULL),
	('LV03_TU_PHAP', 'NOI_CHINH', 'Tư pháp', 3, NULL),
	('LV04_TO_CHUC_XAY_DUNG_DANG', 'TO_CHUC_XAY_DUNG_DANG', 'Tổ chức, xây dựng Đảng', 1, NULL),
	('LV04_KIEM_TRA_DANG', 'TO_CHUC_XAY_DUNG_DANG', 'Kiểm tra Đảng', 2, NULL),
	('LV04_XAY_DUNG_CHINH_QUYEN', 'TO_CHUC_XAY_DUNG_DANG', 'Xây dựng chính quyền', 3, NULL),
	('LV05_CONG_NGHIEP', 'CONG_NGHIEP_NANG_LUONG', 'Công nghiệp', 1, NULL),
	('LV05_NANG_LUONG', 'CONG_NGHIEP_NANG_LUONG', 'Năng lượng', 2, NULL),
	('LV05_KHU_CUM_CN', 'CONG_NGHIEP_NANG_LUONG', 'Khu/cụm CN', 3, NULL),
	('LV05_KHU_KINH_TE', 'CONG_NGHIEP_NANG_LUONG', 'Khu kinh tế', 4, NULL),
	('LV05_DOI_NGOAI_DANG', 'CONG_NGHIEP_NANG_LUONG', 'Đối ngoại Đảng', 5, NULL),
	('LV06_NONG_NGHIEP', 'NONG_NGHIEP_MOI_TRUONG', 'Nông nghiệp', 1, NULL),
	('LV06_TAI_NGUYEN', 'NONG_NGHIEP_MOI_TRUONG', 'Tài nguyên', 2, NULL),
	('LV06_MOI_TRUONG', 'NONG_NGHIEP_MOI_TRUONG', 'Môi trường', 3, NULL),
	('LV06_PCTT', 'NONG_NGHIEP_MOI_TRUONG', 'PCTT', 4, NULL),
	('LV07_MTTQ_DOAN_THE', 'MTTQ_DOAN_THE', 'MTTQ và các tổ chức chính trị xã hội', 1, NULL),
	('LV08_KINH_TE_TONG_HOP', 'KINH_TE_TONG_HOP', 'Kinh tế tổng hợp', 1, NULL),
	('LV08_TAI_CHINH', 'KINH_TE_TONG_HOP', 'Tài chính', 2, NULL),
	('LV08_DAU_TU', 'KINH_TE_TONG_HOP', 'Đầu tư', 3, NULL),
	('LV08_NGAN_SACH', 'KINH_TE_TONG_HOP', 'Ngân sách', 4, NULL),
	('LV09_XAY_DUNG', 'XAY_DUNG_GIAO_THONG', 'Xây dựng', 1, NULL),
	('LV09_GIAO_THONG', 'XAY_DUNG_GIAO_THONG', 'Giao thông', 2, NULL),
	('LV09_DU_AN_GIAO_THONG_TRONG_DIEM', 'XAY_DUNG_GIAO_THONG', 'Dự án giao thông trọng điểm', 3, NULL),
	('LV10_VAN_HOA', 'VAN_HOA_XA_HOI', 'Văn hóa', 1, NULL),
	('LV10_XA_HOI', 'VAN_HOA_XA_HOI', 'Xã hội', 2, NULL),
	('LV10_KHCN', 'VAN_HOA_XA_HOI', 'KHCN', 3, NULL),
	('LV10_CHUYEN_DOI_SO', 'VAN_HOA_XA_HOI', 'Chuyển đổi số', 4, NULL),
	('LV11_CONG_TAC_HOI_DONG_NHAN_DAN', 'HOI_DONG_NHAN_DAN', 'Công tác Hội đồng nhân dân', 1, NULL),
	('LV12_VAN_PHONG_TINH_UY', 'VAN_PHONG_TINH_UY', 'Văn phòng Tỉnh ủy', 1, NULL),
	('LV99_KHONG_THUOC', 'KHONG_THUOC', 'Không thuộc lĩnh vực nào', 1, NULL);



INSERT INTO public.dm_loai_thoi_han VALUES
	('THUONG_XUYEN', 'Nhiệm vụ thường xuyên', 3, false),
	('CHO_QUYET_DINH', 'Chờ quyết định/điều kiện khác', 4, false),
	('CO_HAN_CU_THE', 'Có hạn cụ thể', 1, true),
	('KY_BAN_HANH', 'Ký ban hành (trong 10 ngày)', 2, true);



INSERT INTO public.dm_nguon_nhiem_vu VALUES
	('CHUONG_TRINH_CONG_TAC', 'Chương trình công tác năm', 1, true),
	('NHIEM_VU_DINH_KY', 'Nhiệm vụ định kỳ', 2, true),
	('LINH_VUC_TRONG_TAM', 'Lĩnh vực trọng tâm', 3, true),
	('VAN_BAN_CAN_THEO_DOI', 'Văn bản cần theo dõi', 4, true),
	('NHIEM_VU_DA_BIET_TRUOC', 'Nhiệm vụ đã biết trước', 5, true),
	('NHIEM_VU_PHAT_SINH', 'Nhiệm vụ phát sinh', 6, true);



INSERT INTO public.dm_san_pham VALUES
	('TO_TRINH', 'Tờ trình', 1),
	('DU_THAO_VAN_BAN', 'Dự thảo văn bản', 2),
	('BAO_CAO', 'Báo cáo', 3),
	('KE_HOACH', 'Kế hoạch', 4),
	('QUYET_DINH', 'Quyết định', 5),
	('CONG_VAN', 'Công văn', 6),
	('DE_AN', 'Đề án', 7),
	('CHUONG_TRINH', 'Chương trình', 8),
	('THONG_BAO', 'Thông báo', 9),
	('HUONG_DAN', 'Hướng dẫn', 10),
	('QUY_CHE', 'Quy chế / Quy định', 11),
	('KHAC', 'Khác', 99);



INSERT INTO public.dm_tien_do VALUES
	('DANG_THUC_HIEN', 'Đang thực hiện', 1),
	('HOAN_THANH', 'Hoàn thành', 2);















INSERT INTO public.cau_hinh_ai VALUES
	(1, 'anthropic', 'claude-sonnet-5-5', NULL, 'medium', true, true, 300, 40, NULL, NULL);






INSERT INTO public.dm_nhom_muc_tieu VALUES
	('DOT_PHA', 'Nội dung đột phá', 'Nội dung đột phá', NULL, 1, true),
	('CHUONG_TRINH', 'Chương trình trọng tâm', 'Chương trình trọng tâm', NULL, 2, true),
	('NQ_TW', 'Nghị quyết của Trung ương', 'Nghị quyết Trung ương', '^[0-9]{1,5}-NQ/TW$', 3, true),
	('NQ_TU', 'Nghị quyết, chương trình của Tỉnh ủy', 'Nghị quyết Tỉnh ủy', '^[0-9]{1,5}-(NQ|CTr)/TU$', 4, true),
	('CHI_TIEU', 'Chỉ tiêu chủ yếu', 'Chỉ tiêu chủ yếu', NULL, 5, true),
	('KHONG_THUOC', 'Không thuộc mục tiêu then chốt', 'Không thuộc', NULL, 99, true);



INSERT INTO public.dm_muc_tieu VALUES
	('DP_CAN_BO', 'DOT_PHA', 'Nâng cao chất lượng đội ngũ cán bộ lãnh đạo, quản lý và nguồn nhân lực chất lượng cao', 'Đột phá cán bộ, nguồn nhân lực', NULL, 'Nghị quyết Đại hội XX Đảng bộ tỉnh — nội dung đột phá', NULL, 1, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('DP_HA_TANG', 'DOT_PHA', 'Phát triển kết cấu hạ tầng giao thông, đô thị và môi trường', 'Đột phá hạ tầng giao thông, đô thị, môi trường', NULL, 'Nghị quyết Đại hội XX Đảng bộ tỉnh — nội dung đột phá', NULL, 2, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('DP_KHCN_CDS', 'DOT_PHA', 'Thúc đẩy khoa học, công nghệ, đổi mới sáng tạo và chuyển đổi số', 'Đột phá khoa học, công nghệ, đổi mới sáng tạo, chuyển đổi số', NULL, 'Nghị quyết Đại hội XX Đảng bộ tỉnh — nội dung đột phá', NULL, 3, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CTR_DU_LICH', 'CHUONG_TRINH', 'Phát triển du lịch bền vững, hạt nhân là Công viên địa chất toàn cầu UNESCO Non nước Cao Bằng và thác Bản Giốc', 'Du lịch bền vững', NULL, 'Chương trình trọng tâm của Tỉnh ủy, giai đoạn 2025–2030', NULL, 11, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CTR_KINH_TE_RUNG', 'CHUONG_TRINH', 'Bảo vệ và khai thác hiệu quả kinh tế rừng', 'Kinh tế rừng', NULL, 'Chương trình trọng tâm của Tỉnh ủy, giai đoạn 2025–2030', NULL, 12, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CTR_CUA_KHAU', 'CHUONG_TRINH', 'Phát triển kinh tế cửa khẩu', 'Kinh tế cửa khẩu', NULL, 'Chương trình trọng tâm của Tỉnh ủy, giai đoạn 2025–2030', NULL, 13, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_DH_XIV', 'NQ_TW', 'Nghị quyết Đại hội đại biểu toàn quốc lần thứ XIV của Đảng', 'Nghị quyết Đại hội XIV', 'Mục tiêu, nhiệm vụ trọng tâm, đột phá chiến lược 2026–2030', NULL, NULL, 21, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_GRDP', 'CHI_TIEU', 'Tốc độ tăng trưởng tổng sản phẩm trên địa bàn (GRDP) bình quân', 'Tăng trưởng GRDP bình quân', 'Kinh tế', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', '≥ 10%/năm', 41, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_GRDP_DAU_NGUOI', 'CHI_TIEU', 'GRDP bình quân đầu người', 'GRDP bình quân đầu người', 'Kinh tế', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', '75–80 triệu đồng', 42, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_THU_NGAN_SACH', 'CHI_TIEU', 'Thu ngân sách nhà nước trên địa bàn', 'Thu ngân sách trên địa bàn', 'Kinh tế', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'tăng bình quân 12%/năm', 43, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_KINH_TE_SO', 'CHI_TIEU', 'Tỷ trọng kinh tế số trong GRDP', 'Kinh tế số', 'Kinh tế', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'tối thiểu 20% GRDP', 44, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_HO_NGHEO', 'CHI_TIEU', 'Giảm tỷ lệ hộ nghèo đa chiều', 'Giảm tỷ lệ hộ nghèo', 'Văn hóa – xã hội', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'trên 3%/năm', 45, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_NONG_THON_MOI', 'CHI_TIEU', 'Tỷ lệ xã đạt chuẩn nông thôn mới', 'Xã đạt chuẩn nông thôn mới', 'Văn hóa – xã hội', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'trên 35,84% số xã', 46, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_DICH_VU_CONG', 'CHI_TIEU', 'Tỷ lệ người dân, doanh nghiệp sử dụng dịch vụ công trực tuyến', 'Dịch vụ công trực tuyến', 'Cải cách hành chính', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'trên 90%', 47, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_TO_CHUC_DANG', 'CHI_TIEU', 'Tỷ lệ tổ chức đảng hoàn thành tốt nhiệm vụ trở lên', 'Tổ chức đảng hoàn thành tốt nhiệm vụ', 'Xây dựng Đảng', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', 'từ 80% trở lên mỗi năm', 48, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('CHT_KET_NAP_DANG', 'CHI_TIEU', 'Kết nạp đảng viên mới', 'Kết nạp đảng viên mới', 'Xây dựng Đảng', 'Nghị quyết Đại hội XX Đảng bộ tỉnh — chỉ tiêu chủ yếu', '1.500–1.600 đảng viên/năm', 49, true, NULL, 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_57', 'NQ_TW', 'Nghị quyết số 57-NQ/TW', 'Nghị quyết 57-NQ/TW', 'Đột phá phát triển khoa học, công nghệ, đổi mới sáng tạo và chuyển đổi số quốc gia', NULL, NULL, 22, true, '57-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_59', 'NQ_TW', 'Nghị quyết số 59-NQ/TW', 'Nghị quyết 59-NQ/TW', 'Hội nhập quốc tế trong tình hình mới', NULL, NULL, 23, true, '59-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_66', 'NQ_TW', 'Nghị quyết số 66-NQ/TW', 'Nghị quyết 66-NQ/TW', 'Đổi mới công tác xây dựng và thi hành pháp luật', NULL, NULL, 24, true, '66-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_68', 'NQ_TW', 'Nghị quyết số 68-NQ/TW', 'Nghị quyết 68-NQ/TW', 'Phát triển kinh tế tư nhân', NULL, NULL, 25, true, '68-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_70', 'NQ_TW', 'Nghị quyết số 70-NQ/TW', 'Nghị quyết 70-NQ/TW', 'Bảo đảm an ninh năng lượng quốc gia', NULL, NULL, 26, true, '70-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_71', 'NQ_TW', 'Nghị quyết số 71-NQ/TW', 'Nghị quyết 71-NQ/TW', 'Đột phá phát triển giáo dục và đào tạo', NULL, NULL, 27, true, '71-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_72', 'NQ_TW', 'Nghị quyết số 72-NQ/TW', 'Nghị quyết 72-NQ/TW', 'Bảo vệ, chăm sóc và nâng cao sức khỏe Nhân dân', NULL, NULL, 28, true, '72-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_79', 'NQ_TW', 'Nghị quyết số 79-NQ/TW', 'Nghị quyết 79-NQ/TW', 'Phát triển kinh tế nhà nước', NULL, NULL, 29, true, '79-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('NQ_80', 'NQ_TW', 'Nghị quyết số 80-NQ/TW', 'Nghị quyết 80-NQ/TW', 'Phát triển văn hóa Việt Nam', NULL, NULL, 30, true, '80-NQ/TW', 'MOI', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.18237+07', NULL, NULL, NULL),
	('KHONG_THUOC', 'KHONG_THUOC', 'Không thuộc mục tiêu then chốt nào', 'Không thuộc mục tiêu then chốt', 'Nhiệm vụ không phục vụ trực tiếp mục tiêu then chốt nào của danh mục', NULL, NULL, 1, true, NULL, 'DA_DOI_CHIEU', 'KHOI_TAO', NULL, '2026-12-31 11:22:40.218368+07', NULL, NULL, NULL);


















INSERT INTO public.nvq_truc VALUES
	(1, 'Thực hiện mục tiêu phát triển kinh tế - xã hội và nhiệm vụ chính trị được giao', 'Kinh tế - xã hội', true),
	(2, 'Hoàn thiện thể chế, đẩy mạnh phân cấp, phân quyền gắn với kiểm tra, giám sát', 'Thể chế, kiểm tra, giám sát', true),
	(3, 'Thúc đẩy phát triển khoa học, công nghệ, đổi mới sáng tạo và chuyển đổi số', 'KHCN, ĐMST, chuyển đổi số', true),
	(4, 'Xây dựng Đảng và hệ thống chính trị trong sạch, vững mạnh; giữ gìn đoàn kết, thống nhất nội bộ; phòng, chống tham nhũng, lãng phí, tiêu cực', 'Xây dựng Đảng, hệ thống chính trị', true),
	(5, 'Phát triển văn hóa, con người, bảo đảm an sinh xã hội, nâng cao đời sống Nhân dân', 'Văn hóa, an sinh xã hội', true),
	(6, 'Củng cố quốc phòng, an ninh, giữ vững ổn định chính trị - xã hội, nâng cao hiệu quả đối ngoại và hội nhập quốc tế', 'Quốc phòng, an ninh, đối ngoại', true);




































INSERT INTO public.kl_cau_hinh VALUES
	('nguong_sap_den_han_ngay', '7', 'Còn ≤ N ngày tới hạn thì xếp "Sắp đến hạn"'),
	('han_phan_hoi_mac_dinh_ngay', '2', 'Hạn phản hồi mặc định của một chỉ đạo (ngày)'),
	('ky_ban_hanh_ngay', '10', 'Loại "Ký ban hành": hạn = ngày ban hành + N ngày (tự tính)'),
	('nguong_khong_cap_nhat_ngay', '30', 'Việc đang mở quá N ngày không ai cập nhật → chỉ số chất lượng dữ liệu'),
	('nguong_vang_ngay', '3', 'Mức VÀNG: còn ≤ N ngày tới hạn mà chưa có minh chứng (CN-4.1)'),
	('nguong_do_dac_biet_ngay', '3', 'Mức ĐỎ ĐẶC BIỆT: quá hạn ≥ N ngày (CN-4.3, chủ dự án chọn cận dưới 3)'),
	('ngay_ra_soat_toi_da', '30', 'Việc chờ điều kiện tạo mới: ngày rà soát tối đa N ngày kể từ ngày giao (CH-8)'),
	('canh_bao_nhac_lai_ngay', '3', 'Cùng nhiệm vụ, cùng mức cảnh báo: chỉ nhắc lại sau N ngày'),
	('chi_dao_tt_han_phan_hoi_ngay', '2', 'Chỉ đạo Thường trực: hạn phản hồi mặc định, tính bằng ngày làm việc (bỏ Thứ Bảy, Chủ nhật)'),
	('tu_choi_han_duyet_ngay', '2', 'Đề nghị từ chối: nhắc cấp duyệt sau N ngày làm việc chưa duyệt'),
	('do_khan_KHAN_vang', '5', 'Khẩn: mức VÀNG khi còn ≤ N ngày tới hạn, chưa có minh chứng'),
	('do_khan_KHAN_nhac_lai', '2', 'Khẩn: cùng mức cảnh báo chỉ nhắc lại sau N ngày'),
	('do_khan_KHAN_han_phan_hoi', '1', 'Khẩn: hạn phản hồi chỉ đạo N ngày làm việc'),
	('do_khan_THUONG_KHAN_vang', '5', 'Thượng khẩn: mức VÀNG khi còn ≤ N ngày tới hạn'),
	('do_khan_THUONG_KHAN_nhac_lai', '1', 'Thượng khẩn: nhắc lại hằng ngày'),
	('do_khan_THUONG_KHAN_han_phan_hoi', '0', 'Thượng khẩn: phản hồi trong ngày (0 ngày làm việc)'),
	('do_khan_HOA_TOC_vang', '5', 'Hỏa tốc: mức VÀNG khi còn ≤ N ngày tới hạn'),
	('do_khan_HOA_TOC_nhac_lai', '1', 'Hỏa tốc: nhắc lại hằng ngày'),
	('do_khan_HOA_TOC_han_phan_hoi', '0', 'Hỏa tốc: phản hồi trong ngày (0 ngày làm việc)'),
	('hoa_toc_da_nhan_gio', '2', 'Hỏa tốc: người nhận phải bấm "Đã nhận" trong N giờ làm việc (7h30–17h, bỏ T7/CN)'),
	('thuong_truc_han_nhan_ngay', '1', 'Việc Thường trực giao: người nhận phải xác nhận nhận việc trong N ngày làm việc'),
	('xac_nhan_nhan_viec', '1', 'Nhận việc: 1 = cán bộ tự bấm "Xác nhận đã nhận" (việc Thường trực giao nhắc sau 1 ngày làm việc); 2 = tự động coi như đã nhận ngay khi giao, không cần xác nhận (v3.18)'),
	('pham_vi_chuyen_vien', '1', 'Phạm vi xem của chuyên viên: 1 = chỉ việc mình chủ trì / theo dõi / đã giao; 2 = xem thêm mọi việc của phòng mình (chỉ xem — quyền ghi không đổi; có thêm Tổng quan phòng, Nhiệm vụ của phòng) (v3.19)'),
	('minh_chung_bat_buoc_tep', '1', 'Tệp minh chứng: 1 = không bắt buộc (mặc định); 2 = nộp minh chứng phải kèm tệp (PDF, Word, Excel, ảnh; tối đa 10 MB) — NT-4 Công văn 1400 (v3.20)'),
	('xem_toan_bo', '1', 'Phạm vi xem nhiệm vụ: 1 = mỗi cán bộ thấy việc trong phạm vi của mình; 2 = mọi cán bộ xem toàn bộ nhiệm vụ (chỉ xem — quyền sửa, chỉ đạo, nộp minh chứng vẫn theo phạm vi phụ trách)'),
	('goi_y_so_lan_xet', '20', 'Gợi ý mục tiêu then chốt: số lần hiện tối thiểu trước khi hệ thống tự nâng / hạ mức một quy tắc'),
	('goi_y_nang_phan_tram', '90', 'Gợi ý mục tiêu then chốt: tỷ lệ được chấp nhận (%) để tự nâng quy tắc gợi ý thành tích sẵn'),
	('goi_y_ha_phan_tram', '80', 'Gợi ý mục tiêu then chốt: tích sẵn được giữ dưới tỷ lệ này (%) thì tự hạ thành gợi ý'),
	('goi_y_tat_phan_tram', '5', 'Gợi ý mục tiêu then chốt: gợi ý được chấp nhận dưới tỷ lệ này (%) sau 30 lần thì tự tắt');

































INSERT INTO public.nvq_don_vi VALUES
	('DU_UBND', 'Đảng ủy UBND tỉnh', 1, '{"đảng ủy ubnd","đảng ủy ủy ban nhân dân"}', true),
	('DU_HDND', 'Đảng ủy HĐND tỉnh', 2, '{"đảng ủy hđnd","đảng ủy hội đồng nhân dân"}', true),
	('UBKT', 'Ủy ban Kiểm tra Tỉnh ủy', 3, '{"ủy ban kiểm tra",ubkt}', true),
	('BTC', 'Ban Tổ chức Tỉnh ủy', 4, '{"ban tổ chức"}', true),
	('BTG', 'Ban Tuyên giáo Tỉnh ủy', 5, '{"ban tuyên giáo"}', true),
	('BNC', 'Ban Nội chính Tỉnh ủy', 6, '{"ban nội chính"}', true),
	('VPTU', 'Văn phòng Tỉnh ủy', 7, '{"văn phòng tỉnh ủy"}', true),
	('DU_MTTQ', 'Đảng ủy MTTQ, các đoàn thể tỉnh', 8, '{"đảng ủy mttq","đảng ủy mặt trận"}', true),
	('DU_CA', 'Đảng ủy Công an tỉnh', 9, '{"đảng ủy công an"}', true),
	('DU_QS', 'Đảng ủy Quân sự tỉnh', 10, '{"đảng ủy quân sự"}', true),
	('BAO_PTTH', 'Báo và Phát thanh, truyền hình Cao Bằng', 11, '{"báo và ptth","báo và phát thanh"}', true);



INSERT INTO public.nvq_lanh_dao VALUES
	('BI_THU', 'Bí thư Tỉnh ủy, Chủ tịch HĐND tỉnh', 1, true, false, '{"bí thư tỉnh ủy","chủ tịch hđnd"}', true),
	('PBT_TT', 'Phó Bí thư Thường trực Tỉnh ủy', 2, true, false, '{"phó bí thư thường trực"}', true),
	('PBT_UBND', 'Phó Bí thư Tỉnh ủy, Chủ tịch UBND tỉnh', 3, true, false, '{"chủ tịch ubnd","chủ tịch uỷ ban nhân dân","chủ tịch ủy ban nhân dân"}', true),
	('PBT_MTTQ', 'Phó Bí thư Tỉnh ủy, Chủ tịch Ủy ban MTTQ Việt Nam tỉnh', 4, false, false, '{"chủ tịch ủy ban mttq","chủ tịch ubmttq","chủ tịch ub mttq","chủ tịch mttq"}', true),
	('TT_TU', 'Các đồng chí Thường trực Tỉnh ủy', 5, false, true, '{"thường trực tỉnh ủy"}', true),
	('UV_BTV', 'Ủy viên Ban Thường vụ Tỉnh ủy', 6, false, false, '{"ủy viên ban thường vụ","ủy viên btv"}', true);



























INSERT INTO public.quy_tac_muc_tieu VALUES
	('044cfc18-01ec-4a7d-b385-9331eb78b361', 'NQ_57', 'SO_HIEU', '57-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8a382ebb-d3f1-4f7a-bb1c-cb99f2519e0d', 'NQ_59', 'SO_HIEU', '59-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('edd8c059-6a73-48b5-a552-17a1572a1245', 'NQ_66', 'SO_HIEU', '66-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('3b091659-32ff-415e-acb7-71a681010dea', 'NQ_68', 'SO_HIEU', '68-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('10d79b3d-2f54-4b29-ac6d-1eccd5058705', 'NQ_70', 'SO_HIEU', '70-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('7eff9c26-3252-4bd9-9d76-2e1eef6897c9', 'NQ_71', 'SO_HIEU', '71-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('923d2520-8b1d-4fb3-8e36-96be474b1bc6', 'NQ_72', 'SO_HIEU', '72-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('53c7c00e-35b2-40be-9d1f-4aae4fefeb2c', 'NQ_79', 'SO_HIEU', '79-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('c7842158-a1b9-4784-9d61-93ae6f075822', 'NQ_80', 'SO_HIEU', '80-NQ/TW', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('0220297f-d550-4581-95e0-828fd6bbfd6a', 'DP_CAN_BO', 'TU_KHOA', 'nguồn nhân lực chất lượng cao', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('5278897b-0dee-487a-97f4-43cb95e4ea11', 'DP_CAN_BO', 'TU_KHOA', 'đội ngũ cán bộ lãnh đạo, quản lý', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('7f7f36bb-a770-4452-934f-033036e0b7e5', 'DP_CAN_BO', 'TU_KHOA', 'chất lượng đội ngũ cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('3b820c95-8cd6-481b-a07e-b38396d6b643', 'DP_CAN_BO', 'TU_KHOA', 'quy hoạch cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('74842010-1fec-442b-b9cf-77d1541853ac', 'DP_CAN_BO', 'TU_KHOA', 'đào tạo, bồi dưỡng cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f2fd3537-0e59-4191-9418-fbd44a2c2e6d', 'DP_CAN_BO', 'TU_KHOA', 'luân chuyển cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('cf8a610b-4872-4b11-97af-4b38edcd1717', 'DP_CAN_BO', 'TU_KHOA', 'thu hút nhân tài', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('67ed05b4-84d7-4dd9-b0f5-91389f8c7393', 'DP_CAN_BO', 'TU_KHOA', 'công tác cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d7362db5-928e-4778-b7ad-57e8c305de45', 'DP_HA_TANG', 'LINH_VUC', 'LV09_DU_AN_GIAO_THONG_TRONG_DIEM', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('2c9f3530-704d-4273-8bc2-be2a64c21e47', 'DP_HA_TANG', 'LINH_VUC', 'LV09_GIAO_THONG', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('9fb8d9a8-9c4b-4229-b9d7-908facf4286d', 'DP_HA_TANG', 'TU_KHOA', 'đường cao tốc', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('0fd544cc-5ecd-4867-87e8-100629cd3d19', 'DP_HA_TANG', 'TU_KHOA', 'cao tốc Đồng Đăng – Trà Lĩnh', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f794b106-e533-4a99-8f6d-7bc0481cd6a1', 'DP_HA_TANG', 'TU_KHOA', 'kết cấu hạ tầng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('66a4471d-131d-41dd-8859-3d9140c67fe6', 'DP_HA_TANG', 'TU_KHOA', 'hạ tầng giao thông', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d5749415-c885-45b4-8a2e-38174001470e', 'DP_HA_TANG', 'TU_KHOA', 'hạ tầng đô thị', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ffecbf9f-ed34-4e19-bd0f-62c36fc3781b', 'DP_HA_TANG', 'TU_KHOA', 'chỉnh trang đô thị', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ae4a6b27-cd6f-4241-aefb-5be946824955', 'DP_HA_TANG', 'TU_KHOA', 'phát triển đô thị', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8e6bf8ea-1572-4521-bb10-7f3d45864e6d', 'DP_HA_TANG', 'TU_KHOA', 'giải phóng mặt bằng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('89c6c07f-bd96-4f79-b6c2-8007861d3da8', 'DP_KHCN_CDS', 'LINH_VUC', 'LV10_CHUYEN_DOI_SO', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('b11231eb-f465-45fe-9e9f-c30d0910aa38', 'DP_KHCN_CDS', 'LINH_VUC', 'LV10_KHCN', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f37a5407-9c30-49f8-8f79-37c69521ee61', 'DP_KHCN_CDS', 'TU_KHOA', 'chuyển đổi số', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f5876038-3729-4a7b-9ace-10c68dace8a5', 'DP_KHCN_CDS', 'TU_KHOA', 'đổi mới sáng tạo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('65463be3-b5ec-4acd-92d4-493528ec2240', 'DP_KHCN_CDS', 'TU_KHOA', 'khoa học, công nghệ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('65058653-0561-4481-90cb-eccbeaa7a54b', 'DP_KHCN_CDS', 'TU_KHOA', 'khoa học và công nghệ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ffe65a72-b238-4dd1-bc3e-303d74b5b97a', 'DP_KHCN_CDS', 'TU_KHOA', 'chính quyền số', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('5cd9c79b-dce6-4526-8f01-daa110d91564', 'DP_KHCN_CDS', 'TU_KHOA', 'xã hội số', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('55954a1c-bb69-4353-840e-6d6b5a6d22f7', 'DP_KHCN_CDS', 'TU_KHOA', 'nền tảng số', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('bbf9c3c9-5e0a-4ccc-8f11-a139add58fdd', 'DP_KHCN_CDS', 'TU_KHOA', 'dữ liệu số', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('57ce532a-e90b-498d-8188-d0bedcdb23c1', 'DP_KHCN_CDS', 'TU_KHOA', 'trí tuệ nhân tạo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('5cfc518d-df79-42da-8371-14b2249b965a', 'CTR_DU_LICH', 'TU_KHOA', 'Công viên địa chất', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('c4e9aa26-19b4-4daa-958a-1694ac7c1986', 'CTR_DU_LICH', 'TU_KHOA', 'thác Bản Giốc', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('75610cb9-f01b-4b8c-be6e-12e7a63833ac', 'CTR_DU_LICH', 'TU_KHOA', 'Non nước Cao Bằng', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('0333e12d-92a8-4275-bf91-9cb16dd480b6', 'CTR_DU_LICH', 'TU_KHOA', 'du lịch', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('600680b8-831f-410f-992e-3e1221e62ecc', 'CTR_DU_LICH', 'TU_KHOA', 'khách du lịch', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('29dc90f6-5398-4981-bfd7-64a70d754c2b', 'CTR_DU_LICH', 'TU_KHOA', 'sản phẩm du lịch', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('6eb398b6-acb4-4200-805d-7558a8c9755e', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'kinh tế rừng', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('b5041328-2f1f-4467-8db9-8c0d06755094', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'trồng rừng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('4948554c-888b-4931-9817-fbea6df70170', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'bảo vệ rừng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('1fff3c72-fe48-4eed-a438-a898f0cb0b98', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'phát triển rừng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('aa9e4703-9ae8-4f95-8c12-b3c54f5d00c7', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'lâm nghiệp', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('e2ebdfbc-88e9-443a-b103-2ac5e320b6f7', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'dược liệu dưới tán rừng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('48c304dd-9889-410c-a690-7948fc1739f0', 'CTR_KINH_TE_RUNG', 'TU_KHOA', 'tín chỉ carbon', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('0e51279d-6e0b-4076-9863-e1dbeabb306a', 'CTR_CUA_KHAU', 'LINH_VUC', 'LV05_KHU_KINH_TE', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d532718e-3f8c-4002-8f8c-e15ce0306e88', 'CTR_CUA_KHAU', 'TU_KHOA', 'kinh tế cửa khẩu', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f4afe4e4-a16a-4cb4-88b1-b6215221a319', 'CTR_CUA_KHAU', 'TU_KHOA', 'khu kinh tế cửa khẩu', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('76b25172-b1f0-4d4e-8d75-ae7e81d2f7e3', 'CTR_CUA_KHAU', 'TU_KHOA', 'cửa khẩu', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('dcb934d1-bf40-4518-beec-0aa86a79107e', 'CTR_CUA_KHAU', 'TU_KHOA', 'xuất nhập khẩu', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('936556bc-d628-47a4-bde9-0df3f45a7271', 'CTR_CUA_KHAU', 'TU_KHOA', 'logistics', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('9a2ba604-e47c-473b-905e-b8c4d383a528', 'CTR_CUA_KHAU', 'TU_KHOA', 'biên mậu', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('a75bd01f-5e7c-451a-b907-deeae513ea7b', 'NQ_DH_XIV', 'TU_KHOA', 'Đại hội XIV', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8b1cb2b8-4f00-4146-8be0-306dac26434a', 'NQ_DH_XIV', 'TU_KHOA', 'Đại hội đại biểu toàn quốc lần thứ XIV', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('10f9cfd7-1334-420b-b622-e4a08028f2c8', 'NQ_57', 'LINH_VUC', 'LV10_CHUYEN_DOI_SO', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f8b75190-f98d-4cfe-914c-55ede742693c', 'NQ_57', 'LINH_VUC', 'LV10_KHCN', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('65ea67a7-44ad-4f4e-b471-c47a7564efec', 'NQ_57', 'TU_KHOA', 'chuyển đổi số quốc gia', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d6d1dfcf-9dd0-4f78-a90c-598fee20b396', 'NQ_59', 'TU_KHOA', 'hội nhập quốc tế', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('b5aaf400-bd01-42d4-a52a-60f04aa98f74', 'NQ_59', 'LINH_VUC', 'LV05_DOI_NGOAI_DANG', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('3abaf26c-45b5-43e9-8863-ae3a23226b47', 'NQ_66', 'TU_KHOA', 'xây dựng và thi hành pháp luật', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('0208f64e-7038-4b5b-a92b-7dd50ceb6313', 'NQ_66', 'TU_KHOA', 'thi hành pháp luật', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('a2c22780-bccb-4785-b5f4-48a143666ff6', 'NQ_66', 'TU_KHOA', 'văn bản quy phạm pháp luật', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d2c2e3e5-cb55-4d2a-a0a9-36b5b43297ae', 'NQ_66', 'LINH_VUC', 'LV03_TU_PHAP', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('e65bd4dd-c7ac-4be0-a98d-4c8107616c2c', 'NQ_68', 'TU_KHOA', 'kinh tế tư nhân', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('5171785a-4c43-4a8f-8769-dc557fafbc60', 'NQ_68', 'TU_KHOA', 'doanh nghiệp tư nhân', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('7bf1c861-5257-4376-8949-23aea853e27b', 'NQ_68', 'TU_KHOA', 'hộ kinh doanh', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('b7bfb82e-020e-49f4-80ec-5d8a5ee1a33c', 'NQ_68', 'TU_KHOA', 'doanh nghiệp nhỏ và vừa', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('18dd61d9-4be9-44c5-b3d1-cdaf8d1a45d5', 'NQ_68', 'TU_KHOA', 'môi trường đầu tư kinh doanh', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('9dc710a3-a1df-4270-8a9c-cc97f44ae15d', 'NQ_70', 'LINH_VUC', 'LV05_NANG_LUONG', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ca1c7f8f-03d2-4b42-a591-f201a5bd35ec', 'NQ_70', 'TU_KHOA', 'an ninh năng lượng', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('c2988746-c7d9-4b0a-9eef-ba75d0e3dbce', 'NQ_70', 'TU_KHOA', 'năng lượng tái tạo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('58a4f07d-8f73-4e8d-883f-b3dfa2ae9031', 'NQ_70', 'TU_KHOA', 'thủy điện', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('b0e830ea-4dce-485f-8afc-50599547b274', 'NQ_70', 'TU_KHOA', 'điện gió', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8a1ac5ce-d9c4-489c-9554-64e089edd8a7', 'NQ_70', 'TU_KHOA', 'điện mặt trời', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('56d293b4-dbf4-42c3-a230-06a7295d8d2f', 'NQ_70', 'TU_KHOA', 'lưới điện', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('c2ccf974-f72a-45b6-b6c4-e9506fbe2fee', 'NQ_71', 'TU_KHOA', 'giáo dục và đào tạo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('23a0a9c0-a003-4cb3-9e65-c419a117e9f6', 'NQ_71', 'TU_KHOA', 'giáo dục, đào tạo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f5d43015-677d-47d7-8891-baecebbf409e', 'NQ_71', 'TU_KHOA', 'đổi mới giáo dục', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('97ef6ffc-0a8a-4394-bb12-8a0edfee5d59', 'NQ_71', 'TU_KHOA', 'trường học', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('6940178c-faae-46ef-9f0c-8e06b5600b4a', 'NQ_71', 'TU_KHOA', 'giáo viên', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f2c1e7a3-e146-4187-804a-8f9f935eb34d', 'NQ_71', 'TU_KHOA', 'học sinh', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('a9affffd-9021-4649-9f63-ac6a49cf679c', 'NQ_71', 'LOAI_TRU', 'bồi dưỡng cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('7eeb1560-b7a4-4afb-af69-104fd1def5ae', 'NQ_71', 'LOAI_TRU', 'đào tạo cán bộ', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('c2e041de-a2cd-4f4d-8279-44bb9a3dba3b', 'NQ_72', 'TU_KHOA', 'chăm sóc sức khỏe', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8ec9b690-8a79-4bf7-a3c8-5755687d44f4', 'NQ_72', 'TU_KHOA', 'y tế', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ac5aefd3-1787-484f-a082-ccf049637692', 'NQ_72', 'TU_KHOA', 'khám chữa bệnh', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('41286a82-9bc3-4cf3-beb6-ba44fe78245f', 'NQ_72', 'TU_KHOA', 'bệnh viện', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('195546d4-2467-42be-9ddb-d006894bf6b3', 'NQ_72', 'TU_KHOA', 'bảo hiểm y tế', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('2a81b7c9-c059-444f-8cdf-710f5bdc9c90', 'NQ_79', 'TU_KHOA', 'kinh tế nhà nước', DEFAULT, 'TU_TICH', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('fc4efffd-282b-470c-b20f-db86cfb0545a', 'NQ_79', 'TU_KHOA', 'doanh nghiệp nhà nước', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('78cc13a9-a696-4102-a7ab-f8c9ec2561e2', 'NQ_79', 'TU_KHOA', 'vốn nhà nước', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('988b070e-99ea-4d44-859c-6f89e2bf2342', 'NQ_80', 'TU_KHOA', 'phát triển văn hóa', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('616d32db-8706-4067-ba2e-5213f41946d9', 'NQ_80', 'TU_KHOA', 'di sản văn hóa', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('6bafb55f-8f16-4a3f-ba7d-46cb199b4736', 'NQ_80', 'TU_KHOA', 'bản sắc văn hóa', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8bfcaf29-8ea4-4128-a572-ef9478d3d10c', 'NQ_80', 'TU_KHOA', 'thiết chế văn hóa', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d2268e96-1766-402a-b386-b7ca5d3f0ec6', 'NQ_80', 'LINH_VUC', 'LV10_VAN_HOA', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ef35eaa6-faae-43d9-b835-c2bb4a122499', 'CHT_GRDP', 'TU_KHOA', 'GRDP', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('41f99107-808e-45ff-8e99-ab7aba7c30f0', 'CHT_GRDP', 'TU_KHOA', 'tăng trưởng kinh tế', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('8b3b9af3-e880-445f-bb80-019eb82e636c', 'CHT_GRDP', 'TU_KHOA', 'tốc độ tăng trưởng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('568de0b4-6945-4b09-8ea9-4a5a6d603ad2', 'CHT_GRDP_DAU_NGUOI', 'TU_KHOA', 'GRDP bình quân đầu người', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('dfb32e97-c199-4a82-a657-500630f8479a', 'CHT_GRDP_DAU_NGUOI', 'TU_KHOA', 'thu nhập bình quân đầu người', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('67000e58-beb9-486b-8aef-bd7f1e1a6cd6', 'CHT_THU_NGAN_SACH', 'TU_KHOA', 'thu ngân sách', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('ea3a0770-1474-4244-9878-2c87b3d8ade3', 'CHT_THU_NGAN_SACH', 'TU_KHOA', 'chống thất thu', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('3bc3db35-2bf5-4587-bbe9-8f63ff9d92f9', 'CHT_THU_NGAN_SACH', 'LINH_VUC', 'LV08_NGAN_SACH', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('5cfba5eb-ab66-48b9-b7fd-a35dcd9d8958', 'CHT_KINH_TE_SO', 'TU_KHOA', 'kinh tế số', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('45bd2fa0-7e72-47c2-8d61-1c287da408b3', 'CHT_KINH_TE_SO', 'TU_KHOA', 'thương mại điện tử', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('d1fc6631-57a4-4029-9ec6-0d047b3b5f80', 'CHT_HO_NGHEO', 'TU_KHOA', 'giảm nghèo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('79a91517-a961-489c-add8-302d7a4bac02', 'CHT_HO_NGHEO', 'TU_KHOA', 'hộ nghèo', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('a46cc36c-dc99-4346-afec-53084fc7db28', 'CHT_HO_NGHEO', 'TU_KHOA', 'nghèo đa chiều', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('64c9a4aa-bb3d-40ff-b893-9a30c3c79ba9', 'CHT_NONG_THON_MOI', 'TU_KHOA', 'nông thôn mới', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('384841a3-773d-47a4-9589-80388404ee0e', 'CHT_DICH_VU_CONG', 'TU_KHOA', 'dịch vụ công trực tuyến', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('9cdd6d90-eaad-4254-8561-4c1a724ff410', 'CHT_DICH_VU_CONG', 'TU_KHOA', 'thủ tục hành chính', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('59cb0eef-89d2-4aa3-a121-f72b6f0e5a22', 'CHT_DICH_VU_CONG', 'TU_KHOA', 'cải cách hành chính', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('1755ac99-fa41-4a3d-a61e-55c44efdbb38', 'CHT_TO_CHUC_DANG', 'TU_KHOA', 'tổ chức cơ sở đảng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('86c9c995-34ae-45ea-bd21-9f44ab65b5df', 'CHT_TO_CHUC_DANG', 'TU_KHOA', 'đánh giá, xếp loại tổ chức đảng', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('f3e61d5e-4a6d-41ea-b99c-ff5e1bf5979a', 'CHT_KET_NAP_DANG', 'TU_KHOA', 'kết nạp đảng viên', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL),
	('035b6e96-0b8b-43f3-bf8f-3efe3ebe4732', 'CHT_KET_NAP_DANG', 'TU_KHOA', 'phát triển đảng viên', DEFAULT, 'GOI_Y', 'BAT', false, 'KHOI_TAO', 0, 0, 0, '2026-12-31 11:22:40.213555+07', NULL, '2026-12-31 11:22:40.213555+07', NULL);






INSERT INTO public.phu_trach_phong VALUES
	('1af8f65b-c78a-4ee9-b986-ccb0c7a4d117', '00000000-0000-4000-8000-000000000002', 'TONG_HOP', '2026-01-01', NULL, 'seed', NULL, '2026-12-31 11:22:41.61645+07', NULL, NULL),
	('fdb92503-7df8-4c9f-8da5-96c6a38c40ea', '00000000-0000-4000-8000-000000000006', 'QUAN_TRI', '2026-01-01', NULL, 'seed', NULL, '2026-12-31 11:22:41.61645+07', NULL, NULL),
	('38955050-754b-4338-aa12-9f1e85f98729', '00000000-0000-4000-8000-000000000006', 'E2E_RT', '2026-01-01', NULL, 'seed kiểm thử', NULL, '2026-12-31 11:22:41.61645+07', NULL, NULL);


















INSERT INTO storage.buckets VALUES
	('anh-ho-so', 'anh-ho-so', NULL, false, false, 2097152, '{image/jpeg,image/png,image/webp}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('minh-chung', 'minh-chung', NULL, false, false, 10485760, '{application/pdf,application/msword,application/vnd.openxmlformats-officedocument.wordprocessingml.document,application/vnd.ms-excel,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,image/jpeg,image/png}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('nvq-tep', 'nvq-tep', NULL, false, false, 10485760, '{application/pdf,application/msword,application/vnd.openxmlformats-officedocument.wordprocessingml.document,application/vnd.ms-excel,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,image/jpeg,image/png}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.canh_bao_id_seq', 1, false);



SELECT pg_catalog.setval('public.dm_lich_su_id_seq', 1, false);



SELECT pg_catalog.setval('public.kl_lich_su_id_seq', 1, false);



SELECT pg_catalog.setval('public.lo_nhap_ma_seq', 1, false);



SELECT pg_catalog.setval('public.minh_chung_lich_su_id_seq', 1, false);



SELECT pg_catalog.setval('public.nhat_ky_ai_id_seq', 1, false);



SELECT pg_catalog.setval('public.nhat_ky_dang_nhap_id_seq', 1, false);



SELECT pg_catalog.setval('public.nhat_ky_he_thong_id_seq', 1, false);



SELECT pg_catalog.setval('public.nhiem_vu_ma_seq', 1, false);



SELECT pg_catalog.setval('public.nvq_lich_su_id_seq', 1, false);



SELECT pg_catalog.setval('public.nvq_nhiem_vu_ma_seq', 1001, false);



SELECT pg_catalog.setval('public.quyen_lich_su_id_seq', 1, false);




