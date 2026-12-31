-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, data_versions, dogs, event_types, events, household_members, households, live_sessions, push_devices, realtime.messages, reminders_sent, stats_settings, storage.buckets, storage.objects, trend_settings, type_settings CASCADE;





INSERT INTO auth.identities VALUES
	('a6010baa-d8fe-4493-8391-8fa69da5ae0f', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', '{"sub": "00000000-0000-4000-8000-000000000001", "email": "dev@local", "email_verified": true, "phone_verified": false}', 'email', NULL, '2026-12-31 11:21:51.15574+07', '2026-12-31 11:21:51.15574+07', NULL);



INSERT INTO auth.users VALUES
	('00000000-0000-4000-8000-000000000001', 'dev@local', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:51.15235+07', '2026-12-31 11:21:51.15235+07', NULL, '2026-12-31 11:21:51.15235+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$gla1YDkV8GmXeWO4KfasWOHja4yiGLOKikbqNQEpahWE5rTxJucYa', NULL, '', NULL, '', NULL, '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.households VALUES
	('00000000-0000-4000-8000-0000000000a1', 'Lokal', '2026-12-31 11:21:51.155955+07');



INSERT INTO public.data_versions VALUES
	('00000000-0000-4000-8000-0000000000a1', 1);



INSERT INTO public.dogs VALUES
	('00000000-0000-4000-8000-0000000000b1', '00000000-0000-4000-8000-0000000000a1', 'Testhund', '2024-01-15', 'Blandras', NULL, '2026-12-31 11:21:51.156434+07');



INSERT INTO public.event_types VALUES
	('nail_trim', 'Kloklippning', 'care', 42, '💅', 40, 'days'),
	('grooming', 'Pälsklippning', 'care', 70, '✂️', 50, 'days'),
	('bath', 'Bad', 'care', 56, '🛁', 60, 'days'),
	('accident', 'Olycka', 'routine', NULL, '⚠️', 30, 'days'),
	('deworming', 'Avmaskning', 'health', NULL, '💊', 70, 'days'),
	('vet', 'Veterinär', 'health', NULL, '🩺', 80, 'days'),
	('weight', 'Vägning', 'health', NULL, '⚖️', 90, 'days'),
	('car_ride', 'Biltur', 'other', NULL, '🚗', 100, 'days'),
	('walk', 'Promenad', 'routine', NULL, '🚶', 10, 'average'),
	('meal', 'Matning', 'routine', NULL, '🍽️', 20, 'average'),
	('away', 'Hundvakt', 'absence', NULL, '🧳', 110, 'days'),
	('alone', 'Ensamtid', 'other', NULL, '🏠', 105, 'days');






INSERT INTO public.household_members VALUES
	('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-000000000001');































