-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, coach_client_links, exercise_notes, exercises, gyms, plan_assignments, plan_day_exercises, plan_days, plan_stars, plans, profile_stars, profiles, realtime.messages, sets, storage.buckets, storage.objects, workout_exercises, workout_sessions CASCADE;

















INSERT INTO public.exercises VALUES
	('6b8c35b5-6d1a-4ef6-863c-4da75bb0081d', 'Cable Crunch', 'core', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('f25f224e-56e9-4989-af11-538c94eb148b', 'Goblet Squat', 'quads', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('898345d5-725b-4226-bdf6-bb327fb59883', 'Assault Bike', 'cardio', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('8dfe0d37-9fa0-45b3-84b0-082ed484f3a4', 'Inverted Row', 'back', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('05dcf020-ae6a-4ce4-ba75-81f671f2b516', 'Chest Press Machine', 'chest', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('e9c11b42-b695-4b0b-b6f3-5d7742468c49', 'Lying Leg Curl', 'hamstrings', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('a2e6a0d7-e174-45ed-9731-24ea760cfb2c', 'Walking Lunge', 'quads', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('1ccfd74b-a597-4d18-b7ad-ea150a93a1b6', 'Front Squat', 'quads', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('8e37f1b8-28c7-4873-8a5b-7978d082afd2', 'Step-Up', 'quads', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('c1753257-544c-49d4-b215-1d111f880899', 'Pendlay Row', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('65b69e76-185e-4b22-b6fc-39cd69c6bce8', 'Thruster', 'full_body', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('47d518d3-252f-4b57-a0e0-5c3d71c11875', 'Cable Curl', 'biceps', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('b7cc59cb-a8e4-4d0b-a5e9-5a4a9b29b24b', 'Good Morning', 'hamstrings', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('6dfb0d1f-a470-47f3-9094-a3ff2fbd12cb', 'Dip', 'chest', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('75a0b9d7-a6cd-4c07-9479-6e6083aa6d2e', 'Rowing Machine', 'cardio', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('721f5bef-a9ea-449f-8b7f-f1310ec54ea7', 'Russian Twist', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('dde70aa7-d0ee-4cf9-a981-9484d2cdb191', 'Deadlift', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('eafe86b1-3714-4a71-8f94-ed49c0c405f9', 'Treadmill Run', 'cardio', 'other', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('564ff66c-c50e-448a-bc9b-e6c5b8997adb', 'Hack Squat', 'quads', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('c63eab16-c715-420f-82ee-c401145a84d8', 'Lateral Raise', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('facd67dd-fb3e-4cbc-b09c-001b7168c117', 'Reverse Wrist Curl', 'forearms', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('6e0151f1-4354-45e6-8e7c-7c77cdbed454', 'Stiff-Leg Deadlift', 'hamstrings', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('6c939ab4-491d-43f8-a4be-5d3722fd135f', 'Bulgarian Split Squat', 'quads', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('4787c204-5c14-426d-a5ce-860df96ad7f8', 'Rear Delt Fly', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('fe8c59c9-9c33-4920-aebb-01f2a16d5fb8', 'Shrug', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('aafd46fb-3e69-4c16-9f5b-3a2de7c38e68', 'Preacher Curl', 'biceps', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('4f51ec64-ecdf-491a-8efa-f0455d289ba4', 'Seated Leg Curl', 'hamstrings', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('ea4d6e20-53d9-4f30-aa2c-a555ac45bbc3', 'Weighted Sit-Up', 'core', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('ffb61a4a-65ac-4190-923f-a1579b43d4cf', 'Hanging Leg Raise', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('41f5f17f-85ad-4cbc-a91e-956c536bfdd2', 'Dumbbell Curl', 'biceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('7c0a98c9-fd1c-405e-8c5d-499a69fc54af', 'Pec Deck', 'chest', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('5ebaa056-1716-4770-8267-a8cc08b6cd57', 'Stair Climber', 'cardio', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('be28339f-7eb5-41fb-a054-c92a6cab2acf', 'Plank', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('cb05a54a-fd93-46f1-b6cc-0535a83a0264', 'Glute Bridge', 'glutes', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('f888f175-372c-4dde-ab27-621a4e9a3605', 'Snatch', 'full_body', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('be2eccdd-0037-44f5-917a-a785a45bb208', 'Overhead Press', 'shoulders', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('0d2a932e-efb4-45f2-977e-f64254be2392', 'Ab Wheel Rollout', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('743e494e-da81-46e6-b9ef-62d254098217', 'Concentration Curl', 'biceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('7cafe4a4-03e5-40f5-94aa-b20be3ffe333', 'Hammer Curl', 'biceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('1545476a-e297-40e3-adf8-084018c5a10b', 'Barbell Bench Press', 'chest', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('8e4c64c4-5c2e-4fa4-a67a-4acf60fe8230', 'Barbell Row', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('cc93ee48-18fd-4249-9ad8-af38ffa22e92', 'Seated Cable Row', 'back', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('d0c0f430-e84d-4276-955a-49e6d30da5f4', 'Straight-Arm Pulldown', 'back', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('de8bf57a-9f13-45b1-8f2c-6c46776ff7bd', 'Cable Fly', 'chest', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('b04dc372-77e3-4d85-8339-d108bb1c78fb', 'Sit-Up', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('d786cdf9-52f2-44a4-ad9a-e534e1529260', 'Incline Barbell Bench Press', 'chest', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('a226d542-df00-4c92-83dc-ad351b490427', 'Arnold Press', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('c591226b-87fd-4b16-8f52-7d1cbfc45a4e', 'Decline Barbell Bench Press', 'chest', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('36039409-6550-46ed-93b9-d2635238594e', 'Hip Thrust', 'glutes', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('1b6ea86e-8e82-4d19-a5bd-dee90e4f1ad9', 'Seated Calf Raise', 'calves', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('1545a904-0f10-4675-a249-dbb94dd90695', 'Sumo Deadlift', 'glutes', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('1ee07753-00ac-413f-a918-0800f66795c4', 'Calf Press on Leg Press', 'calves', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('681f0bcb-d2dd-4c68-a680-b61e545714e6', 'Upright Row', 'shoulders', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('0e1d515a-9345-4798-82d6-e1232b380be3', 'Overhead Triceps Extension', 'triceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('afa2e87c-8f17-4184-b508-df1137a3edf1', 'Jump Rope', 'cardio', 'other', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('022e9c9c-7626-4fc9-a52c-c82b57947e6b', 'Bench Dip', 'triceps', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('17dac9ba-0881-49f0-a410-5439aad15728', 'Cable Lateral Raise', 'shoulders', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('40c87fdc-635f-40d1-a9c6-9ca2278cd0a1', 'Romanian Deadlift', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('d8244049-bd2d-432a-9748-bd8221675173', 'Nordic Curl', 'hamstrings', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('adca8205-b995-4e34-9326-2a9dd634f7b7', 'Lat Pulldown', 'back', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('2b56ddc8-2e80-436a-9e93-fe3ca7798d5b', 'Face Pull', 'shoulders', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('f512aa7c-dc63-4af6-8ccf-2646d6fe47cc', 'Dumbbell Row', 'back', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('dd06dd2d-8b82-4905-87de-fd943673350a', 'Leg Press', 'quads', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('b0ed8ca1-5655-4223-8c33-b7f33f9ee33d', 'Seated Dumbbell Shoulder Press', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('911a53b4-cc12-4d97-8467-97a31a1aff98', 'Incline Dumbbell Bench Press', 'chest', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('bcae2c04-e9b2-4d1b-80cf-8348958a322c', 'Side Plank', 'core', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('90df4826-dff4-4549-9385-22ea59f0b9fa', 'Kettlebell Swing', 'full_body', 'kettlebell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('ed9f1be0-45ec-4461-955f-abf349bf2904', 'EZ-Bar Curl', 'biceps', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('54191528-0e74-4721-b071-785f162cbde2', 'Triceps Pushdown', 'triceps', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('cbac73f6-3073-4981-9949-3b96f97fd3f2', 'Shoulder Press Machine', 'shoulders', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('7c77e139-51ea-493e-82b4-287d631f6d54', 'Clean and Jerk', 'full_body', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('639e5692-6e7f-43a9-af5f-031bf18c93b7', 'Triceps Kickback', 'triceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('3ed8745c-dcf3-496e-8040-b6ddec41b6f0', 'Incline Dumbbell Curl', 'biceps', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('23eb6a7c-62a0-4ba0-b763-7961b2e50847', 'Back Squat', 'quads', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('99970a8a-9125-4f3c-917c-4d08f4ca2bd7', 'Dumbbell Bench Press', 'chest', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('3fb70d31-2919-4569-8773-5e13c2060c00', 'Pull-Up', 'back', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('c7705703-2d96-48e0-a3b7-1faf327456ee', 'Dumbbell Fly', 'chest', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('e0ced57f-799e-4a3b-8fa9-1006c41026af', 'Leg Extension', 'quads', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('7b94d8f4-a47b-4c8b-91a3-7664ef2250f8', 'Farmer''s Carry', 'forearms', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('a79539b4-5693-4548-9738-5b2e67d0f830', 'Skull Crusher', 'triceps', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('d35c2472-085a-4401-80d7-450504e7950d', 'Chin-Up', 'back', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('3d49aa66-528b-4f4f-a29f-38f0506bbcee', 'Cable Kickback', 'glutes', 'cable', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('a0da2e02-e0cf-4b0a-ad6c-b177167e15aa', 'Wrist Curl', 'forearms', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('60074a7f-7ea7-485a-b3fd-3a9c7b6b5c5b', 'T-Bar Row', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('3ba1a274-3c1e-43b6-9e23-3241faa62e4a', 'Push-Up', 'chest', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('64229515-b07f-49b0-a0b6-8dbebe354e2e', 'Front Raise', 'shoulders', 'dumbbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('c5ca8eb4-a597-46d3-b6b6-4f48020448af', 'Barbell Curl', 'biceps', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('69fa6365-b5de-4e3c-a700-eb84690cd44c', 'Rack Pull', 'back', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('2ccb4507-3c91-4e50-b425-799f228b5936', 'Burpee', 'full_body', 'bodyweight', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('a78191da-befe-4d56-a9b6-72b1466d8315', 'Standing Calf Raise', 'calves', 'machine', NULL, '2026-12-31 11:22:53.257305+07', NULL),
	('bc8f7b9b-a271-44cf-8875-7e7d2f2a6c29', 'Close-Grip Bench Press', 'triceps', 'barbell', NULL, '2026-12-31 11:22:53.257305+07', NULL);







































INSERT INTO storage.buckets VALUES
	('avatars', 'avatars', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







