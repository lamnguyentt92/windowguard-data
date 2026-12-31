-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, matches, mvp_picks, predictions, private_league_members, private_leagues, profiles, promotions, realtime.messages, storage.buckets, storage.objects CASCADE;











INSERT INTO public.matches VALUES
	('f0b3474e-0ad4-456e-9ed9-b4dc4a32e143', 'group', 'D', 'Kosovo', 'Albania', 'KOS', 'ALB', '2026-06-15 03:00:00+07', 'Brunswick · NJ', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('14a0b434-b30d-4fd6-ae63-152f40a2dd7d', 'group', 'C', 'France', 'Australia', 'FRA', 'AUS', '2026-06-15 00:00:00+07', 'Seattle', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('17a18666-7d50-4373-982a-1be5be2a0331', 'group', 'B', 'England', 'United States', 'ENG', 'USA', '2026-06-14 21:00:00+07', 'Philadelphia', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('5a93fa0a-0f02-4dce-af52-23af30b45a0b', 'group', 'A', 'Germany', 'Poland', 'GER', 'POL', '2026-06-14 18:00:00+07', 'Toronto', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('3b275d2b-6da7-447f-a5fe-102671c9de1d', 'group', 'E', 'Argentina', 'Mexico', 'ARG', 'MEX', '2026-06-16 01:00:00+07', 'Mexico City', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('3e4cbfb3-0827-48a0-9586-68950838ea9a', 'group', 'F', 'Brazil', 'Serbia', 'BRA', 'SRB', '2026-06-16 04:00:00+07', 'Los Angeles', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('af6bcfee-cebf-4495-bfc0-71a338fdc1c8', 'group', 'G', 'Spain', 'Morocco', 'ESP', 'MAR', '2026-06-15 22:00:00+07', 'Miami', 'scheduled', NULL, NULL, 1, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('63900f21-7491-4362-93ce-e1aa10fd8695', 'round_of_16', NULL, 'Winner Group D', 'Runner-up Group C', NULL, NULL, '2026-07-05 02:00:00+07', 'New York', 'scheduled', NULL, NULL, 2, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('b6210c1d-a836-45da-8212-af2035882ddd', 'quarter_final', NULL, 'TBD', 'TBD', NULL, NULL, '2026-07-12 02:00:00+07', 'Dallas', 'scheduled', NULL, NULL, 2, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false),
	('afeed0d1-d7b8-4d27-a994-3c7bae60b0bb', 'final', NULL, 'TBD', 'TBD', NULL, NULL, '2026-07-20 02:00:00+07', 'MetLife · NJ', 'scheduled', NULL, NULL, 3, NULL, '2026-12-31 11:22:29.419791+07', '2026-12-31 11:22:29.419791+07', false);































