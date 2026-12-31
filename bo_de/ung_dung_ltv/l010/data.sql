-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE announcements, auth.identities, auth.users, banners, brands, categories, commission_settings, coupons, delivery_fees, flash_sale_items, flash_sales, order_events, orders, payment_gateway_settings, product_colors, product_sizes, products, promo_cards, realtime.messages, shop_products, shops, storage.buckets, storage.objects, support_settings, trending_searches, users, wallet_transactions, withdrawal_requests, withdrawal_settings CASCADE;











INSERT INTO public.announcements VALUES
	('6d8adaf4-561f-4b24-8c01-d1c9d27fdb7e', '🚚 Free delivery in Accra on orders over GHS 200 — Use code ACCRA200', true, 0, '2026-12-31 11:21:53.017112+07'),
	('efee7e67-84e5-4323-b5cd-c7aa25704549', '🔥 Flash Sale: Up to 40% off Electronics this weekend only!', true, 1, '2026-12-31 11:21:53.017112+07'),
	('e528e496-8f4e-42ba-9401-f426370fd19a', '💳 Pay with MTN MoMo and get instant cashback on your first order', true, 2, '2026-12-31 11:21:53.017112+07'),
	('5af5db95-4924-4b5d-8cf5-84bf2979e3ca', '🎁 New arrivals every Monday — Follow us to stay updated!', true, 3, '2026-12-31 11:21:53.017112+07');









INSERT INTO public.categories VALUES
	('7bf487a6-c2e9-4083-933c-5752b659010d', 'Electronics', 'electronics', NULL, NULL, 1, '2026-12-31 11:21:53.171993+07', NULL),
	('6de59669-d427-4589-90aa-dc8902bc1b01', 'Fashion', 'fashion', NULL, NULL, 2, '2026-12-31 11:21:53.171993+07', NULL),
	('cc367d60-fa42-4e6f-aeea-e823ca809179', 'Home & Living', 'home-living', NULL, NULL, 3, '2026-12-31 11:21:53.171993+07', NULL),
	('52365a01-e363-40e1-8392-bf1335fb3b40', 'Health & Beauty', 'health-beauty', NULL, NULL, 4, '2026-12-31 11:21:53.171993+07', NULL),
	('5d87b19f-7e42-41ca-b0cc-bbcd0cae03e6', 'Food & Groceries', 'food-groceries', NULL, NULL, 5, '2026-12-31 11:21:53.171993+07', NULL),
	('3810ae3a-fca1-4228-acd3-dc6755c0ee8f', 'Sports & Outdoors', 'sports-outdoors', NULL, NULL, 6, '2026-12-31 11:21:53.171993+07', NULL),
	('4281a74d-67b1-4d0b-9588-bb6249e092e8', 'Baby & Kids', 'baby-kids', NULL, NULL, 7, '2026-12-31 11:21:53.171993+07', NULL),
	('ac1c0681-4686-4ce0-aa6d-959c9bd13b52', 'Phones & Tablets', 'phones-tablets', NULL, NULL, 8, '2026-12-31 11:21:53.171993+07', NULL),
	('1ffe8c02-0f4c-4cb6-a8d5-eb99068dab05', 'TVs & Audio', 'tvs-audio', '7bf487a6-c2e9-4083-933c-5752b659010d', NULL, 1, '2026-12-31 11:21:53.17247+07', NULL),
	('a15c0c6d-9de6-4e6e-9bc0-93e53d10d199', 'Laptops', 'laptops', '7bf487a6-c2e9-4083-933c-5752b659010d', NULL, 2, '2026-12-31 11:21:53.17247+07', NULL),
	('ece73c55-4902-4a08-98c9-c285701fcf2c', 'Accessories', 'electronics-accessories', '7bf487a6-c2e9-4083-933c-5752b659010d', NULL, 3, '2026-12-31 11:21:53.17247+07', NULL),
	('e7f51e17-f4b2-4cb9-9dcf-9229231cb557', 'Men''s Clothing', 'mens-clothing', '6de59669-d427-4589-90aa-dc8902bc1b01', NULL, 1, '2026-12-31 11:21:53.172857+07', NULL),
	('50fbd181-4a03-4187-966b-9e9d613d3006', 'Women''s Clothing', 'womens-clothing', '6de59669-d427-4589-90aa-dc8902bc1b01', NULL, 2, '2026-12-31 11:21:53.172857+07', NULL),
	('14be9537-16cc-4df9-88dc-aace339f6354', 'Shoes', 'shoes', '6de59669-d427-4589-90aa-dc8902bc1b01', NULL, 3, '2026-12-31 11:21:53.172857+07', NULL),
	('963ecf87-f614-4b91-bb70-2eda9bf099a7', 'Bags', 'bags', '6de59669-d427-4589-90aa-dc8902bc1b01', NULL, 4, '2026-12-31 11:21:53.172857+07', NULL),
	('4c5689ab-7188-4f24-ad09-59fe55f4f70e', 'Smartphones', 'smartphones', 'ac1c0681-4686-4ce0-aa6d-959c9bd13b52', NULL, 1, '2026-12-31 11:21:53.173097+07', NULL),
	('48375d01-130d-4092-8242-91da748c9bb7', 'Tablets', 'tablets', 'ac1c0681-4686-4ce0-aa6d-959c9bd13b52', NULL, 2, '2026-12-31 11:21:53.173097+07', NULL),
	('ea2584e8-dc43-4194-aaf6-b457572650b2', 'Phone Cases', 'phone-cases', 'ac1c0681-4686-4ce0-aa6d-959c9bd13b52', NULL, 3, '2026-12-31 11:21:53.173097+07', NULL);



