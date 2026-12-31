-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, email_verification_tokens, form_drafts, order_items, order_status_history, orders, password_reset_tokens, product_media, product_requests, product_variants, products, profiles, realtime.messages, storage.buckets, storage.objects, store_settings, stores, user_credentials CASCADE;

















INSERT INTO public.stores VALUES
	('hairlukgud', 'Hair Luk Gud GH', 'hairlukgud.com', '2026-12-31 11:22:49.828769+07'),
	('hairfordays', 'Hair For Days', 'hairfordays.store', '2026-12-31 11:22:49.828769+07'),
	('aseesthreads', 'Asse''s Threads', 'aseesthreads.store', '2026-12-31 11:22:49.828769+07'),
	('amalshades', 'Amal-shades', 'amalshades.store', '2026-12-31 11:22:49.828769+07');






























INSERT INTO public.store_settings VALUES
	('1a324501-bb2e-40ca-a060-b7ff6ab21ac4', 'hairlukgud', '{"bypass_payment": true, "online_payments_enabled": false}'),
	('bd306f65-d126-457d-bae8-efd82f172a57', 'hairfordays', '{"bypass_payment": true, "online_payments_enabled": false}'),
	('eb7cd5a1-40af-4bad-be3a-f3ad02d2ae60', 'aseesthreads', '{"bypass_payment": true, "online_payments_enabled": false}'),
	('4ee63d42-84db-4a48-b5fe-5edc15329e24', 'amalshades', '{"bypass_payment": true, "online_payments_enabled": false}');









INSERT INTO storage.buckets VALUES
	('products', 'products', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







