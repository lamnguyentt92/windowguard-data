-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE app_errors, app_secrets, app_setup, applied_ops, audit_log, auth.identities, auth.users, bills, bookings, bundle_plans, bundle_uses, cash_days, cash_outs, customer_aliases, customer_bundles, customers, event_signups, events, fee_checks, happy_hours, keepalive, lookup_attempts, menu_categories, menu_items, order_items, orders, payments, places, push_subscriptions, push_watches, realtime.messages, room_mode_prices, room_modes, room_sessions, session_segments, settings, staff_calls, staff_profiles, stock_moves, storage.buckets, storage.objects CASCADE;














INSERT INTO public.app_secrets VALUES
	(1, NULL, 'https://www.dotcowork.space/api/push');



INSERT INTO public.app_setup VALUES
	(1, NULL, NULL);












INSERT INTO public.places VALUES
	('639853b7-7804-49c6-87c9-caff6ab7b559', 'room', 'أوضة ١', 'Room 1', 1, true, 'e34a4d4b7131', '2026-12-31 11:21:53.901514+07', NULL),
	('e45ce2a1-3af2-4ea3-afcf-741afd285e24', 'room', 'أوضة ٢', 'Room 2', 2, true, '3a378735ab6d', '2026-12-31 11:21:53.901514+07', NULL),
	('17f1d2a1-9f7a-4f8e-8941-11d9c2e3b48d', 'room', 'أوضة ٣', 'Room 3', 3, true, '02c28f565f54', '2026-12-31 11:21:53.901514+07', NULL),
	('0b06ea57-9206-4d91-87f1-6fc7109279f3', 'table', 'ترابيزة ١', 'Table 1', 1, true, '928925722779', '2026-12-31 11:21:53.901514+07', NULL),
	('3a2214f9-2353-4616-a00f-911e629996ed', 'table', 'ترابيزة ٢', 'Table 2', 2, true, '6ad5dd6d8987', '2026-12-31 11:21:53.901514+07', NULL),
	('f12488db-e5c7-4c98-9c29-50f42833f236', 'table', 'ترابيزة ٣', 'Table 3', 3, true, 'ab0b5a2f12bc', '2026-12-31 11:21:53.901514+07', NULL),
	('a75ee055-b870-4e67-8aed-889594a19afd', 'table', 'ترابيزة ٤', 'Table 4', 4, true, '8be1f8360577', '2026-12-31 11:21:53.901514+07', NULL),
	('d1a72c9d-50d6-441f-b6de-5dfe03bcc896', 'table', 'ترابيزة ٥', 'Table 5', 5, true, 'd8dc3d5d6d92', '2026-12-31 11:21:53.901514+07', NULL),
	('d8307fbc-93d3-4c96-a023-f41bb7af3efe', 'table', 'ترابيزة ٦', 'Table 6', 6, true, '6bd1cc1da881', '2026-12-31 11:21:53.901514+07', NULL);



INSERT INTO public.room_modes VALUES
	('d0327b90-dd14-4b72-89c3-6178feefd2c3', 'بلايستيشن فردي', 'PlayStation single', 120.00, 1, true, 'room'),
	('882077da-418e-422c-a9b9-cef2aa0c491a', 'بلايستيشن مالتي', 'PlayStation multiplayer', 150.00, 2, true, 'room'),
	('4f2de7aa-d078-461d-bbdb-1cb73a1d6944', 'اجتماع / محاضرة', 'Meeting / lecture', 120.00, 3, true, 'room');















INSERT INTO public.menu_categories VALUES
	('79551b4c-fb46-4660-817f-469ede3cea26', 'مشروبات سخنة', 'Hot drinks', 1, true),
	('93628426-c8be-4286-aa68-6377806e82c8', 'مشروبات ساقعة', 'Cold drinks', 2, true),
	('c3f98e14-9153-447f-8736-579ae86eaea2', 'سناكس', 'Snacks', 3, true),
	('295085b9-f5bb-4da4-84a6-11dbee8c9a46', 'حلويات', 'Desserts', 4, true);



