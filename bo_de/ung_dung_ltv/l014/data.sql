-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE admins, auth.identities, auth.users, categories, menu_items, order_items, orders, payment_methods, realtime.messages, settings, storage.buckets, storage.objects CASCADE;














INSERT INTO public.categories VALUES
	('c0000000-0000-4000-8000-000000000001', 'Meals', 1, true, '2026-12-31 11:22:01.26077+07'),
	('c0000000-0000-4000-8000-000000000002', 'Snacks', 2, true, '2026-12-31 11:22:01.26077+07'),
	('c0000000-0000-4000-8000-000000000003', 'Drinks', 3, true, '2026-12-31 11:22:01.26077+07');



INSERT INTO public.menu_items VALUES
	('10000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'Chicken Adobo Rice', 'Soy-vinegar braised chicken with garlic rice', 149.00, '🍛', NULL, true, 1, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000001', 'Pork Sisig', 'Sizzling chopped pork with onion and calamansi', 169.00, '🥘', NULL, true, 2, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000001', 'Beef Tapa Silog', 'Cured beef tapa, garlic rice and fried egg', 159.00, '🥩', NULL, true, 3, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000001', 'Pancit Canton', 'Stir-fried noodles with vegetables', 129.00, '🍜', NULL, true, 4, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000002', 'Cheese Fries', 'Crispy fries with cheese sauce', 89.00, '🍟', NULL, true, 5, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000002', 'Chicken Wings', 'Six pieces with garlic parmesan glaze', 159.00, '🍗', NULL, true, 6, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000007', 'c0000000-0000-4000-8000-000000000002', 'Lumpiang Shanghai', 'Ten crispy pork rolls with sweet chili dip', 99.00, '🥟', NULL, true, 7, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000008', 'c0000000-0000-4000-8000-000000000002', 'Turon', 'Banana and jackfruit in a caramelized wrapper', 59.00, '🍌', NULL, false, 8, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000009', 'c0000000-0000-4000-8000-000000000003', 'Iced Tea', 'House-brewed and lightly sweet', 49.00, '🥤', NULL, true, 9, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000010', 'c0000000-0000-4000-8000-000000000003', 'Calamansi Juice', 'Fresh-squeezed calamansi', 59.00, '🍋', NULL, true, 10, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000011', 'c0000000-0000-4000-8000-000000000003', 'Iced Coffee', 'Cold brew with milk', 89.00, '☕', NULL, true, 11, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07'),
	('10000000-0000-4000-8000-000000000012', 'c0000000-0000-4000-8000-000000000003', 'Bottled Water', '500 ml', 25.00, '💧', NULL, true, 12, '2026-12-31 11:22:01.261133+07', '2026-12-31 11:22:01.261133+07');



INSERT INTO public.payment_methods VALUES
	('gcash', 'GCash', 'Your restaurant name', '09XXXXXXXXX', '', 'Send the exact amount, then save your reference number below so we can confirm your payment.', true, 1, '2026-12-31 11:22:01.251441+07'),
	('maya', 'Maya', 'Your restaurant name', '09XXXXXXXXX', '', 'Send the exact amount, then save your reference number below so we can confirm your payment.', true, 2, '2026-12-31 11:22:01.251441+07'),
	('bank_transfer', 'Bank transfer', 'Your restaurant name', 'XXXX XXXX XXXX', 'Your bank', 'Transfer the exact amount, then save your reference number below so we can confirm your payment.', true, 3, '2026-12-31 11:22:01.251441+07');









INSERT INTO public.settings VALUES
	('restaurant_name', 'Sample Kitchen', '2026-12-31 11:22:01.261762+07'),
	('site_url', '', '2026-12-31 11:22:01.261762+07');






INSERT INTO storage.buckets VALUES
	('menu-images', 'menu-images', NULL, true, false, 2097152, '{image/jpeg,image/png,image/webp}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.orders_order_number_seq', 1001, false);




