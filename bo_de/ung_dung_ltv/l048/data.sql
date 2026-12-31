-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, categories, inventory_items, openai_usage_log, profiles, realtime.messages, recipe_cache, scan_items, scans, shopping_list_items, storage.buckets, storage.objects, user_recipe_favorites CASCADE;











INSERT INTO public.categories VALUES
	('d5af2753-81ea-49e5-9f41-1bc10068b728', 'Latticini', 'nutrition-outline', 7, 'weight'),
	('99a2eeb9-1eb9-44e8-a956-3f0699d5fb5f', 'Verdura', 'leaf-outline', 5, 'weight'),
	('eb4a240d-d77e-4b6e-814e-83856247ded8', 'Frutta', 'nutrition-outline', 10, 'weight'),
	('5cd098c4-5c97-4836-8bc0-05869bedb22e', 'Carne', 'restaurant-outline', 3, 'weight'),
	('ce6866ae-7202-4110-842f-b308b27f113c', 'Pesce', 'fish-outline', 2, 'weight'),
	('ddb06112-6e9f-434b-b216-4c4de2ec49f4', 'Uova', 'egg-outline', 21, 'count'),
	('f8694dd6-bf8d-4eb6-b019-de65d9abe392', 'Pane e cereali', 'cafe-outline', 5, 'weight'),
	('45a8b375-f254-469b-a1ef-99a24b34d20f', 'Bevande', 'water-outline', 30, 'volume'),
	('22aee374-102e-449c-9e13-c7f86abbaa02', 'Surgelati', 'snow-outline', 90, 'weight'),
	('f99b6c47-3cd3-4ef4-8787-d4ca0a81baab', 'Dispensa', 'archive-outline', 180, 'weight'),
	('388c6ac0-4330-4e0d-b979-7ce1a22bc10c', 'Altro', 'help-circle-outline', NULL, 'count');






























INSERT INTO storage.buckets VALUES
	('fridge-scans', 'fridge-scans', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