INSERT INTO public.menu_items VALUES
	('f093211e-f058-4dac-af13-af63f3430e72', '79551b4c-fb46-4660-817f-469ede3cea26', 'شاي', 'Tea', 'شاي كوباية', 'Classic black tea', 20.00, NULL, '[{"id": "sugar", "choices": [{"id": "none", "name_ar": "من غير سكر", "name_en": "No sugar"}, {"id": "light", "name_ar": "سكر خفيف", "name_en": "Light"}, {"id": "medium", "name_ar": "مظبوط", "name_en": "Medium"}, {"id": "sweet", "name_ar": "زيادة", "name_en": "Sweet"}], "name_ar": "السكر", "name_en": "Sugar"}]', true, true, 1, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('74ea26b3-fe55-4061-846a-510a2afe154b', '79551b4c-fb46-4660-817f-469ede3cea26', 'قهوة تركي', 'Turkish coffee', '', '', 35.00, NULL, '[{"id": "sugar", "choices": [{"id": "none", "name_ar": "سادة", "name_en": "Plain"}, {"id": "light", "name_ar": "على الريحة", "name_en": "Light"}, {"id": "medium", "name_ar": "مظبوط", "name_en": "Medium"}, {"id": "sweet", "name_ar": "زيادة", "name_en": "Sweet"}], "name_ar": "السكر", "name_en": "Sugar"}]', true, true, 2, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('226d8020-466f-46e9-bc90-4e6b05e2cfd7', '79551b4c-fb46-4660-817f-469ede3cea26', 'إسبريسو', 'Espresso', '', '', 40.00, NULL, '[]', true, true, 3, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('ba13a905-cca4-4328-9a96-8f1c3aa566dc', '79551b4c-fb46-4660-817f-469ede3cea26', 'كابتشينو', 'Cappuccino', '', '', 60.00, NULL, '[{"id": "milk", "choices": [{"id": "full", "name_ar": "كامل الدسم", "name_en": "Full fat"}, {"id": "skim", "name_ar": "خالي الدسم", "name_en": "Skimmed"}, {"id": "oat", "name_ar": "شوفان", "name_en": "Oat"}], "name_ar": "اللبن", "name_en": "Milk"}]', true, true, 4, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('b88d5ab8-fe1c-4eb0-a3b9-277d41118558', '79551b4c-fb46-4660-817f-469ede3cea26', 'لاتيه', 'Latte', '', '', 65.00, NULL, '[{"id": "milk", "choices": [{"id": "full", "name_ar": "كامل الدسم", "name_en": "Full fat"}, {"id": "skim", "name_ar": "خالي الدسم", "name_en": "Skimmed"}, {"id": "oat", "name_ar": "شوفان", "name_en": "Oat"}], "name_ar": "اللبن", "name_en": "Milk"}]', true, true, 5, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('0439da67-ab61-4eb2-9ab7-b52c46c609a3', '79551b4c-fb46-4660-817f-469ede3cea26', 'هوت شوكليت', 'Hot chocolate', '', '', 60.00, NULL, '[]', true, true, 6, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('5db647fd-6e1f-4afd-9f92-c4b4049cccef', '93628426-c8be-4286-aa68-6377806e82c8', 'آيس لاتيه', 'Iced latte', '', '', 70.00, NULL, '[]', true, true, 1, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('d5c1eaf3-d6f7-4f57-a208-dcdd05349dcc', '93628426-c8be-4286-aa68-6377806e82c8', 'سبانيش لاتيه مثلج', 'Iced Spanish latte', '', '', 75.00, NULL, '[]', true, true, 2, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('388b2be3-b974-45df-8768-0bcd89cf07ba', '93628426-c8be-4286-aa68-6377806e82c8', 'ليمون نعناع', 'Lemon mint', '', '', 45.00, NULL, '[]', true, true, 3, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('e4ea3bc6-cbdc-440d-8a3d-ca9c59d00ce1', '93628426-c8be-4286-aa68-6377806e82c8', 'مياه معدنية', 'Water', '', '', 15.00, NULL, '[]', true, true, 4, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('6b2d1b5e-ed88-4652-9780-553e67addef4', '93628426-c8be-4286-aa68-6377806e82c8', 'كانز', 'Soft drink', '', '', 30.00, NULL, '[]', true, true, 5, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('cc865ead-83c3-457a-8af8-b524b31bcc07', 'c3f98e14-9153-447f-8736-579ae86eaea2', 'كرواسون زبدة', 'Butter croissant', '', '', 45.00, NULL, '[]', true, true, 1, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('f12ebf1e-4a6d-433d-9eac-6997c7cf65a2', 'c3f98e14-9153-447f-8736-579ae86eaea2', 'ساندوتش جبنة رومي', 'Roumi cheese sandwich', '', '', 55.00, NULL, '[]', true, true, 2, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('9ce52a60-45dd-4548-b397-35b1a65b5308', 'c3f98e14-9153-447f-8736-579ae86eaea2', 'شيبسي', 'Chips', '', '', 20.00, NULL, '[]', true, true, 3, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('f29eb4ff-ac6c-4f8a-85a0-933cf1d745c7', '295085b9-f5bb-4da4-84a6-11dbee8c9a46', 'براوني', 'Brownie', '', '', 50.00, NULL, '[]', true, true, 1, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false),
	('b877f9b0-aa9d-4944-b6b8-4fa61b786d14', '295085b9-f5bb-4da4-84a6-11dbee8c9a46', 'تشيز كيك', 'Cheesecake', '', '', 70.00, NULL, '[]', true, true, 2, '2026-12-31 11:21:53.901802+07', false, 0.00, 0.00, false);

























































INSERT INTO public.settings VALUES
	(1, 'dot', '', '', 'نورتونا! مستنيينكم تاني', 'Thanks for coming. See you soon!', 60, 15, 10, 5, 15, 20.00, 50.00, '2026-12-31 11:21:53.793518+07', '', 0, 60, '', '', '');















INSERT INTO storage.buckets VALUES
	('menu', 'menu', NULL, true, false, 3145728, '{image/jpeg,image/png,image/webp}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.app_errors_id_seq', 1, false);



SELECT pg_catalog.setval('public.audit_log_id_seq', 1, false);



SELECT pg_catalog.setval('public.keepalive_id_seq', 1, false);



SELECT pg_catalog.setval('public.lookup_attempts_id_seq', 1, false);



SELECT pg_catalog.setval('public.push_watches_id_seq', 1, false);



SELECT pg_catalog.setval('public.stock_moves_id_seq', 1, false);