INSERT INTO public.commission_settings VALUES
	(true, 10.00, '2026-12-31 11:21:53.156538+07');






INSERT INTO public.delivery_fees VALUES
	('Greater Accra', 15.00, true, '2026-12-31 11:21:53.011118+07'),
	('Ashanti', 25.00, true, '2026-12-31 11:21:53.011118+07'),
	('Western', 30.00, true, '2026-12-31 11:21:53.011118+07'),
	('Eastern', 25.00, true, '2026-12-31 11:21:53.011118+07'),
	('Central', 25.00, true, '2026-12-31 11:21:53.011118+07'),
	('Volta', 30.00, true, '2026-12-31 11:21:53.011118+07'),
	('Northern', 45.00, true, '2026-12-31 11:21:53.011118+07'),
	('Upper East', 50.00, true, '2026-12-31 11:21:53.011118+07'),
	('Upper West', 50.00, true, '2026-12-31 11:21:53.011118+07'),
	('Brong-Ahafo', 35.00, true, '2026-12-31 11:21:53.011118+07'),
	('Oti', 40.00, true, '2026-12-31 11:21:53.011118+07'),
	('Bono East', 40.00, true, '2026-12-31 11:21:53.011118+07'),
	('Ahafo', 40.00, true, '2026-12-31 11:21:53.011118+07'),
	('Savannah', 50.00, true, '2026-12-31 11:21:53.011118+07'),
	('North East', 50.00, true, '2026-12-31 11:21:53.011118+07'),
	('Western North', 40.00, true, '2026-12-31 11:21:53.011118+07');





















INSERT INTO public.payment_gateway_settings VALUES
	(true, true, false, '2026-12-31 11:21:53.123905+07');






INSERT INTO public.product_sizes VALUES
	('6bb4fbf6-f057-4164-93ac-ddfc51b82722', 'XS', 1, true, '2026-12-31 11:21:53.089273+07'),
	('1c6af837-0f12-4342-b0de-4941dd339022', 'S', 2, true, '2026-12-31 11:21:53.089273+07'),
	('83cd212d-18ce-42ad-8896-9570e8dba4ba', 'M', 3, true, '2026-12-31 11:21:53.089273+07'),
	('ccdf1532-09de-4ed2-8e7e-a0aabe8839bc', 'L', 4, true, '2026-12-31 11:21:53.089273+07'),
	('29b1de0d-4310-42d6-8584-3fa6ceb1077b', 'XL', 5, true, '2026-12-31 11:21:53.089273+07'),
	('8e4b3fa1-9ed0-42d8-96b6-f90f944568c5', 'XXL', 6, true, '2026-12-31 11:21:53.089273+07'),
	('8bafc4cd-bdb3-4405-b85a-2ef14c5743f8', 'XXXL', 7, true, '2026-12-31 11:21:53.089273+07'),
	('7a40d4db-017c-4b16-9810-3c2fc2c3a424', '36', 10, true, '2026-12-31 11:21:53.089273+07'),
	('2bcd8a66-95a7-4e25-8f45-30024cb6f83a', '37', 11, true, '2026-12-31 11:21:53.089273+07'),
	('9573b2a6-7129-4a83-833e-1341c5283e66', '38', 12, true, '2026-12-31 11:21:53.089273+07'),
	('ee639f9d-87bf-4143-a88e-b34cff4a2d58', '39', 13, true, '2026-12-31 11:21:53.089273+07'),
	('93c4b168-eb24-4a56-930a-fdb64af4f14e', '40', 14, true, '2026-12-31 11:21:53.089273+07'),
	('e56a686d-24e2-4bc5-b76f-894ffc5abe09', '41', 15, true, '2026-12-31 11:21:53.089273+07'),
	('bfae8b4b-a697-4712-99c4-8703c160a46a', '42', 16, true, '2026-12-31 11:21:53.089273+07'),
	('e90e159d-78b6-45ce-b46e-70d62941a3a5', '43', 17, true, '2026-12-31 11:21:53.089273+07'),
	('8596850c-aed5-427c-b5d9-25055e62cf98', '44', 18, true, '2026-12-31 11:21:53.089273+07'),
	('b2f3f63c-f8d2-4b29-8f1b-58864d72c8a2', '45', 19, true, '2026-12-31 11:21:53.089273+07');



INSERT INTO public.promo_cards VALUES
	('9ffb846d-2607-410c-bdb5-947e415c6164', 'Free Delivery in Accra', 'On all orders over GHS 200. Use the code below at checkout.', 'Limited Time Offer', 'Shop Now', '/products', 'amber', NULL, 0, true, '2026-12-31 11:21:53.079654+07');






INSERT INTO public.support_settings VALUES
	(true, '', '', '', '2026-12-31 11:21:53.166002+07');















INSERT INTO public.withdrawal_settings VALUES
	(true, 50.00, '2026-12-31 11:21:53.114744+07');






INSERT INTO storage.buckets VALUES
	('product-videos', 'product-videos', NULL, true, false, 52428800, '{video/mp4,video/webm,video/quicktime}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







