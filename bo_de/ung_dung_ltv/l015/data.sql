-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE achievement_groups, achievement_tiers, admin_users, ai_generation_log, ai_whitelisted_users, analytics_events, auth.identities, auth.users, benchmark_circuits, block_exercises, block_runs, cycles, embedded_agent_threads, exercise_alternatives, exercise_blocks, exercise_content_feedback, exercises, personal_access_tokens, program_templates, programs, realtime.messages, session_deviation_events, sessions, set_logs, storage.buckets, storage.objects, template_days, template_exercises, transactional_email_log, user_achievements, user_email_preferences, user_profiles, workout_days, workout_exercises CASCADE;











INSERT INTO public.achievement_groups VALUES
	('83c67266-b602-425e-8a6c-65bc40dc2010', 'consistency_streak', 'Régularité', 'Consistency', 'Nombre total de séances terminées', 'Total finished workout sessions', 'session_count', 1),
	('0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 'volume_king', 'Volume', 'Volume', 'Volume total soulevé (kg)', 'Total volume lifted (kg)', 'total_volume_kg', 2),
	('d6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 'record_hunter', 'Records', 'Records', 'Nombre de records personnels battus', 'Personal records broken', 'pr_count', 4),
	('23c3866c-022e-4bff-a5ae-6b1d4d471421', 'exercise_variety', 'Variété', 'Variety', 'Nombre d''exercices distincts utilisés', 'Distinct exercises used', 'unique_exercises', 5),
	('f64f9710-ea90-4421-9320-c2ed81c64892', 'rhythm_master', 'Rythme', 'Rhythm', 'Semaines calendaires avec 3+ séances', 'Calendar weeks with 3+ sessions', 'active_weeks', 3),
	('a639ed74-c31f-4adb-8788-c0d725078046', 'quick_sessions', 'Quick & Dirty', 'Quick & Dirty', 'Séances rapides (sans programme)', 'Quick sessions (no program)', 'quick_sessions', 6),
	('8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 'leg_day', 'Leg Day', 'Leg Day', 'Séries ciblant les jambes (5 groupes)', 'Sets targeting leg muscles (5 groups)', 'leg_day', 7),
	('b0bd6725-cf9c-4be9-8d11-01d781b50917', 'streak_king', 'Streak King', 'Streak King', 'Plus longue série de semaines consécutives', 'Longest streak of consecutive weeks', 'streak_king', 8),
	('ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 'marathoner', 'Le Marathonien', 'The Marathoner', 'Séances avec un volume total ≥ 5 000 kg', 'Sessions with total volume ≥ 5,000 kg', 'marathoner', 9),
	('b98b75fb-24ca-43f7-8861-1e1fc225145c', 'pr_streak', 'Série de Records', 'PR Streak', 'Plus longue série de séances avec au moins 1 PR', 'Longest streak of sessions with at least 1 PR', 'pr_streak', 10),
	('73e94140-bf11-4d9a-97c3-35be5a8d72e6', 'early_bird', 'Early Bird', 'Early Bird', 'Séances terminées avant 8h', 'Sessions finished before 8 AM', 'early_bird', 11),
	('8b59339b-d412-46a1-9ed1-769084ff74e5', 'circuit_runner', 'Circuit runner', 'Circuit Runner', 'Runs de circuits GymLogic (1+ tour)', 'GymLogic circuit runs (1+ round)', 'circuit_runner', 12),
	('c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 'spidey', 'L''Araignée', 'Spidey', 'Meilleur score Cindy en tours', 'Best Cindy score in rounds', 'spidey', 13),
	('4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 'olympians', 'Au sommet de l''Olympe', 'Olympus Summit', 'Min. de runs Zeus / Arès / Athéna / Hadès', 'Min. runs across Zeus / Ares / Athena / Hades', 'olympians', 14),
	('b094dcd9-a065-4db0-910d-885050f1a3e2', 'heroes', 'Le tour des Héros', 'Heroes'' Tour', 'Min. de runs Héraclès / Thésée / Atlas / Achille', 'Min. runs across Heracles / Theseus / Atlas / Achilles', 'heroes', 15),
	('479a6405-d6b2-4c16-8618-6b52b72ee85d', 'pantheoniste', 'Le Pantheoniste', 'Pantheoniste', 'Min. de runs sur les huit grecs', 'Min. runs across the eight Greek seeds', 'pantheoniste', 16),
	('a06577ab-1c66-44c4-a7ee-dc9769e7913f', 'push_ups', 'Pompes', 'Push-ups', 'Reps cumulées de la famille Pompes', 'Cumulative Pompes-family reps', 'push_ups', 17),
	('fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 'pull_ups', 'Tractions', 'Pull-ups', 'Reps cumulées de la famille Tractions', 'Cumulative Tractions-family reps', 'pull_ups', 18),
	('6e800a2e-8915-4ed7-859f-2cad66211cef', 'bw_squats', 'Squat poids du corps', 'Bodyweight Squat', 'Reps cumulées de la famille Squat PDC', 'Cumulative bodyweight-squat family reps', 'bw_squats', 19),
	('5a6d0a7b-05b6-49dd-8e25-df59448162ec', 'bw_expert', 'Expert du poids du corps', 'Bodyweight Expert', 'Min. des trois familles', 'Min. of the three family totals', 'bw_expert', 20),
	('364083a1-bfcd-44fa-b9b7-d01479816bd6', 'hundred_a_day', '100 jours ferme', 'Hard Time', 'Jours d''affilée en cours avec ≥100 pompes (famille)', 'Current consecutive days with ≥100 Pompes-family reps', 'hundred_a_day', 21);



INSERT INTO public.achievement_tiers VALUES
	('5e1fe9cb-0624-43cb-8397-9a81176250b1', '83c67266-b602-425e-8a6c-65bc40dc2010', 1, 'bronze', 'Apprenti Courbaturé', 'The Sore Apprentice', 5, NULL),
	('cee3ab3b-c144-4426-ad52-1a19876f4380', '83c67266-b602-425e-8a6c-65bc40dc2010', 2, 'silver', 'Routine de Fer', 'Iron Routine', 25, NULL),
	('991a18ae-8d2d-48ba-8eb2-fefa51bce514', '83c67266-b602-425e-8a6c-65bc40dc2010', 3, 'gold', 'Démon des Salles', 'Gym Demon', 100, NULL),
	('5c22a57e-c1f2-40f6-8458-9d49ae358ca3', '83c67266-b602-425e-8a6c-65bc40dc2010', 4, 'platinum', 'Machine de Guerre', 'War Machine', 365, NULL),
	('95debd14-8d2b-484e-9716-75ea08287b31', '83c67266-b602-425e-8a6c-65bc40dc2010', 5, 'diamond', 'Légende de la Fonte', 'Legend of the Iron', 1000, NULL),
	('23746d15-ea8d-4630-a2b4-290d0adac431', '0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 1, 'bronze', 'Sérieux, c''est tout ?', 'Is That All You Got?', 1000, NULL),
	('51886942-247c-40d2-a3dc-8f299d39cbae', '0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 2, 'silver', 'Déménageur du dimanche', 'Sunday Mover', 25000, NULL),
	('37b3a949-747c-4380-9c76-f0da42fc966a', '0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 3, 'gold', 'Titan du plateau', 'Plateau Titan', 150000, NULL),
	('ed1a2d1b-711e-4b5d-93d3-90316000d0bc', '0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 4, 'platinum', 'Forgeron d''Acier', 'Steel Forger', 500000, NULL),
	('1f217e5d-8092-42be-a5da-81c0d78b4db7', '0377d1fb-5a0c-4808-909e-2d9fdeafbdd1', 5, 'diamond', 'Dieu de l''Acier', 'God of Steel', 2000000, NULL),
	('e9deb55e-dc55-4c79-97fe-3c7eaeff9955', 'f64f9710-ea90-4421-9320-c2ed81c64892', 1, 'bronze', 'Impatience chronique', 'Chronic Impatience', 2, NULL),
	('22bc24c9-818f-4cc8-90e2-6ead4a714c71', 'f64f9710-ea90-4421-9320-c2ed81c64892', 2, 'silver', 'Pendule humaine', 'Human Pendulum', 8, NULL),
	('7eda193d-0b80-4e75-9dd3-2a214f862f47', 'f64f9710-ea90-4421-9320-c2ed81c64892', 3, 'gold', 'Le Métronome', 'The Metronome', 25, NULL),
	('6dc60dbb-5a86-43f2-a2e7-243461f4de74', 'f64f9710-ea90-4421-9320-c2ed81c64892', 4, 'platinum', 'Horloge Suisse', 'Swiss Clockwork', 52, NULL),
	('9768da97-cae9-4925-b477-218cbfe11825', 'f64f9710-ea90-4421-9320-c2ed81c64892', 5, 'diamond', 'Seigneur du Temps', 'Lord of Time', 150, NULL),
	('28baf0e5-65ad-4fa5-96b1-8f187c98d340', 'd6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 1, 'bronze', 'Briseur de plafonds', 'Ceiling Breaker', 1, NULL),
	('cb9baab3-1485-4681-a39b-82e2aac51285', 'd6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 2, 'silver', 'Chasseur de max', 'Max Hunter', 10, NULL),
	('86f5483e-d83c-48d4-972c-8d823fce9b23', 'd6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 3, 'gold', 'Destructeur de max', 'Max Destroyer', 50, NULL),
	('4ac82245-f415-4560-887a-718ab449162e', 'd6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 4, 'platinum', 'Fléau des records', 'Record Scourge', 200, NULL),
	('5afe960c-7e26-49a1-a2a7-32fb33b6c471', 'd6cf570e-c644-4dd5-9bcc-d8e18bf61f54', 5, 'diamond', 'Divinité de l''Acier', 'Iron Deity', 500, NULL),
	('616a49de-47e2-494d-bcd5-984399ce5005', '23c3866c-022e-4bff-a5ae-6b1d4d471421', 1, 'bronze', 'Curieux', 'The Curious One', 5, NULL),
	('6d2cf24e-43b1-4886-b9af-61cc75f0f068', '23c3866c-022e-4bff-a5ae-6b1d4d471421', 2, 'silver', 'Explorateur', 'The Explorer', 15, NULL),
	('7a62423a-0180-44c1-b591-bfd335fe25be', '23c3866c-022e-4bff-a5ae-6b1d4d471421', 3, 'gold', 'Anatomiste', 'The Anatomist', 40, NULL),
	('cd86bb1d-54aa-4f95-8821-6087162769d0', '23c3866c-022e-4bff-a5ae-6b1d4d471421', 4, 'platinum', 'Maître des Fibres', 'Fiber Master', 100, NULL),
	('e38807dd-b6b3-4765-8698-526a6dbb55c6', '23c3866c-022e-4bff-a5ae-6b1d4d471421', 5, 'diamond', 'Dr. Frankenstein', 'Dr. Frankenstein', 200, NULL),
	('eb1d8dee-9edc-4c48-97dc-f0153c587b0e', 'a639ed74-c31f-4adb-8788-c0d725078046', 1, 'bronze', 'Pas d''excuse', 'No Excuses', 5, NULL),
	('0fcdac18-3483-4bf6-a754-1f55207ac0e8', 'a639ed74-c31f-4adb-8788-c0d725078046', 2, 'silver', 'Franc-tireur', 'Lone Wolf', 20, NULL),
	('3ebd764a-4d2d-42d4-a3fd-a8583ed05690', 'a639ed74-c31f-4adb-8788-c0d725078046', 3, 'gold', 'Électron libre', 'Free Radical', 60, NULL),
	('d77cd729-b914-4975-854c-f52ad9d3e3c3', 'a639ed74-c31f-4adb-8788-c0d725078046', 4, 'platinum', 'Hors Programme', 'Off Script', 150, NULL),
	('e9f94f82-4c5c-4f66-a281-1a23ad0f6e1d', 'a639ed74-c31f-4adb-8788-c0d725078046', 5, 'diamond', 'L''Incontrôlable', 'The Uncontrollable', 400, NULL),
	('b004769d-c5fb-405b-8763-7e1fecbc9692', '8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 1, 'bronze', 'Rescapé du squat', 'Squat Survivor', 50, NULL),
	('b9db7dcc-bd95-4ee7-b849-004ae5701ae0', '8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 2, 'silver', 'Anti-chicken legs', 'Anti-Chicken Legs', 200, NULL),
	('10c02386-4863-4840-84b1-151ead824c8a', '8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 3, 'gold', 'Roi du Rack', 'Rack Royalty', 500, NULL),
	('8e5c5060-5be5-47ee-aacb-1bb8a7f47ada', '8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 4, 'platinum', 'Pilier de fonte', 'Iron Pillar', 1200, NULL),
	('3c58c28e-2769-402a-9e16-3e3eca0e544f', '8f1cc73a-7bca-4f94-9aa1-a89c816b4836', 5, 'diamond', 'Titan des cuisses', 'Thigh Titan', 3000, NULL),
	('48f78d09-a04b-4be1-94e1-7fe3d6371a12', 'b0bd6725-cf9c-4be9-8d11-01d781b50917', 1, 'bronze', 'Trois de suite', 'Three in a Row', 3, NULL),
	('3b716964-f5e6-4733-8936-47e4035033f3', 'b0bd6725-cf9c-4be9-8d11-01d781b50917', 2, 'silver', 'Deux mois d''acier', 'Steel Streak', 8, NULL),
	('4cfb48ad-1dc2-4ed2-978b-0a22451d19f8', 'b0bd6725-cf9c-4be9-8d11-01d781b50917', 3, 'gold', 'Trimestre de fer', 'Iron Quarter', 12, NULL),
	('050f4874-c0b5-4b06-91e9-064e92181568', 'b0bd6725-cf9c-4be9-8d11-01d781b50917', 4, 'platinum', 'Inarrêtable', 'Unstoppable', 26, NULL),
	('5482c1c7-54fe-4569-ac55-ba0e19e676dd', 'b0bd6725-cf9c-4be9-8d11-01d781b50917', 5, 'diamond', 'La Chaîne Éternelle', 'The Eternal Chain', 52, NULL),
	('9b0a6521-ff1d-4479-97a6-63f6d70c2f50', 'ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 1, 'bronze', 'Séance lourde', 'Heavy Hitter', 5, NULL),
	('a00dfb42-6839-4ce6-b2f7-9f6a8d92b325', 'ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 2, 'silver', 'Tonnage garanti', 'Tonnage Guaranteed', 20, NULL),
	('50e11e91-bf0c-4974-965a-5939c811611e', 'ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 3, 'gold', 'Broyeur de barres', 'Bar Crusher', 60, NULL),
	('21210bb2-26b7-49d9-956a-b735a58ceae5', 'ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 4, 'platinum', 'Usine à volume', 'Volume Factory', 150, NULL),
	('04f5f777-b2e2-4872-b478-9d101f23b776', 'ac184cfa-2d00-4c77-b4b6-30665b8e9f68', 5, 'diamond', 'Le Marathonien', 'The Marathoner', 400, NULL),
	('15d5e17d-fe4a-48b0-a4d1-186ebe4f8dff', 'b98b75fb-24ca-43f7-8861-1e1fc225145c', 1, 'bronze', 'Trois d''affilée', 'Flash Fire', 3, NULL),
	('2b87c345-58ca-4f9c-90dd-86f47ca2faff', 'b98b75fb-24ca-43f7-8861-1e1fc225145c', 2, 'silver', 'En feu', 'On Fire', 5, NULL),
	('f0f5b3a1-d037-4e54-9f7f-df22ef24db38', 'b98b75fb-24ca-43f7-8861-1e1fc225145c', 3, 'gold', 'Enchaînement parfait', 'Perfect Run', 10, NULL),
	('b3b068f1-8225-43ee-b8d4-37bb9981bdd2', 'b98b75fb-24ca-43f7-8861-1e1fc225145c', 4, 'platinum', 'Fléau des plateaux', 'Plateau Slayer', 20, NULL),
	('4f0cff29-222e-43a0-ba83-db9c369a0d36', 'b98b75fb-24ca-43f7-8861-1e1fc225145c', 5, 'diamond', 'Le Phénomène', 'The Phenomenon', 40, NULL),
	('07fdabec-bd15-4ff9-b05c-b8a29f9a4f24', '73e94140-bf11-4d9a-97c3-35be5a8d72e6', 1, 'bronze', 'Lève-tôt', 'Early Riser', 5, NULL),
	('74c9e104-9b14-4480-8c9d-59bb4133df62', '73e94140-bf11-4d9a-97c3-35be5a8d72e6', 2, 'silver', 'Coq du matin', 'Morning Rooster', 20, NULL),
	('79295705-d065-415b-bbfb-feed66454f37', '73e94140-bf11-4d9a-97c3-35be5a8d72e6', 3, 'gold', 'Guerrier de l''aube', 'Dawn Warrior', 60, NULL),
	('b863cec6-ce67-4e90-8595-db3a40d8ffb3', '73e94140-bf11-4d9a-97c3-35be5a8d72e6', 4, 'platinum', 'Premier au rack', 'First at the Rack', 150, NULL),
	('50552a93-3a6b-4583-a547-bf596620f13d', '73e94140-bf11-4d9a-97c3-35be5a8d72e6', 5, 'diamond', 'Le Soleil se lève pour toi', 'The Sun Rises for You', 400, NULL),
	('dae19715-34a7-4c50-8c9c-4d42d18e1c0e', '8b59339b-d412-46a1-9ed1-769084ff74e5', 1, 'bronze', 'Premier tour', 'First Lap', 1, NULL),
	('85132b9b-9df9-43ab-92ac-ff29973012b6', '8b59339b-d412-46a1-9ed1-769084ff74e5', 2, 'silver', 'En rythme', 'In Cadence', 5, NULL),
	('b9a8f4e9-574a-421e-8b59-0dd5aeedcf7c', '8b59339b-d412-46a1-9ed1-769084ff74e5', 3, 'gold', 'Sans relâche', 'No Break', 15, NULL),
	('ae63722e-a286-4d18-8296-bef2ca107fcd', '8b59339b-d412-46a1-9ed1-769084ff74e5', 4, 'platinum', 'Workout machine', 'Workout Machine', 40, NULL),
	('0f757e82-d31d-4764-a383-05f20e75edc9', '8b59339b-d412-46a1-9ed1-769084ff74e5', 5, 'diamond', 'Star des circuits', 'Circuit Star', 100, NULL),
	('ee5602b9-deb6-48f3-9409-57824969ad22', 'c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 1, 'bronze', 'Baby Spidey', 'Baby Spidey', 1, NULL),
	('d33e252b-0b6b-4988-aa20-6fc88e519fbf', 'c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 2, 'silver', 'Side-kick', 'Sidekick', 10, NULL),
	('8450d1d6-6660-43d2-851b-8ce20920d0ee', 'c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 3, 'gold', 'Araignée du quotidien', 'Everyday Spidey', 18, NULL),
	('10ac37b2-7750-4f84-8ead-5d33bae64a1c', 'c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 4, 'platinum', 'Au bord du 27', 'Edge of 27', 23, NULL),
	('8dbc4713-4d6c-4235-8222-c464dfe7c4b0', 'c5f1ea30-68d5-4215-a88c-5d63b7e7d606', 5, 'diamond', 'À la table de Holland', 'Holland''s Table', 27, NULL),
	('31ea8aef-7538-44dd-b76a-a7b1d7e87c8b', '4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 1, 'bronze', 'Selfie avec Zeus', 'Zeus Selfie', 1, NULL),
	('e73eb9ef-6e82-4d3a-8e9c-bacf3bd9e04b', '4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 2, 'silver', 'Nectar gratis', 'Free Nectar', 5, NULL),
	('f2d21f31-8a0b-496a-a21c-026a6d8d9517', '4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 3, 'gold', 'Banquet divin', 'Divine Banquet', 10, NULL),
	('19da302d-551c-4231-b492-a344d97ffba6', '4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 4, 'platinum', 'VIP Olympe', 'Olympus VIP', 50, NULL),
	('f4994c2d-0e0b-42ff-84cf-ede5fa6267aa', '4f8a8d9e-88ba-4538-81cf-46ddac7d3970', 5, 'diamond', 'PDG de l''Olympe', 'Olympus CEO', 100, NULL),
	('b40c8e25-8e5b-4a81-ade8-639aedab20b2', 'b094dcd9-a065-4db0-910d-885050f1a3e2', 1, 'bronze', 'Stage chez Héraclès', 'Intern for Heracles', 1, NULL),
	('90ebdc86-9530-450a-a4f4-181b164444f9', 'b094dcd9-a065-4db0-910d-885050f1a3e2', 2, 'silver', 'GPS de Thésée', 'Theseus GPS', 5, NULL),
	('d99b9b81-062a-42f3-9637-c7a41788354d', 'b094dcd9-a065-4db0-910d-885050f1a3e2', 3, 'gold', 'Atlas porte tes courses', 'Atlas Holds Your Bags', 10, NULL),
	('4f023910-fa85-467a-87d3-0a779fc6816d', 'b094dcd9-a065-4db0-910d-885050f1a3e2', 4, 'platinum', 'Achille sans talon', 'Achilles, No Heel', 50, NULL),
	('24fa2847-894f-454b-899b-58c17c799213', 'b094dcd9-a065-4db0-910d-885050f1a3e2', 5, 'diamond', 'DRH des héros', 'Heroes'' HR', 100, NULL),
	('7511cbbd-27b6-4609-aa3b-c5199d9f6412', '479a6405-d6b2-4c16-8618-6b52b72ee85d', 1, 'bronze', 'Badge d''entrée', 'Pantheon Guest Pass', 1, NULL),
	('0a26e639-830a-49a9-b0dc-d5bc2334d6bf', '479a6405-d6b2-4c16-8618-6b52b72ee85d', 2, 'silver', 'Collectionneur de statues', 'Statue Collector', 5, NULL),
	('7146e697-6b0b-4538-b0ac-746931850977', '479a6405-d6b2-4c16-8618-6b52b72ee85d', 3, 'gold', 'Guide du musée grec', 'Greek Museum Guide', 10, NULL),
	('206d7e42-e11b-429e-8478-8c8ef642c686', '479a6405-d6b2-4c16-8618-6b52b72ee85d', 4, 'platinum', 'Conservateur du temple', 'Temple Curator', 50, NULL),
	('1c887efa-4d7f-4fea-a094-0546870f4f61', '479a6405-d6b2-4c16-8618-6b52b72ee85d', 5, 'diamond', 'Le 9e du Panthéon', 'Ninth of the Pantheon', 100, NULL),
	('769838dc-61f6-4296-a5b5-637fc8768cf3', 'a06577ab-1c66-44c4-a7ee-dc9769e7913f', 1, 'bronze', 'Nez au sol', 'Nose to Floor', 100, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/push_ups_bronze.webp'),
	('4bfff162-1443-4c02-bcbd-5364a3de6e45', 'a06577ab-1c66-44c4-a7ee-dc9769e7913f', 2, 'silver', 'Piston', 'Piston', 500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/push_ups_silver.webp'),
	('b44f3a62-4b0b-44d3-ab72-941a6b6bf80a', 'a06577ab-1c66-44c4-a7ee-dc9769e7913f', 3, 'gold', 'Mur de pompes', 'Push-up Wall', 2500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/push_ups_gold.webp'),
	('53f30271-6df1-4591-8b90-68db170cc7b3', 'a06577ab-1c66-44c4-a7ee-dc9769e7913f', 4, 'platinum', 'Le Vérin', 'The Jack', 10000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/push_ups_platinum.webp'),
	('a5d6c374-1287-4ca2-bd61-82a4da232c95', 'a06577ab-1c66-44c4-a7ee-dc9769e7913f', 5, 'diamond', 'La Pompe éternelle', 'The Eternal Pump', 25000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/push_ups_diamond.webp'),
	('87d9baaa-bc63-4e9b-9db9-588586db84f2', 'fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 1, 'bronze', 'Menton à la barre', 'Chin Over', 100, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/pull_ups_bronze.webp'),
	('da2d24d3-2f73-4210-857f-98ce216dfbab', 'fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 2, 'silver', 'Dos en V', 'V-Taper', 500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/pull_ups_silver.webp'),
	('d734c48b-1e05-48bb-99db-e47dbf5e03e4', 'fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 3, 'gold', 'Grand dorsal', 'The Lats', 2500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/pull_ups_gold.webp'),
	('692c94ce-d1e9-46eb-bd2c-18c77ad88e03', 'fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 4, 'platinum', 'Tractionnaire', 'Bar Addict', 10000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/pull_ups_platinum.webp'),
	('a3caa7b4-ab0e-404c-8690-ca2d7ce79bbf', 'fb9c1902-d663-4eb6-9c41-5b340b6e5dbd', 5, 'diamond', 'Le Roi de la barre', 'King of the Bar', 25000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/pull_ups_diamond.webp'),
	('33580148-7fa8-479f-839e-7bf2ce5f2891', '6e800a2e-8915-4ed7-859f-2cad66211cef', 1, 'bronze', 'Cul vers l''herbe', 'Ass to Grass', 100, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_squats_bronze.webp'),
	('2207106e-98a4-41f7-91ac-85e3e5c5312c', '6e800a2e-8915-4ed7-859f-2cad66211cef', 2, 'silver', 'Genoux souples', 'Soft Knees', 500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_squats_silver.webp'),
	('5b5ecd2e-1590-440b-bf03-f172744f480e', '6e800a2e-8915-4ed7-859f-2cad66211cef', 3, 'gold', 'Le Puits', 'The Well', 2500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_squats_gold.webp'),
	('2fb1edec-fea8-4341-a3ab-42318f3d8e0a', '6e800a2e-8915-4ed7-859f-2cad66211cef', 4, 'platinum', 'Sans barre', 'No Bar', 10000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_squats_platinum.webp'),
	('2861bd44-105b-4bd6-8d25-a4c2c9bf2fd7', '6e800a2e-8915-4ed7-859f-2cad66211cef', 5, 'diamond', 'Le Puits éternel', 'The Eternal Well', 25000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_squats_diamond.webp'),
	('dedf0935-9682-4a5b-980b-2d2e61f64501', '5a6d0a7b-05b6-49dd-8e25-df59448162ec', 1, 'bronze', 'Le Trio', 'The Trio', 100, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_expert_bronze.webp'),
	('7ec9af32-1444-417e-88c1-c6b6f93ee4ae', '5a6d0a7b-05b6-49dd-8e25-df59448162ec', 2, 'silver', 'Équilibriste', 'Tightrope', 500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_expert_silver.webp'),
	('ad4533e4-cf31-4698-bee3-faf427e7ef99', '5a6d0a7b-05b6-49dd-8e25-df59448162ec', 3, 'gold', 'Sans machine', 'No Machine', 2500, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_expert_gold.webp'),
	('6dadfa80-6afa-496f-8af3-3213b25e6e35', '5a6d0a7b-05b6-49dd-8e25-df59448162ec', 4, 'platinum', 'Calisthéniste', 'Calisthenist', 10000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_expert_platinum.webp'),
	('3c64b012-ce7b-4418-a3ec-66d84c081ab0', '5a6d0a7b-05b6-49dd-8e25-df59448162ec', 5, 'diamond', 'Expert du poids du corps', 'Bodyweight Expert', 25000, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/bw_expert_diamond.webp'),
	('2182fe24-3682-4211-93a3-c81c54144e90', '364083a1-bfcd-44fa-b9b7-d01479816bd6', 1, 'bronze', 'Garde à vue', 'In Custody', 1, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/hundred_a_day_bronze.webp'),
	('ab6923a0-6f66-4e46-a9fc-ae3a983ce830', '364083a1-bfcd-44fa-b9b7-d01479816bd6', 2, 'silver', 'Préventive', 'On Remand', 10, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/hundred_a_day_silver.webp'),
	('1e7ae162-f797-451d-9cf0-2aff8ad34103', '364083a1-bfcd-44fa-b9b7-d01479816bd6', 3, 'gold', 'Un mois ferme', 'A Month Inside', 30, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/hundred_a_day_gold.webp'),
	('bb8f673f-45e4-4dea-b5f7-4a44b12e2dd6', '364083a1-bfcd-44fa-b9b7-d01479816bd6', 4, 'platinum', 'Mitard', 'The Hole', 60, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/hundred_a_day_platinum.webp'),
	('36ee3152-1804-4e78-a481-f0c5a3bb6140', '364083a1-bfcd-44fa-b9b7-d01479816bd6', 5, 'diamond', '100 jours ferme', 'Hard Time', 100, 'http://wg-sink:8080/storage/v1/object/public/badge-icons/hundred_a_day_diamond.webp');



INSERT INTO public.admin_users VALUES
	('pierre.tsiakkaros@gmail.com', '2026-12-31 11:22:05.531047+07');






INSERT INTO public.ai_whitelisted_users VALUES
	('pierre.tsiakkaros@gmail.com', '2026-12-31 11:22:05.628701+07'),
	('pt2kos@gmail.com', '2026-12-31 11:22:05.628701+07'),
	('sarfati.jenni@gmail.com', '2026-12-31 11:22:05.628701+07'),
	('mooglyandi@gmail.com', '2026-12-31 11:22:05.628701+07');






INSERT INTO public.benchmark_circuits VALUES
	('4d2f5e59-cbcb-400d-b27d-03262ca89895', 'zeus', NULL, NULL, '{}', 'Full body', 'Full body', 'Cinq burpees, dix squats sautés, quinze pompes. Le roi ne pèse rien : il compte les tours. Vingt minutes sous l’orage.', 'Five burpees, ten jump squats, fifteen push-ups. The king doesn’t weigh anything. He counts rounds. Twenty minutes under the storm.', NULL, '{"mode": "amrap", "exercises": [{"amount": 5, "weight": 0, "exercise_id": "e26f80e4-7cd4-4e3f-8d62-8c30cec1e1d5"}, {"amount": 10, "weight": 0, "exercise_id": "6c15d70b-b4df-4022-bdce-17cf6563f517"}, {"amount": 15, "weight": 0, "exercise_id": "2767e88a-ed2b-4239-bc50-3a36b5b82c6a"}], "cap_seconds": 1200}', '2026-12-31 11:22:05.803108+07', 'Zeus ⚡'),
	('b587c583-50c8-47ce-a3f8-e19faa9984ec', 'heracles', NULL, NULL, '{hercule,héraclès}', 'Full body', 'Full body', 'Vingt jumping jacks, dix squats, dix pompes genoux. Les travaux, version mortel. Dix minutes, tu sors, tu recommences.', 'Twenty jumping jacks, ten squats, ten knee push-ups. The labors, mortal edition. Ten minutes, you walk out, you go again.', NULL, '{"mode": "amrap", "exercises": [{"amount": 20, "weight": 0, "exercise_id": "654e3d2c-e9e3-4020-b34c-f8fda6f952fb"}, {"amount": 10, "weight": 0, "exercise_id": "4bdd60ca-6f08-489a-88a6-f7cdc52f5cec"}, {"amount": 10, "weight": 0, "exercise_id": "06c4ba3c-455a-4293-8d9a-81e3ab31a03a"}], "cap_seconds": 600}', '2026-12-31 11:22:05.803108+07', 'Heracles 🦁'),
	('5258dd4a-e19b-4b26-a9f2-de0243a6699b', 'ares', NULL, NULL, '{arès}', 'Force haut du corps', 'Upper-body strength', 'Cinq tractions, dix dips, quinze diamants. Pas de traité. Les bras d’abord, la tête après.', 'Five pull-ups, ten dips, fifteen diamonds. No treaty. Arms first, head later.', NULL, '{"mode": "amrap", "exercises": [{"amount": 5, "weight": 0, "exercise_id": "3dfcbefc-065d-4520-9f11-57d0b42dcaeb"}, {"amount": 10, "weight": 0, "exercise_id": "a3980fb4-53c9-44d8-bfa3-d5526b4865ba"}, {"amount": 15, "weight": 0, "exercise_id": "c0b6e857-cb36-4a47-a236-2ae321a87ff4"}], "cap_seconds": 1200}', '2026-12-31 11:22:05.803108+07', 'Ares 🗡️'),
	('459b695d-9ddc-4fa9-b829-b2f89f0f29f0', 'athena', NULL, NULL, '{athéna}', 'Core', 'Core', 'Vingt pas de bear walk, quinze bicyclettes, quinze shoulder taps. La sagesse, c’est le milieu qui ne lâche pas.', 'Twenty bear-crawl steps, fifteen bicycles, fifteen shoulder taps. Wisdom is the middle that doesn’t leak.', NULL, '{"mode": "amrap", "exercises": [{"amount": 20, "weight": 0, "exercise_id": "42df5efd-80a5-497d-bad1-fcccb1b9dedd"}, {"amount": 15, "weight": 0, "exercise_id": "d66bf0a6-eef1-4627-bb03-63d0e1fb2185"}, {"amount": 15, "weight": 0, "exercise_id": "766d46e5-6c41-4240-88b4-7228c9f7a085"}], "cap_seconds": 1200}', '2026-12-31 11:22:05.803108+07', 'Athena 🦉'),
	('c2bd1bae-8ff1-4450-96cf-fc1c456eaadb', 'atlas', NULL, NULL, '{}', 'Core', 'Core', 'Dix bird dogs, quinze crunches, dix dead bugs. Tu ne portes pas le ciel. Tu apprends à ne pas le poser.', 'Ten bird dogs, fifteen crunches, ten dead bugs. You’re not holding the sky. You’re learning not to set it down.', NULL, '{"mode": "amrap", "exercises": [{"amount": 10, "weight": 0, "exercise_id": "20b95c55-d286-4b9c-9e74-c75280f37330"}, {"amount": 15, "weight": 0, "exercise_id": "53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc"}, {"amount": 10, "weight": 0, "exercise_id": "7d91b099-565d-427c-8406-f47ebaa71b84"}], "cap_seconds": 600}', '2026-12-31 11:22:05.803108+07', 'Atlas 🌍'),
	('509edf9c-c2ef-4bb4-bee6-3a1684b1b3c4', 'hades', NULL, NULL, '{hadès}', 'Jambes', 'Legs', 'Cinq pistols box, dix fentes, quinze ponts unipodaux. On ne sprint pas Hadès. On descend.', 'Five box pistols, ten lunges, fifteen single-leg glute bridges. You don’t sprint Hades. You go down.', NULL, '{"mode": "amrap", "exercises": [{"amount": 5, "weight": 0, "exercise_id": "a3416577-6e26-4f36-bab6-b2c0e1e61b85"}, {"amount": 10, "weight": 0, "exercise_id": "c8c93278-3f35-4101-a1f9-65882b9c184c"}, {"amount": 15, "weight": 0, "exercise_id": "e68427c0-77d9-4bc0-8486-7f618074b985"}], "cap_seconds": 1200}', '2026-12-31 11:22:05.803108+07', 'Hades 🌑'),
	('7a7c7195-a789-4392-a0ee-813ba3866241', 'achilles', NULL, NULL, '{achille}', 'Jambes', 'Legs', 'Vingt montées de genoux, dix step-ups, quinze ponts. Pied léger, pas le grind d’en bas. Dix minutes — cours.', 'Twenty high knees, ten step-ups, fifteen glute bridges. Light foot, none of the grind below. Ten minutes — run.', NULL, '{"mode": "amrap", "exercises": [{"amount": 20, "weight": 0, "exercise_id": "d810b552-e5a8-4348-a050-269a68bbd22d"}, {"amount": 10, "weight": 0, "exercise_id": "f1c50b3e-d44d-479b-a169-4d65dbd54908"}, {"amount": 15, "weight": 0, "exercise_id": "66ef7a86-a1a1-4c5e-80ea-05e8dae9c54f"}], "cap_seconds": 600}', '2026-12-31 11:22:05.803108+07', 'Achilles 🛡️'),
	('42a4afc5-0969-42d5-a5a7-ed44ee5145e9', 'cindy', NULL, NULL, '{holland,"tom holland"}', 'Le WOD de Tom Holland. 20 min.', 'Tom Holland’s WOD. 20 min.', 'Cinq tractions, dix pompes, quinze squats. Autant de tours que possible. Le score s’écrit 27+3, pas en kilos. Holland a posé 27 tours — à toi de voir.', 'Five pull-ups, ten push-ups, fifteen squats. As many rounds as possible. The score is 27+3, not kilos. Holland did 27 rounds — your move.', '{"name": "Tom Holland", "score": "27"}', '{"mode": "amrap", "exercises": [{"amount": 5, "weight": 0, "exercise_id": "3dfcbefc-065d-4520-9f11-57d0b42dcaeb"}, {"amount": 10, "weight": 0, "exercise_id": "2767e88a-ed2b-4239-bc50-3a36b5b82c6a"}, {"amount": 15, "weight": 0, "exercise_id": "4bdd60ca-6f08-489a-88a6-f7cdc52f5cec"}], "cap_seconds": 1200}', '2026-12-31 11:22:05.794871+07', 'Cindy 🕷️'),
	('05992492-a6da-40f2-a0b7-049459144941', 'theseus', NULL, NULL, '{thésée}', 'Force haut du corps', 'Upper-body strength', 'Dix rowings inversés, dix dips banc, dix pompes. Le fil est là. Dix minutes pour le taureau, sans te perdre.', 'Ten inverted rows, ten bench dips, ten push-ups. The thread is in your hand. Ten minutes for the bull, don’t get lost.', NULL, '{"mode": "amrap", "exercises": [{"amount": 10, "weight": 0, "exercise_id": "e2680d98-61ec-41e3-9eab-079c96282f30"}, {"amount": 10, "weight": 0, "exercise_id": "c8df7b77-9652-4a97-bc25-6adaba53466b"}, {"amount": 10, "weight": 0, "exercise_id": "2767e88a-ed2b-4239-bc50-3a36b5b82c6a"}], "cap_seconds": 600}', '2026-12-31 11:22:05.803108+07', 'Theseus 🐂');



INSERT INTO public.program_templates VALUES
	('8beab146-18d6-449b-a268-dbc8659354f1', 'Bodyweight Full Body', 'Zero equipment needed. 3 full body sessions per week using push-ups, pull-ups, dips, squats and core work. Progressive overload through reps and tempo. Perfect first program for training at home.', 3, 3, 'general_fitness', '{beginner,intermediate}', '2026-12-31 11:22:05.593319+07'),
	('42bf80d2-1513-450e-a327-d1534d9fd044', 'Home Dumbbell Upper/Lower', 'All you need is a pair of dumbbells. Upper push, lower body, and upper pull split. Enough volume for real hypertrophy with minimal gear. Add bodyweight finishers for extra stimulus.', 3, 3, 'hypertrophy', '{beginner,intermediate}', '2026-12-31 11:22:05.593319+07'),
	('340cc6e8-6d9b-422e-a599-ea2c5dc88b28', '5x5 Compound Strength', 'The proven minimalist approach to getting strong. Three heavy compound lifts per session — squat, bench, deadlift, overhead press, rows. Low reps, long rest, linear progression. No fluff.', 3, 3, 'strength', '{intermediate,advanced}', '2026-12-31 11:22:05.605299+07'),
	('1e1c9e3b-1b8e-4bf3-9e67-e28e3f71b874', 'Machine Hypertrophy', 'Guided movements on machines and cables for safe, effective muscle growth. Ideal for beginners who want to build muscle without the learning curve of free weights. Full body coverage across 3 sessions.', 3, 3, 'hypertrophy', '{beginner}', '2026-12-31 11:22:05.605299+07'),
	('f3d60cfe-c32e-4e9d-92f5-93125ea46c4c', 'Lower Body Emphasis', 'Two dedicated leg days plus one upper maintenance day. Squats, hip thrusts, Romanian deadlifts, leg press, lunges — everything to build serious lower body strength and size.', 3, 3, 'hypertrophy', '{intermediate,advanced}', '2026-12-31 11:22:05.605299+07'),
	('e95cac75-6f77-4335-9dfd-98ecb6e34536', 'Dumbbell Strength', 'Heavy dumbbell work with lower reps and longer rest. A real strength program for anyone with a pair of dumbbells and a pull-up bar. No machines, no barbells, no excuses.', 3, 3, 'strength', '{beginner,intermediate}', '2026-12-31 11:22:05.605299+07'),
	('403295a2-4762-454e-ac70-236b798fa85d', 'Full Body', 'Compound-heavy full body sessions. Low volume per muscle, high frequency. Ideal for beginners building a strength base.', 2, 4, 'general_fitness', '{beginner}', '2026-12-31 11:22:05.885767+07'),
	('8c70825f-a194-4047-adc5-32cbbaf07a26', 'Upper/Lower', 'Balanced upper/lower split with push-pull balance. Good volume per session for hypertrophy.', 3, 4, 'hypertrophy', '{intermediate}', '2026-12-31 11:22:05.885767+07'),
	('bdfc14d3-250d-4190-ad3f-532ee9425be1', 'PPL (Push/Pull/Legs)', 'Classic bodybuilding split. High volume, each muscle hit twice per week at 6 days.', 3, 6, 'hypertrophy', '{intermediate,advanced}', '2026-12-31 11:22:05.885767+07'),
	('df6e98d2-3b9f-4fcc-a44d-dee45405a95f', 'GZCLP', 'Linear progression with heavy compounds (T1), moderate volume accessories (T2/T3). Great for building raw strength.', 3, 4, 'strength', '{beginner,intermediate}', '2026-12-31 11:22:05.885767+07'),
	('3570940a-fade-4798-adbd-de3cc8edb451', 'Muscular Endurance', 'High reps, short rest, circuit-style training. Builds muscular endurance and work capacity.', 3, 4, 'endurance', '{beginner,intermediate,advanced}', '2026-12-31 11:22:05.885767+07');












INSERT INTO public.exercises VALUES
	('861f2c4d-939a-48c1-88a3-01f652db30c4', 'Arnold Press Haltères', 'Épaules', '🏋️', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=6Z15_WdXmVw', '{"setup": ["Asseyez-vous sur un banc avec dossier, un haltère dans chaque main.", "Amenez les haltères au niveau des épaules, paumes vers vous.", "Gardez le dos droit et les pieds à plat au sol."], "movement": ["Poussez les haltères vers le haut en tournant les paumes vers l''avant.", "Tendez les bras au-dessus de la tête sans verrouiller les coudes.", "Redescendez en inversant la rotation jusqu''à la position initiale."], "breathing": ["Expirez en poussant les haltères vers le haut.", "Inspirez en redescendant à la position de départ."], "common_mistakes": ["Arquer excessivement le dos pendant la poussée.", "Utiliser un élan du corps pour monter les haltères.", "Négliger la rotation complète des poignets.", "Verrouiller les coudes en haut du mouvement."]}', 'arnold-press-halteres.png', 'dumbbell', 'Arnold Shoulder Press', 'wger:20', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('05cd8d6c-f135-49d8-81ba-88829337965d', 'Papillon bras tendus', 'Pectoraux', '🦅', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=iaFzPXaPLHo', '{"setup": ["Asseyez-vous sur la machine, dos bien plaqué contre le dossier.", "Saisissez les poignées avec les bras quasi tendus à hauteur d''épaules.", "Réglez le siège pour aligner les bras avec le milieu de la poitrine."], "movement": ["Rapprochez les poignées devant vous en contractant les pectoraux.", "Maintenez une légère flexion des coudes durant tout le mouvement.", "Revenez lentement en ouvrant les bras sans dépasser l''alignement des épaules."], "breathing": ["Expirez en rapprochant les poignées.", "Inspirez en ouvrant les bras."], "common_mistakes": ["Décoller le dos du dossier pendant l''effort.", "Ouvrir les bras trop loin en arrière, ce qui stresse les épaules.", "Utiliser l''élan au lieu de contrôler le mouvement."]}', 'papillon-bras-tendus.png', 'machine', 'Pec Deck', 'wger:1904', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('4c319986-bbe4-4b13-92a4-b4506300a22f', 'Élévations latérales', 'Épaules', '🙆', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=HeovYNoZDRg', '{"setup": ["Debout, pieds écartés à largeur d''épaules, un haltère dans chaque main.", "Gardez les bras le long du corps, paumes tournées vers les cuisses.", "Fléchissez légèrement les genoux et gardez le buste droit."], "movement": ["Levez les bras sur les côtés jusqu''à la hauteur des épaules.", "Gardez une légère flexion des coudes tout au long du mouvement.", "Redescendez lentement sans laisser tomber les haltères."], "breathing": ["Expirez en montant les bras.", "Inspirez en redescendant."], "common_mistakes": ["Monter les épaules vers les oreilles (les trapèzes prennent le relais).", "Balancer le corps pour donner de l''élan.", "Lever les bras au-dessus de la ligne des épaules.", "Utiliser des haltères trop lourds."]}', 'elevations-laterales.png', 'dumbbell', 'Lateral Raises', 'wger:348', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('91e4d4d8-4a12-48b3-8952-15441eb420e9', 'Skull Crusher incliné', 'Triceps', '💀', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=-h6KL7ierzc', '{"setup": ["Allongez-vous sur un banc incliné à 30-45 degrés.", "Tenez la barre ou les haltères bras tendus au-dessus de la poitrine.", "Serrez les coudes à largeur d''épaules, pieds au sol."], "movement": ["Fléchissez les coudes pour descendre la charge vers le front.", "Gardez les coudes immobiles, seuls les avant-bras bougent.", "Remontez en tendant les bras complètement."], "breathing": ["Inspirez en descendant la charge.", "Expirez en poussant vers le haut."], "common_mistakes": ["Écarter les coudes pendant le mouvement.", "Descendre la charge trop vite sans contrôle.", "Utiliser l''élan des épaules pour remonter."]}', 'skull-crusher-incline.png', 'ez_bar', 'Incline Skull Crush', 'wger:911', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('07449a45-3f43-4d4b-a935-fdae9dfa459d', 'Presse à cuisse', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=jA9tsYbA7Ms', '{"setup": ["Asseyez-vous sur la machine, dos et tête contre le dossier.", "Placez les pieds au milieu de la plateforme, écartés largeur d''épaules.", "Orteils légèrement tournés vers l''extérieur."], "movement": ["Fléchissez les genoux pour descendre la plateforme à environ 90 degrés.", "Poussez avec les talons pour remonter sans verrouiller les genoux.", "Contrôlez la descente lentement."], "breathing": ["Inspirez en descendant la plateforme.", "Expirez en poussant vers le haut."], "common_mistakes": ["Décoller les hanches ou le dos du siège.", "Verrouiller complètement les genoux en haut.", "Descendre trop bas, ce qui arrondit le bas du dos.", "Pousser sur les orteils au lieu des talons."]}', 'presse-a-cuisse.png', 'machine', 'Leg Press', 'wger:371', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('33f779c5-50b5-4477-bab3-10b6589822f2', 'Élévation mollet machine', 'Mollets', '🦶', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=MAMzF7iZNkc', '{"setup": ["Placez-vous debout dans la machine, épaules sous les coussinets.", "Positionnez l''avant des pieds sur le bord de la plateforme.", "Gardez les jambes quasi tendues et le dos droit."], "movement": ["Montez sur la pointe des pieds le plus haut possible.", "Maintenez la contraction en haut pendant une seconde.", "Redescendez lentement les talons sous le niveau de la plateforme."], "breathing": ["Expirez en montant sur les pointes.", "Inspirez en redescendant."], "common_mistakes": ["Fléchir les genoux pendant le mouvement.", "Rebondir en bas sans contrôler la descente.", "Ne pas utiliser toute l''amplitude du mouvement."]}', 'elevation-mollet-machine.png', 'machine', 'Standing Calf Raises', 'wger:622', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('2590c96a-cbdd-4881-aef0-fa9df048dcdc', 'Crunch assis machine', 'Abdos', '🔥', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=CNHS2OoUi30', '{"setup": ["Asseyez-vous sur la machine, pieds calés sous les rouleaux.", "Saisissez les poignées au niveau de la tête.", "Ajustez le siège pour que l''axe de rotation soit au niveau de la taille."], "movement": ["Enroulez le buste vers l''avant en contractant les abdominaux.", "Maintenez la contraction une seconde en fin de mouvement.", "Revenez lentement en position initiale en résistant à la charge."], "breathing": ["Expirez en enroulant le buste.", "Inspirez en revenant en position initiale."], "common_mistakes": ["Tirer avec les bras au lieu de contracter les abdos.", "Utiliser l''élan pour descendre.", "Choisir une charge trop lourde qui empêche un bon enroulement."]}', 'crunch-assis-machine.png', 'machine', 'Crunches on Machine', 'wger:172', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e7d57068-ff89-41bc-8314-7302bef90176', 'Rangées prise serrée neutre', 'Dos', '🚣', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=xjlz8lRXOOI', '{"setup": ["Asseyez-vous face à la machine, poitrine contre le support.", "Saisissez les poignées en prise neutre (paumes face à face).", "Gardez le dos droit et les pieds bien ancrés au sol."], "movement": ["Tirez les poignées vers l''abdomen en serrant les omoplates.", "Gardez les coudes près du corps pendant le tirage.", "Revenez lentement bras quasi tendus sans relâcher la tension."], "breathing": ["Expirez en tirant les poignées vers vous.", "Inspirez en revenant à la position de départ."], "common_mistakes": ["Arrondir le dos pendant le tirage.", "Donner un élan avec le buste pour tricher.", "Tirer uniquement avec les bras sans engager le dos.", "Tendre complètement les bras en fin d''extension."]}', 'rangees-prise-serree-neutre.png', 'machine', 'Rowing Seated Narrow Grip', 'wger:512', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e2680d98-61ec-41e3-9eab-079c96282f30', 'Rowing inversé (tractions australiennes)', 'Dos', '🚣', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Inverted Row', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('c8df7b77-9652-4a97-bc25-6adaba53466b', 'Dips sur banc au sol', 'Triceps', '💪', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bench', 'Bench Dips (feet on floor)', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('42df5efd-80a5-497d-bad1-fcccb1b9dedd', 'Bear walk', 'Abdos', '🔥', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Bear Crawl', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 'Rangées prise large pronation', 'Dos', '💪', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=y7h823PdWIY', '{"setup": ["Asseyez-vous face à la machine, poitrine contre le support.", "Saisissez les poignées larges en pronation (paumes vers le bas).", "Ajustez le siège pour avoir les bras parallèles au sol."], "movement": ["Tirez les poignées vers la poitrine en écartant les coudes.", "Serrez les omoplates en fin de mouvement.", "Revenez lentement sans tendre complètement les bras."], "breathing": ["Expirez en tirant vers vous.", "Inspirez en relâchant vers l''avant."], "common_mistakes": ["Pencher le buste vers l''arrière pour tricher.", "Fermer les coudes au lieu de les garder ouverts.", "Relâcher brutalement la charge en retour."]}', 'rangees-prise-large-pronation.png', 'machine', 'Seated Cable Row', 'wger:1117', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('014f11c3-ed6b-4341-8427-40c2f3bbd265', 'Curls biceps inclinés', 'Biceps', '💪', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=b4jOP-spQW8', '{"setup": ["Réglez le banc incliné à 45 degrés.", "Asseyez-vous dos bien plaqué, un haltère dans chaque main.", "Laissez pendre les bras, paumes vers l''avant."], "movement": ["Fléchissez les coudes pour monter les haltères vers les épaules.", "Gardez les coudes immobiles, seuls les avant-bras bougent.", "Redescendez lentement pendant 2 à 3 secondes."], "breathing": ["Expirez en montant les haltères.", "Inspirez en les redescendant."], "common_mistakes": ["Avancer les coudes pendant la montée.", "Balancer le corps pour aider à soulever.", "Descendre trop vite sans phase excentrique.", "Ne pas descendre jusqu''à l''extension complète."]}', 'curls-biceps-inclines.png', 'dumbbell', 'Dumbbell Incline Curl', 'wger:204', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('03437f4d-7863-45d2-b123-ebd88d4c73c9', 'Papillon inverse', 'Deltoïdes post.', '🦅', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=Y7ZKBP5bMwg', '{"setup": ["Asseyez-vous face au dossier de la machine à papillon.", "Saisissez les poignées avec les bras à hauteur d''épaules.", "Gardez le buste plaqué contre le support."], "movement": ["Écartez les bras vers l''arrière en serrant les omoplates.", "Maintenez la contraction une seconde en fin de mouvement.", "Revenez lentement sans laisser les poids se reposer."], "breathing": ["Expirez en écartant les bras.", "Inspirez en revenant."], "common_mistakes": ["Décoller la poitrine du support.", "Utiliser trop de poids et compenser avec le dos.", "Faire un mouvement trop rapide sans contrôle."]}', 'papillon-inverse.png', 'machine', 'Pec Deck Rear Delt Fly', 'wger:1775', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('2d6dc208-5ed7-44f1-afaf-0a1435b880c1', 'Shrugs haltères', 'Trapèzes', '🤷', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=nwSmkoHM-Jw', '{"setup": ["Debout, pieds largeur d''épaules, un haltère dans chaque main.", "Bras le long du corps, paumes tournées vers les cuisses.", "Gardez le dos droit et le regard devant vous."], "movement": ["Montez les épaules vers les oreilles le plus haut possible.", "Maintenez la contraction en haut une seconde.", "Redescendez lentement les épaules en position initiale."], "breathing": ["Expirez en montant les épaules.", "Inspirez en redescendant."], "common_mistakes": ["Faire des rotations avec les épaules (risque de blessure).", "Fléchir les coudes pour aider à monter.", "Pencher la tête vers l''avant.", "Utiliser l''élan pour soulever."]}', 'shrugs-halteres.png', 'dumbbell', 'Dumbbell Shrug', 'wger:1645', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 'Soulevé de terre roumain', 'Ischios / Bas du dos', '🏋️', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=5jO4u1HFkTA', '{"setup": ["Debout, pieds largeur de bassin, barre ou haltères en mains.", "Tirez les épaules en arrière et bombez légèrement la poitrine.", "Fléchissez légèrement les genoux."], "movement": ["Penchez le buste vers l''avant en poussant les fesses vers l''arrière.", "Descendez la charge le long des jambes, dos toujours droit.", "Remontez en contractant les fessiers et les ischio-jambiers."], "breathing": ["Inspirez en descendant.", "Expirez en remontant."], "common_mistakes": ["Arrondir le bas du dos pendant la descente.", "Garder les jambes complètement tendues.", "Éloigner la barre du corps.", "Descendre trop bas au-delà de la souplesse naturelle."]}', 'souleve-de-terre-roumain.png', 'barbell', 'Romanian Deadlift', 'wger:1750', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('1668a816-22e1-47f3-a410-ca97555d8870', 'Extension du dos machine', 'Lombaires', '🔙', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=iSIFVCzzNOY', '{"setup": ["Asseyez-vous sur la machine, dos contre le coussin mobile.", "Calez les pieds sur les repose-pieds.", "Réglez la machine pour que les hanches soient à environ 90 degrés."], "movement": ["Poussez le coussin vers l''arrière en contractant les lombaires.", "Maintenez la position une seconde en extension.", "Revenez lentement en position initiale sans relâcher la tension."], "breathing": ["Expirez en poussant vers l''arrière.", "Inspirez en revenant."], "common_mistakes": ["Aller trop loin en hyperextension du dos.", "Faire le mouvement trop rapidement.", "Utiliser une charge trop lourde."]}', 'extension-du-dos-machine.png', 'machine', 'Hyperextensions', 'wger:301', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('dbea7825-931e-4fd6-bccc-078be70de920', 'Crunch à genoux poulie', 'Abdos', '🔥', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=NJQROeaBiVE', '{"setup": ["Agenouillez-vous sous la poulie haute, face à la machine.", "Saisissez la corde et placez les mains de chaque côté de la tête.", "Gardez les hanches fixes au-dessus des genoux."], "movement": ["Enroulez le buste vers le bas en contractant fortement les abdominaux.", "Rapprochez les coudes des genoux sans bouger les hanches.", "Remontez lentement en résistant à la charge."], "breathing": ["Expirez en enroulant le buste.", "Inspirez en remontant."], "common_mistakes": ["Tirer avec les bras au lieu des abdominaux.", "Bouger les hanches pour tricher.", "Ne pas enrouler le dos (flexion du tronc insuffisante).", "S''asseoir sur les talons au lieu de rester droit."]}', 'crunch-a-genoux-poulie.png', 'cable', 'Crunches With Cable', 'wger:173', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 'Développé couché', 'Pectoraux', '🏋️', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=0cXAp6WhSj4', '{"setup": ["Allongez-vous sur le banc, yeux sous la barre.", "Saisissez la barre un peu plus large que les épaules.", "Serrez les omoplates et posez les pieds à plat au sol."], "movement": ["Décrochez la barre et descendez-la vers le bas des pectoraux.", "Gardez les coudes à environ 45 degrés du corps.", "Poussez la barre vers le haut jusqu''à l''extension des bras."], "breathing": ["Inspirez en descendant la barre.", "Expirez en poussant."], "common_mistakes": ["Rebondir la barre sur la poitrine.", "Écarter les coudes à 90 degrés (stresse les épaules).", "Décoller les fesses du banc.", "Ne pas serrer les omoplates."]}', 'developpe-couche.png', 'barbell', 'Bench Press', 'wger:73', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('676c14b2-e6df-483f-8ecc-c305c81a8c88', 'Tirage latéral prise large', 'Dos', '🚣', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=lueEJGjTuPQ', '{"setup": ["Asseyez-vous face à la machine, cuisses calées sous les rouleaux.", "Saisissez la barre large en pronation (paumes vers l''avant).", "Gardez le buste droit et la poitrine sortie."], "movement": ["Tirez la barre vers le haut de la poitrine en dirigeant les coudes vers le bas.", "Serrez les omoplates en fin de mouvement.", "Remontez la barre lentement bras quasi tendus."], "breathing": ["Expirez en tirant la barre vers vous.", "Inspirez en remontant la barre."], "common_mistakes": ["Tirer la barre derrière la nuque (danger pour les épaules).", "Se pencher excessivement en arrière.", "Tirer uniquement avec les bras sans engager les dorsaux.", "Verrouiller les coudes en haut du mouvement."]}', 'tirage-lateral-prise-large.png', 'cable', 'Lat Pulldown Wide Grip', 'wger:1697', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('5f3407a5-1e11-423d-82dd-e4c306e19c5d', 'Pec Deck bras tendus', 'Pectoraux', '🦅', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=iaFzPXaPLHo', '{"setup": ["Asseyez-vous sur la machine, dos bien plaqué contre le dossier.", "Saisissez les poignées bras tendus à hauteur de poitrine.", "Réglez le siège pour aligner les bras avec le milieu des pectoraux."], "movement": ["Rapprochez les poignées devant vous en serrant les pectoraux.", "Maintenez la contraction une seconde, bras quasi tendus.", "Revenez lentement sans dépasser l''alignement des épaules."], "breathing": ["Expirez en fermant les bras.", "Inspirez en les ouvrant."], "common_mistakes": ["Décoller le dos du dossier.", "Fléchir les coudes au lieu de garder les bras tendus.", "Ouvrir les bras trop loin en arrière."]}', 'pec-deck-bras-tendus.png', 'machine', 'Pec Deck', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('bdc6cb44-7b36-4686-b01f-272bd8d2f215', 'Extension triceps corde', 'Triceps', '💪', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=5Yv-2CCMqxM', '{"setup": ["Debout face à la poulie haute, saisissez la corde à deux mains.", "Gardez les coudes collés au corps, avant-bras parallèles au sol.", "Pieds largeur d''épaules, genoux légèrement fléchis."], "movement": ["Poussez la corde vers le bas en tendant les bras.", "Écartez les extrémités de la corde en bas du mouvement.", "Remontez lentement jusqu''à ce que les avant-bras soient parallèles au sol."], "breathing": ["Expirez en poussant vers le bas.", "Inspirez en remontant."], "common_mistakes": ["Décoller les coudes du corps.", "Pencher le buste vers l''avant pour tricher.", "Remonter les mains plus haut que la position de départ.", "Utiliser un poids trop lourd qui empêche l''extension complète."]}', 'extension-triceps-corde.png', 'cable', 'Tricep Rope Pushdowns', 'wger:1900', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('bceeb967-21c2-4ce3-a601-c1059e06e3a7', 'Curls stricts barre', 'Biceps', '🦾', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=rXfGNkxUZks', '{"setup": ["Debout, pieds largeur d''épaules, barre en mains, paumes vers l''avant.", "Dos droit, épaules en arrière, coudes le long du corps.", "Gardez le corps parfaitement immobile."], "movement": ["Fléchissez les coudes pour monter la barre vers les épaules.", "Gardez les coudes fixes et le dos droit, sans tricher.", "Redescendez lentement jusqu''à l''extension complète des bras."], "breathing": ["Expirez en montant la barre.", "Inspirez en redescendant."], "common_mistakes": ["Balancer le buste d''avant en arrière.", "Avancer les coudes pour faciliter la montée.", "Descendre trop vite sans phase excentrique.", "Utiliser un poids trop lourd qui force à tricher."]}', 'curls-stricts-barre.png', 'barbell', 'Biceps Curls With Barbell', 'wger:91', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('83175099-81bc-418f-abb2-16ba49ed6363', 'Extension de jambe machine', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=gI0cn4DMFFI', '{"setup": ["Asseyez-vous sur la machine, dos collé au dossier.", "Placez le coussin juste au-dessus des chevilles.", "Alignez l''axe de rotation de la machine avec vos genoux."], "movement": ["Tendez les jambes en contractant les quadriceps.", "Maintenez la contraction une seconde en haut.", "Redescendez lentement sans laisser retomber la charge."], "breathing": ["Expirez en tendant les jambes.", "Inspirez en redescendant."], "common_mistakes": ["Donner un élan pour soulever la charge.", "Décoller les fesses du siège.", "Verrouiller brutalement les genoux en extension.", "Descendre trop vite sans contrôle."]}', 'extension-de-jambe-machine.png', 'machine', 'Leg Extension', 'wger:369', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('2a02f529-f497-4bb7-8737-3c9ee40341db', 'Leg Curl assis', 'Ischios', '🦵', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=Ne5MBQdvUwA', '{"setup": ["Asseyez-vous sur la machine, dos contre le dossier.", "Placez les chevilles devant le rouleau inférieur.", "Calez les cuisses sous le coussin de maintien."], "movement": ["Fléchissez les genoux pour ramener les talons sous les cuisses.", "Maintenez la contraction des ischio-jambiers une seconde.", "Remontez lentement sans tendre complètement les jambes."], "breathing": ["Expirez en fléchissant les jambes.", "Inspirez en revenant."], "common_mistakes": ["Lever les hanches du siège pendant l''effort.", "Utiliser l''élan pour descendre la charge.", "Relâcher trop vite en phase de retour.", "Cambrer le bas du dos."]}', 'leg-curl-assis.png', 'machine', 'Leg Curls Sitting', 'wger:366', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('0703d417-1ad6-4e15-a2b4-002ea7ece381', 'Extension mollet machine', 'Mollets', '🦶', true, '2026-12-31 11:22:05.591788+07', 'https://www.youtube.com/watch?v=SVmM6a0dHGU', '{"setup": ["Asseyez-vous sur la machine à mollets, genoux sous les coussinets.", "Placez l''avant des pieds sur la plateforme, talons dans le vide.", "Gardez le dos droit et les mains sur les poignées."], "movement": ["Poussez sur les orteils pour lever les talons le plus haut possible.", "Maintenez la contraction en haut pendant 2 secondes.", "Redescendez lentement les talons sous le niveau de la plateforme."], "breathing": ["Expirez en montant les talons.", "Inspirez en redescendant."], "common_mistakes": ["Faire des mouvements rapides et saccadés.", "Ne pas descendre assez bas pour étirer le mollet.", "Utiliser l''élan au lieu de contrôler la charge."]}', 'extension-mollet-machine.png', 'machine', 'Seated Calf Raise', 'wger:1365', NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 'Pompes', 'Pectoraux', '🏋️', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Push-ups', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 'Tractions', 'Dos', '🚣', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Pull-ups', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 'Dips', 'Triceps', '💪', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Dips', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('6b5ade72-7789-43f8-9179-0da9d8e513e7', 'Squat barre', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'barbell', 'Barbell Squat', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 'Squat au poids du corps', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Bodyweight Squat', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('c8c93278-3f35-4101-a1f9-65882b9c184c', 'Fentes haltères', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Dumbbell Lunges', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 'Crunchs', 'Abdos', '🔥', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Crunches', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 'Développé haltères', 'Pectoraux', '🏋️', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Dumbbell Bench Press', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('6f342c01-02b2-402b-a858-1e245db9bb73', 'Rowing haltère', 'Dos', '🚣', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Dumbbell Row', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('8fe89af4-833d-42bc-a427-bb2face6163d', 'Développé épaules haltères', 'Épaules', '🙆', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Dumbbell Shoulder Press', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 'Curl marteau haltères', 'Biceps', '💪', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Hammer Curl', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e92b912e-c7fb-43b0-b61e-14ae288ac95f', 'Extension triceps haltère', 'Triceps', '💪', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'dumbbell', 'Dumbbell Triceps Extension', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('13543f16-6735-4383-83db-073e2dde07a0', 'Soulevé de terre', 'Dos', '🏋️', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'barbell', 'Deadlift', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('696af892-a936-4f6e-b76a-6115ea1af8e6', 'Hip Thrust', 'Fessiers', '🍑', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'barbell', 'Hip Thrust', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e2b9520e-98f5-42a1-8830-60d716a648cb', 'Élévation mollet debout', 'Mollets', '🦶', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Standing Calf Raise', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e26f80e4-7cd4-4e3f-8d62-8c30cec1e1d5', 'Burpee', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Burpee', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('6c15d70b-b4df-4022-bdce-17cf6563f517', 'Squats sautés', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Squat Jump', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('654e3d2c-e9e3-4020-b34c-f8fda6f952fb', 'Jumping jacks', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Jumping Jacks', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('06c4ba3c-455a-4293-8d9a-81e3ab31a03a', 'Pompes sur les genoux', 'Pectoraux', '🏋️', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Knee Push-Up', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('c0b6e857-cb36-4a47-a236-2ae321a87ff4', 'Pompes prise serrée (Diamant)', 'Triceps', '💪', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Diamond Push-Ups', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('d66bf0a6-eef1-4627-bb03-63d0e1fb2185', 'Crunchs bicyclette', 'Abdos', '🔥', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Bicycle Crunch', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('766d46e5-6c41-4240-88b4-7228c9f7a085', 'Gainage shoulder tap', 'Abdos', '🔥', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Plank Shoulder Tap', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('20b95c55-d286-4b9c-9e74-c75280f37330', 'Bird dog', 'Abdos', '🔥', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Bird Dog', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('7d91b099-565d-427c-8406-f47ebaa71b84', 'Dead bug', 'Abdos', '🔥', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Dead Bug', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('a3416577-6e26-4f36-bab6-b2c0e1e61b85', 'Squat pistol box', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Box Pistol Squat', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('e68427c0-77d9-4bc0-8486-7f618074b985', 'Pont fessier unipodal', 'Fessiers', '🍑', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Single Leg Glute Bridge', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('d810b552-e5a8-4348-a050-269a68bbd22d', 'Montées de genoux avec skip', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'High Knee Skips', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('f1c50b3e-d44d-479b-a169-4d65dbd54908', 'Step Up', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Step Up', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('66ef7a86-a1a1-4c5e-80ea-05e8dae9c54f', 'Pont fessier', 'Fessiers', '🍑', true, '2026-12-31 11:22:05.802224+07', NULL, NULL, NULL, 'bodyweight', 'Glute Bridge', NULL, NULL, NULL, NULL, NULL, 'reps', NULL, NULL, NULL, NULL, NULL),
	('0f49a294-f9ce-4eb2-a258-68a98b5170e7', 'Gainage planche', 'Abdos', '🔥', true, '2026-12-31 11:22:05.592949+07', NULL, NULL, NULL, 'bodyweight', 'Plank', NULL, NULL, NULL, NULL, NULL, 'duration', 30, NULL, NULL, NULL, NULL),
	('cc29fb5f-460c-4710-957d-839f9c37aade', 'Gainage planche latérale', 'Abdos', '🔥', true, '2026-12-31 11:22:05.885271+07', NULL, NULL, NULL, 'bodyweight', 'Side Plank', NULL, NULL, NULL, NULL, NULL, 'duration', 30, NULL, NULL, NULL, NULL),
	('98aca108-32bd-48ed-b5f7-a56f9d6a8df3', 'Hollow hold', 'Abdos', '🔥', true, '2026-12-31 11:22:05.885271+07', NULL, NULL, NULL, 'bodyweight', 'Hollow Hold', NULL, NULL, NULL, NULL, NULL, 'duration', 30, NULL, NULL, NULL, NULL),
	('4a32eebf-06e4-408f-b50f-0377b83cda77', 'Chaise au mur', 'Quadriceps', '🦵', true, '2026-12-31 11:22:05.885271+07', NULL, NULL, NULL, 'bodyweight', 'Wall Sit', NULL, NULL, NULL, NULL, NULL, 'duration', 30, NULL, NULL, NULL, NULL),
	('195611ed-05e1-4480-86f5-df857949ee22', 'L-sit', 'Abdos', '🔥', true, '2026-12-31 11:22:05.885271+07', NULL, NULL, NULL, 'bodyweight', 'L-Sit', NULL, NULL, NULL, NULL, NULL, 'duration', 20, NULL, NULL, NULL, NULL);


















INSERT INTO public.exercise_alternatives VALUES
	('3bec9f5f-55cf-4e51-a54b-11b38fbbb24d', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 'home'),
	('7ccccede-5bcf-42ee-845c-82b623cf5bbb', '05cd8d6c-f135-49d8-81ba-88829337965d', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 'home'),
	('ae4e4c05-8f14-46ff-9c38-c2ff4b3e80c0', '5f3407a5-1e11-423d-82dd-e4c306e19c5d', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 'home'),
	('283dc31a-3b06-465c-b97b-2bdb9f607090', '676c14b2-e6df-483f-8ecc-c305c81a8c88', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 'home'),
	('f257d64f-36aa-4bec-8fdf-c3eabf5bf288', 'e7d57068-ff89-41bc-8314-7302bef90176', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 'home'),
	('aecf98e7-bd2b-4079-87e9-3c9438f2c72a', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 'home'),
	('1044c779-ac45-4c19-b13d-0dd25e9de2fb', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 'home'),
	('0b124dab-c84c-4c9a-b7f3-f5d12681cc8d', '91e4d4d8-4a12-48b3-8952-15441eb420e9', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 'home'),
	('7cd2ae9a-fef9-4a5d-87c1-70697f620ebd', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 'home'),
	('a19181d5-a361-4aae-9819-f4e00f47db2e', 'dbea7825-931e-4fd6-bccc-078be70de920', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 'home'),
	('2eb7ed0d-6fc7-4c70-b2c5-7e6d078e5194', '1668a816-22e1-47f3-a410-ca97555d8870', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 'home'),
	('31ca28f7-aa95-4d8c-8d5d-ed2eae97bdd8', '07449a45-3f43-4d4b-a935-fdae9dfa459d', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 'home'),
	('97f1c898-6de7-42a7-bc34-be3e0f5649c3', '83175099-81bc-418f-abb2-16ba49ed6363', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 'home'),
	('78b54a00-6c11-4384-93b4-6c67fe1462b4', '33f779c5-50b5-4477-bab3-10b6589822f2', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 'home'),
	('5ff965fd-a701-4970-8d2c-7b5eff9edca1', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 'home'),
	('c8054d08-ed8f-4f9e-ae77-b32d480aed4b', '6b5ade72-7789-43f8-9179-0da9d8e513e7', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 'home'),
	('fbc7d373-e16d-4209-baf2-433befe980bd', '13543f16-6735-4383-83db-073e2dde07a0', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 'home'),
	('f0a4d317-8528-4e2f-9611-a3024ea0ceaa', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 'home'),
	('b11bff25-6034-4432-93f9-0b0f2d51d92e', '2a02f529-f497-4bb7-8737-3c9ee40341db', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 'home'),
	('2978b81e-b63d-4223-a604-83ac3b6ae733', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 'minimal'),
	('c8216e97-3d13-4259-9a7a-8fd6fa8f06d9', '13543f16-6735-4383-83db-073e2dde07a0', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 'minimal'),
	('0d13a966-5db2-4e1f-9ca6-9e6cec4100e6', '2a02f529-f497-4bb7-8737-3c9ee40341db', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 'minimal'),
	('75f144d1-c1b8-4f17-8ce5-a4adc9e1df0d', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 'minimal'),
	('925f29dc-d79e-47b3-addb-b20aac414b64', '05cd8d6c-f135-49d8-81ba-88829337965d', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 'minimal'),
	('6fc8dbdd-d280-45dc-83a6-4ac16d06be80', '5f3407a5-1e11-423d-82dd-e4c306e19c5d', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 'minimal'),
	('59f5cbeb-d43f-4017-8856-c238db6b9b09', '676c14b2-e6df-483f-8ecc-c305c81a8c88', '6f342c01-02b2-402b-a858-1e245db9bb73', 'minimal'),
	('1d38f553-4961-4692-ae01-9dcc9af8ba1f', 'e7d57068-ff89-41bc-8314-7302bef90176', '6f342c01-02b2-402b-a858-1e245db9bb73', 'minimal'),
	('ab6a2bda-ab37-42cd-801e-b9d3b66e7cfa', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', '6f342c01-02b2-402b-a858-1e245db9bb73', 'minimal'),
	('ff46c03e-ce93-417c-bcda-ae13c3c630d2', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 'e92b912e-c7fb-43b0-b61e-14ae288ac95f', 'minimal'),
	('52edc356-651c-4be2-a6ac-5b43cf63e83c', '91e4d4d8-4a12-48b3-8952-15441eb420e9', 'e92b912e-c7fb-43b0-b61e-14ae288ac95f', 'minimal'),
	('d533555e-0eec-4790-9eee-8b6067820383', 'bceeb967-21c2-4ce3-a601-c1059e06e3a7', '6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 'minimal'),
	('63b1c5ab-6949-4040-9e17-b65d147993c2', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 'minimal'),
	('550bb582-dc37-4580-bf3d-a395a8320bb9', 'dbea7825-931e-4fd6-bccc-078be70de920', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 'minimal'),
	('4df8cfeb-8d80-48fa-baca-2c53cc4d62bc', '1668a816-22e1-47f3-a410-ca97555d8870', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 'minimal'),
	('2e358fbc-65d2-47cc-9bc5-2b2e276883b9', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 'minimal'),
	('08c69da9-2878-46d8-86ed-bc6c0476fa2c', '83175099-81bc-418f-abb2-16ba49ed6363', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 'minimal'),
	('c4b3201a-b9b2-4882-9d13-358de742bb3c', '33f779c5-50b5-4477-bab3-10b6589822f2', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 'minimal'),
	('04a8a17b-d018-40de-9c18-23f34ef9e97d', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 'minimal');


















INSERT INTO public.template_days VALUES
	('44991b81-952a-4475-a636-738d49696ad3', '8beab146-18d6-449b-a268-dbc8659354f1', 'Push Focus', 1, 'Chest, triceps, quads, core', 0),
	('6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', '8beab146-18d6-449b-a268-dbc8659354f1', 'Pull Focus', 2, 'Back, biceps, quads, calves', 1),
	('e7f10a31-a182-4707-af97-cdb1645e8e13', '8beab146-18d6-449b-a268-dbc8659354f1', 'Mixed', 3, 'Full body — high rep conditioning', 2),
	('cf940f05-03b5-4f71-93f4-1e05326e8fd5', '42bf80d2-1513-450e-a327-d1534d9fd044', 'Upper Push', 1, 'Chest, shoulders, triceps', 0),
	('7dfa9ca7-a91e-4220-80ef-a37e671eae21', '42bf80d2-1513-450e-a327-d1534d9fd044', 'Lower Body', 2, 'Quads, glutes, calves, core', 1),
	('66e81c21-a4f1-427a-bda7-9d1f1f67a461', '42bf80d2-1513-450e-a327-d1534d9fd044', 'Upper Pull', 3, 'Back, biceps, traps', 2),
	('84372bdf-5de1-4a19-a5d2-a38f953f7cd7', '340cc6e8-6d9b-422e-a599-ea2c5dc88b28', 'Squat + Bench', 1, 'Quads, chest, back, shoulders', 0),
	('1f85375c-8c80-4305-92cd-6672ade9654f', '340cc6e8-6d9b-422e-a599-ea2c5dc88b28', 'Deadlift + OHP', 2, 'Posterior chain, shoulders, arms', 1),
	('28fc2781-f956-4f05-b249-2ab471830aa9', '340cc6e8-6d9b-422e-a599-ea2c5dc88b28', 'Squat + Row', 3, 'Quads, back, chest, hamstrings', 2),
	('c3b41cf0-d767-4d02-9340-9a13a69db4dc', '1e1c9e3b-1b8e-4bf3-9e67-e28e3f71b874', 'Upper', 1, 'Chest, back, shoulders, arms', 0),
	('9b70efae-28b6-4c49-8d62-197cca0748db', '1e1c9e3b-1b8e-4bf3-9e67-e28e3f71b874', 'Lower', 2, 'Quads, hamstrings, calves, core', 1),
	('d061c471-0000-4560-a6dc-09024f0860b5', '1e1c9e3b-1b8e-4bf3-9e67-e28e3f71b874', 'Full Body', 3, 'Total body — isolation focus', 2),
	('f8571c7e-73ae-487c-a1ed-f73cf43333ab', 'f3d60cfe-c32e-4e9d-92f5-93125ea46c4c', 'Quad Dominant', 1, 'Quads, glutes, calves', 0),
	('d0fb19f2-8681-47b8-b68c-207ac1e41836', 'f3d60cfe-c32e-4e9d-92f5-93125ea46c4c', 'Upper Maintenance', 2, 'Chest, back, shoulders, core', 1),
	('cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', 'f3d60cfe-c32e-4e9d-92f5-93125ea46c4c', 'Hip & Hamstring', 3, 'Hamstrings, glutes, calves', 2),
	('d80c3de8-201d-4c6a-86ec-7ca53cac38f9', 'e95cac75-6f77-4335-9dfd-98ecb6e34536', 'Push', 1, 'Chest, shoulders, triceps', 0),
	('5ce16e7c-2415-4e20-ac5f-5feb30308544', 'e95cac75-6f77-4335-9dfd-98ecb6e34536', 'Lower', 2, 'Quads, hamstrings, calves, core', 1),
	('02ebf02c-cfc7-4342-8fc6-682ebc35673f', 'e95cac75-6f77-4335-9dfd-98ecb6e34536', 'Pull', 3, 'Back, biceps, traps', 2),
	('4a2a108d-936d-4c9c-8d62-1a59b0aac238', '403295a2-4762-454e-ac70-236b798fa85d', 'Full Body A', 1, 'Full body — press focus', 0),
	('ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '403295a2-4762-454e-ac70-236b798fa85d', 'Full Body B', 2, 'Full body — hinge focus', 1),
	('073d5996-aac8-47ad-a7eb-43d6c52708b7', '403295a2-4762-454e-ac70-236b798fa85d', 'Full Body C', 3, 'Full body — unilateral focus', 2),
	('fdfbc080-2056-4c07-ae72-3301b0a78d4c', '8c70825f-a194-4047-adc5-32cbbaf07a26', 'Upper A', 1, 'Chest, back, shoulders, arms', 0),
	('73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '8c70825f-a194-4047-adc5-32cbbaf07a26', 'Lower A', 2, 'Quads, hamstrings, calves, core', 1),
	('6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '8c70825f-a194-4047-adc5-32cbbaf07a26', 'Upper B', 3, 'Chest, back, shoulders, arms', 2),
	('fdfa2e9e-55e6-4469-b092-0eda4645e007', '8c70825f-a194-4047-adc5-32cbbaf07a26', 'Lower B', 4, 'Quads, hamstrings, calves, core', 3),
	('0c2c6bb9-2555-41e9-b003-27ba922a5081', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Push', 1, 'Chest, shoulders, triceps', 0),
	('ad0aad58-0913-402a-9f92-fb807871b1ab', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Pull', 2, 'Back, biceps, rear delts', 1),
	('b1cfafa3-b9f7-43a4-96b2-e00a47217546', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Legs', 3, 'Quads, hamstrings, calves, core', 2),
	('ec8b0eea-3fb7-4554-9f69-d55ccff4495a', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Push B', 4, 'Chest, shoulders, triceps', 3),
	('5126063c-27ed-432d-9e98-6ee31e3c8783', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Pull B', 5, 'Back, biceps, rear delts', 4),
	('41082da7-244a-459b-8719-6ea1080fa9c8', 'bdfc14d3-250d-4190-ad3f-532ee9425be1', 'Legs B', 6, 'Quads, hamstrings, calves, core', 5),
	('992c4086-4310-46dd-889d-889b83e7fc89', 'df6e98d2-3b9f-4fcc-a44d-dee45405a95f', 'GZCLP Day A', 1, 'Squat + bench focus', 0),
	('2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', 'df6e98d2-3b9f-4fcc-a44d-dee45405a95f', 'GZCLP Day B', 2, 'Deadlift + OHP focus', 1),
	('9529fe9d-7c9e-4afb-b1c6-b13984c659a3', 'df6e98d2-3b9f-4fcc-a44d-dee45405a95f', 'GZCLP Day C', 3, 'Squat + bench variation', 2),
	('55882e74-e897-4597-b5e1-f2f962207267', '3570940a-fade-4798-adbd-de3cc8edb451', 'Upper Circuit', 1, 'Upper body endurance', 0),
	('7e78d9da-5dca-4e8e-8d15-8238e24d8211', '3570940a-fade-4798-adbd-de3cc8edb451', 'Lower Circuit', 2, 'Lower body endurance', 1),
	('16232f24-98c9-443c-b774-bdc56baa810a', '3570940a-fade-4798-adbd-de3cc8edb451', 'Full Body Circuit', 3, 'Total body conditioning', 2),
	('30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '3570940a-fade-4798-adbd-de3cc8edb451', 'Conditioning', 4, 'Mixed endurance + core', 3);



INSERT INTO public.template_exercises VALUES
	('4406bb0e-8253-4474-a568-7a2f0246ab8e', '44991b81-952a-4475-a636-738d49696ad3', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 4, '10-15', 60, 0),
	('6be5b981-6e2b-48fb-b7ee-5cd35322ed27', '44991b81-952a-4475-a636-738d49696ad3', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 4, '15-20', 60, 1),
	('821b99f9-418b-4c6d-a745-a24e90325d74', '44991b81-952a-4475-a636-738d49696ad3', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 3, '8-12', 60, 2),
	('9d8a67f8-dc85-4d95-a703-d0bf3bc73c8c', '44991b81-952a-4475-a636-738d49696ad3', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 45, 3),
	('8cc8d6d8-60cf-41d4-afc9-97d35e849fa7', '44991b81-952a-4475-a636-738d49696ad3', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 4),
	('1b6f218c-f5e4-487f-9578-2e5ec1c7e723', '6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 4, '6-10', 90, 0),
	('8cb9e9cb-3db7-4392-b5a9-b6f0e1348bd6', '6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 4, '15-20', 60, 1),
	('cbb8c749-42ef-42cc-b28b-0991f6e57d8a', '6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '10-15', 60, 2),
	('5b5a8b1b-9920-4d9f-8464-28e3bdc85480', '6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 3, '15-20', 45, 3),
	('30b13427-afa6-4a2b-9ca1-81c3562e9049', '6a3f7ebf-1ee2-4ae6-92d6-dfadbef4c5c6', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 45, 4),
	('ab6c7a9b-c443-40ad-ae08-cc3f8dfd6943', 'e7f10a31-a182-4707-af97-cdb1645e8e13', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 4, '20-25', 45, 0),
	('f3d031ac-0c72-4964-b65a-84157c18c23a', 'e7f10a31-a182-4707-af97-cdb1645e8e13', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 3, '6-10', 90, 1),
	('5ee1326f-68a3-410d-bc3d-48e52d164155', 'e7f10a31-a182-4707-af97-cdb1645e8e13', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 3, '8-12', 60, 2),
	('420b397b-0063-4566-aa4f-aab1a2eb34ef', 'e7f10a31-a182-4707-af97-cdb1645e8e13', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 3),
	('bdcd169a-d02e-4602-9368-670678eda724', 'e7f10a31-a182-4707-af97-cdb1645e8e13', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 3, '20-25', 45, 4),
	('435101b4-94d3-44c9-9ab6-623ae1abc70c', 'cf940f05-03b5-4f71-93f4-1e05326e8fd5', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 4, '8-12', 90, 0),
	('8a665cc3-0ccc-452a-bf8f-d9af46446574', 'cf940f05-03b5-4f71-93f4-1e05326e8fd5', '8fe89af4-833d-42bc-a427-bb2face6163d', 3, '8-12', 90, 1),
	('ad99ede1-75e6-475f-bd67-652b12a8a766', 'cf940f05-03b5-4f71-93f4-1e05326e8fd5', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 2),
	('49757f47-99c6-4bbf-9d7f-3dfcd9c0dcbe', 'cf940f05-03b5-4f71-93f4-1e05326e8fd5', 'e92b912e-c7fb-43b0-b61e-14ae288ac95f', 3, '10-12', 60, 3),
	('75bb59ab-df30-4ea1-b468-afc527788e65', 'cf940f05-03b5-4f71-93f4-1e05326e8fd5', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '12-15', 60, 4),
	('ee910d16-7f25-4211-8dca-b448a84dfcee', '7dfa9ca7-a91e-4220-80ef-a37e671eae21', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 4, '10-12', 90, 0),
	('a3caf5ca-c6ca-4434-89b5-eea5e50a3f2e', '7dfa9ca7-a91e-4220-80ef-a37e671eae21', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 4, '15-20', 60, 1),
	('0cfd5197-e714-409a-98dd-0e530ca8c3be', '7dfa9ca7-a91e-4220-80ef-a37e671eae21', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 4, '15-20', 45, 2),
	('eb4f7b31-6889-4385-a8f2-e6bab6585510', '7dfa9ca7-a91e-4220-80ef-a37e671eae21', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 45, 3),
	('23ea9e08-ffd1-4f48-8a19-075dc120a096', '7dfa9ca7-a91e-4220-80ef-a37e671eae21', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 4),
	('d010059a-46df-4790-b8cc-a059853666a8', '66e81c21-a4f1-427a-bda7-9d1f1f67a461', '6f342c01-02b2-402b-a858-1e245db9bb73', 4, '8-12', 90, 0),
	('7e87281c-7003-4cb5-b698-13beb6ee405b', '66e81c21-a4f1-427a-bda7-9d1f1f67a461', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 3, '6-10', 90, 1),
	('6b264957-8978-46bd-aff6-2bd771819dee', '66e81c21-a4f1-427a-bda7-9d1f1f67a461', '6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 3, '10-12', 60, 2),
	('99c30686-0dea-421c-8fc5-16032b03f992', '66e81c21-a4f1-427a-bda7-9d1f1f67a461', '2d6dc208-5ed7-44f1-afaf-0a1435b880c1', 3, '10-12', 60, 3),
	('74fa5be4-b79e-4adb-bb43-a831fa5188d9', '66e81c21-a4f1-427a-bda7-9d1f1f67a461', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 3, '8-12', 60, 4),
	('b384776b-1c05-41de-a801-92f8f52d359c', '84372bdf-5de1-4a19-a5d2-a38f953f7cd7', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 5, '3-5', 180, 0),
	('329b27a6-a834-4381-9a27-f026b6aace0a', '84372bdf-5de1-4a19-a5d2-a38f953f7cd7', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 5, '3-5', 180, 1),
	('add05219-7763-4211-96dd-b0e55d80a136', '84372bdf-5de1-4a19-a5d2-a38f953f7cd7', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '6-8', 120, 2),
	('eeeaa090-d069-4e35-b68a-82716ee1f7d6', '84372bdf-5de1-4a19-a5d2-a38f953f7cd7', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '10-12', 60, 3),
	('28609449-1f11-45de-8821-539c9362ff98', '84372bdf-5de1-4a19-a5d2-a38f953f7cd7', 'dbea7825-931e-4fd6-bccc-078be70de920', 3, '10-15', 60, 4),
	('7a1b1bb9-8c27-49ec-ada8-bd0e68f4f7a5', '1f85375c-8c80-4305-92cd-6672ade9654f', '13543f16-6735-4383-83db-073e2dde07a0', 5, '3-5', 180, 0),
	('1ac4ae94-23dc-45a0-add5-84fcb83c010e', '1f85375c-8c80-4305-92cd-6672ade9654f', '861f2c4d-939a-48c1-88a3-01f652db30c4', 5, '3-5', 150, 1),
	('9199f5ef-4404-4438-bd6c-9a92c51de9ce', '1f85375c-8c80-4305-92cd-6672ade9654f', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 3, '6-8', 120, 2),
	('deefff67-fce0-43ba-b476-4a9f85c93ea5', '1f85375c-8c80-4305-92cd-6672ade9654f', 'bceeb967-21c2-4ce3-a601-c1059e06e3a7', 3, '8-10', 60, 3),
	('87efed9e-ea23-49b6-8677-5de5ead3021c', '1f85375c-8c80-4305-92cd-6672ade9654f', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '8-10', 60, 4),
	('5bd104b7-294d-43c2-adb4-3976c329823a', '28fc2781-f956-4f05-b249-2ab471830aa9', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 5, '3-5', 180, 0),
	('dd809f4a-6d42-448c-8939-c5e1ad7e4faf', '28fc2781-f956-4f05-b249-2ab471830aa9', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 5, '5-8', 150, 1),
	('b86abe49-fc1b-4935-88ae-8aa2eb2170d1', '28fc2781-f956-4f05-b249-2ab471830aa9', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 3, '8-10', 90, 2),
	('55763aa2-40ed-4bb9-90c8-ed4966409b01', '28fc2781-f956-4f05-b249-2ab471830aa9', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '8-10', 90, 3),
	('b8a1c25e-af4a-4987-a188-8bf35601aaf3', '28fc2781-f956-4f05-b249-2ab471830aa9', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 60, 4),
	('807a541e-f750-424a-b105-2b634728a4dc', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', '05cd8d6c-f135-49d8-81ba-88829337965d', 3, '10-12', 60, 0),
	('a28c7ece-2e03-4510-89b8-35eeda7f3be8', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 3, '10-12', 60, 1),
	('586ed775-97bb-417c-a6a6-f257c4b29a96', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', '8fe89af4-833d-42bc-a427-bb2face6163d', 3, '10-12', 60, 2),
	('b98b8286-05b1-4277-88b5-10488bd554c8', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '10-12', 60, 3),
	('79f3b8c6-1505-4e20-8207-58e25af083c4', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '12-15', 60, 4),
	('fe246af0-16a9-46ef-b339-3b019a036e37', 'c3b41cf0-d767-4d02-9340-9a13a69db4dc', '014f11c3-ed6b-4341-8427-40c2f3bbd265', 3, '12-15', 60, 5),
	('8d2bb59d-5f29-45a8-80bf-f44fc7ee0454', '9b70efae-28b6-4c49-8d62-197cca0748db', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 4, '10-12', 90, 0),
	('8338f313-a40a-47e0-9e9a-9521275b16c9', '9b70efae-28b6-4c49-8d62-197cca0748db', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '10-12', 60, 1),
	('8323454f-e174-4557-a22b-5c94b1999922', '9b70efae-28b6-4c49-8d62-197cca0748db', '83175099-81bc-418f-abb2-16ba49ed6363', 3, '12-15', 60, 2),
	('9305c395-f169-4c22-beba-39052acd9d81', '9b70efae-28b6-4c49-8d62-197cca0748db', '33f779c5-50b5-4477-bab3-10b6589822f2', 4, '12-15', 60, 3),
	('105f0c7a-44b7-4760-90b1-e438d97f0a73', '9b70efae-28b6-4c49-8d62-197cca0748db', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', 3, '12-15', 60, 4),
	('4d2871e5-9d6f-48be-8074-35a8fa084d94', 'd061c471-0000-4560-a6dc-09024f0860b5', '5f3407a5-1e11-423d-82dd-e4c306e19c5d', 3, '10-12', 60, 0),
	('78fbf26d-4a87-49d4-9ed2-271c41f723f4', 'd061c471-0000-4560-a6dc-09024f0860b5', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 3, '10-12', 60, 1),
	('23fc1d12-f8e6-42d7-affb-0f957c223d68', 'd061c471-0000-4560-a6dc-09024f0860b5', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '12-15', 90, 2),
	('fad579b8-68ed-45c8-8a60-12c994b5e9e3', 'd061c471-0000-4560-a6dc-09024f0860b5', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('1f8e5419-a9d8-4541-8601-c13730135fa4', 'd061c471-0000-4560-a6dc-09024f0860b5', '03437f4d-7863-45d2-b123-ebd88d4c73c9', 3, '12-15', 60, 4),
	('b31c76b2-1eba-43c7-8919-0370e041ab0b', 'd061c471-0000-4560-a6dc-09024f0860b5', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 5),
	('153bc11a-1aa4-4661-854d-17b1d1181464', 'f8571c7e-73ae-487c-a1ed-f73cf43333ab', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 4, '6-8', 120, 0),
	('0ccf7efa-db2a-4ac7-9dc5-857b9265b0b9', 'f8571c7e-73ae-487c-a1ed-f73cf43333ab', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '10-12', 90, 1),
	('4e8d04b7-2895-4a7b-8540-cb1a9e64828c', 'f8571c7e-73ae-487c-a1ed-f73cf43333ab', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 3, '10-12', 90, 2),
	('ab596f5f-daaa-445d-9e39-a55696672c46', 'f8571c7e-73ae-487c-a1ed-f73cf43333ab', '83175099-81bc-418f-abb2-16ba49ed6363', 3, '12-15', 60, 3),
	('53812612-4e33-418a-8078-93dab5b0ae22', 'f8571c7e-73ae-487c-a1ed-f73cf43333ab', '33f779c5-50b5-4477-bab3-10b6589822f2', 4, '12-15', 60, 4),
	('78c649f6-1cb4-4533-90f6-68d68b88ce3d', 'd0fb19f2-8681-47b8-b68c-207ac1e41836', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 3, '8-10', 90, 0),
	('a284638e-58ae-49c0-b027-f6a9cd266bdf', 'd0fb19f2-8681-47b8-b68c-207ac1e41836', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 3, '8-10', 90, 1),
	('e91180c1-ff90-40fb-9078-cee27a8659ed', 'd0fb19f2-8681-47b8-b68c-207ac1e41836', '861f2c4d-939a-48c1-88a3-01f652db30c4', 3, '10-12', 60, 2),
	('6550df6e-6faf-44a4-8474-9e9b93bbe3e5', 'd0fb19f2-8681-47b8-b68c-207ac1e41836', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '10-12', 60, 3),
	('cf4649eb-8896-43ed-a92c-bbe5d769273a', 'd0fb19f2-8681-47b8-b68c-207ac1e41836', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 4),
	('bb761d29-9907-4d75-8df9-0497fe9d99b2', 'cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 4, '8-10', 120, 0),
	('45f6be55-0725-4be4-a1f6-30e0b2d7bcda', 'cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', '696af892-a936-4f6e-b76a-6115ea1af8e6', 4, '8-12', 90, 1),
	('3ee8fbb8-1456-445f-ba1a-0589898cd191', 'cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '10-12', 60, 2),
	('4995e9ff-900a-4c11-bc79-b834a1c93566', 'cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '12-15', 90, 3),
	('c5792786-ad56-42d5-b6e5-d048f82655d2', 'cfd11e1b-1ad2-4699-8cf4-59a2d3abec0e', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 4, '12-15', 60, 4),
	('412bcd11-9134-4880-bfd8-2cc1ecfe2c3e', 'd80c3de8-201d-4c6a-86ec-7ca53cac38f9', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 4, '6-8', 120, 0),
	('5f4aeb80-0c3a-4905-a5a2-0db4d72fde47', 'd80c3de8-201d-4c6a-86ec-7ca53cac38f9', '861f2c4d-939a-48c1-88a3-01f652db30c4', 4, '6-8', 120, 1),
	('b76bdd6e-8391-4eac-88e0-4a2c04e7210d', 'd80c3de8-201d-4c6a-86ec-7ca53cac38f9', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '10-12', 60, 2),
	('50049a51-eaa3-4f08-b5f4-2a500b28a4b7', 'd80c3de8-201d-4c6a-86ec-7ca53cac38f9', 'e92b912e-c7fb-43b0-b61e-14ae288ac95f', 3, '8-10', 90, 3),
	('63d745f1-2876-48be-835b-c36d6f1f0622', 'd80c3de8-201d-4c6a-86ec-7ca53cac38f9', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '10-15', 60, 4),
	('d1e4772a-c737-4a25-9768-d441fd18ec39', '5ce16e7c-2415-4e20-ac5f-5feb30308544', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 4, '8-10', 120, 0),
	('09144eb3-26bc-4d78-8f75-664865e5d611', '5ce16e7c-2415-4e20-ac5f-5feb30308544', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 4, '15-20', 60, 1),
	('80f84547-b593-430c-aad4-8a6791fdcb4a', '5ce16e7c-2415-4e20-ac5f-5feb30308544', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 4, '12-15', 45, 2),
	('22bafbe5-aae1-4d06-a074-5584e87337b3', '5ce16e7c-2415-4e20-ac5f-5feb30308544', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 45, 3),
	('07557dc9-cd3e-423b-bded-20492d91517f', '5ce16e7c-2415-4e20-ac5f-5feb30308544', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 45, 4),
	('fc474f3c-e56f-423a-8f05-2bdea8abd705', '02ebf02c-cfc7-4342-8fc6-682ebc35673f', '6f342c01-02b2-402b-a858-1e245db9bb73', 4, '6-8', 120, 0),
	('eda35784-1750-4a09-9f13-f7a5b9ddc82a', '02ebf02c-cfc7-4342-8fc6-682ebc35673f', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 4, '6-10', 90, 1),
	('c5774f93-8beb-4c44-9cfb-cc21655eb9e4', '02ebf02c-cfc7-4342-8fc6-682ebc35673f', '6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 3, '8-10', 90, 2),
	('c79ed026-7996-4a32-8f8e-18381f50826f', '02ebf02c-cfc7-4342-8fc6-682ebc35673f', '2d6dc208-5ed7-44f1-afaf-0a1435b880c1', 3, '8-10', 90, 3),
	('4ba97c79-cc2e-42e4-891e-949c9a0b8fc6', '02ebf02c-cfc7-4342-8fc6-682ebc35673f', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 3, '8-12', 60, 4),
	('3d5f8c54-6474-43eb-8d54-8551630a27a6', '4a2a108d-936d-4c9c-8d62-1a59b0aac238', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 3, '8-12', 90, 0),
	('ff9e28cc-09d2-4418-84ec-61336298e22d', '4a2a108d-936d-4c9c-8d62-1a59b0aac238', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 3, '8-12', 90, 1),
	('ac204591-8973-4b64-ba10-68b6ff3725a8', '4a2a108d-936d-4c9c-8d62-1a59b0aac238', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 3, '8-12', 90, 2),
	('63a24ef6-39cc-4973-b2c8-44bbb0a07eae', '4a2a108d-936d-4c9c-8d62-1a59b0aac238', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('eda63824-3878-4537-b3b7-a767f4d66b80', '4a2a108d-936d-4c9c-8d62-1a59b0aac238', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '15-20', 60, 4),
	('b02f5da6-1956-4106-9c39-250221c4f2b7', 'ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 3, '8-12', 90, 0),
	('1c43f8be-a062-4bda-8d7d-5e264a285f0a', 'ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '8-12', 90, 1),
	('190e2778-c134-4e45-9c08-d5f3faaa138c', 'ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '6f342c01-02b2-402b-a858-1e245db9bb73', 3, '8-12', 90, 2),
	('78f56750-a3f3-4161-861f-8116eb535006', 'ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '861f2c4d-939a-48c1-88a3-01f652db30c4', 3, '8-12', 60, 3),
	('29b3df29-51f1-40cc-ad76-66917d4ce2fd', 'ccb47ac3-0d46-4cd3-80cf-e8c1e1ca302a', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 60, 4),
	('d01a605b-b8a4-4d45-91ee-731842234c8b', '073d5996-aac8-47ad-a7eb-43d6c52708b7', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '10-15', 60, 0),
	('0df9367a-5259-4bdf-b8db-44152a8c2edb', '073d5996-aac8-47ad-a7eb-43d6c52708b7', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 3, '10-12', 90, 1),
	('e9b04816-28f8-4fbe-ba32-f4dd9663432a', '073d5996-aac8-47ad-a7eb-43d6c52708b7', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '8-12', 90, 2),
	('3ccad581-0b35-4889-9fba-39adaace98e4', '073d5996-aac8-47ad-a7eb-43d6c52708b7', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('e2665947-94fc-459f-86a7-2bd7dbd9c3e3', '073d5996-aac8-47ad-a7eb-43d6c52708b7', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', 3, '12-15', 60, 4),
	('c4ccf097-6cd7-417d-9e7f-2244ff52b722', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 4, '8-10', 90, 0),
	('71c49c20-0e59-489e-92de-4060e9ceeb51', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 4, '8-10', 90, 1),
	('669d72ca-45cc-47a6-9e8b-0003607f96b6', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', '861f2c4d-939a-48c1-88a3-01f652db30c4', 3, '10-12', 60, 2),
	('a17f208e-2b05-4b05-aeb0-9cc26d089629', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '10-12', 60, 3),
	('1a489413-94a8-4650-8518-d51e04aba9bf', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '10-12', 60, 4),
	('b0ec2855-1726-4753-a191-dac84c8da4e8', 'fdfbc080-2056-4c07-ae72-3301b0a78d4c', 'bceeb967-21c2-4ce3-a601-c1059e06e3a7', 3, '10-12', 60, 5),
	('4bc180de-3e56-4d42-a720-6c3aeafa2391', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 4, '6-8', 120, 0),
	('5118a65e-065c-45f1-be87-ca2fcde3b21e', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '8-10', 90, 1),
	('c01619ea-93f9-45bf-a039-01c8ecfa1e1d', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '10-12', 90, 2),
	('ce428d63-d6d1-4cd4-8e50-3396f85c36cd', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '10-12', 60, 3),
	('67d7e5d5-4737-435a-b655-df105fdd98a4', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '33f779c5-50b5-4477-bab3-10b6589822f2', 4, '12-15', 60, 4),
	('74b8777b-8bd5-4bba-924f-23547eeb36df', '73eb8e29-82d0-41f5-b743-5b3a9aeac24e', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', 3, '12-15', 60, 5),
	('b15144c2-7d12-4955-99cd-693944f58169', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 4, '8-10', 90, 0),
	('cc5e232e-cce1-4542-b06d-eb2b6295f1eb', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 4, '8-10', 90, 1),
	('98a65f43-cdc8-4e57-9788-9c82e09cc5fb', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 2),
	('00f7f738-894e-4f14-b211-7b8b2737ef5a', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '03437f4d-7863-45d2-b123-ebd88d4c73c9', 3, '12-15', 60, 3),
	('3faa3b30-24ff-47d5-a2b1-95e1917d743c', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '91e4d4d8-4a12-48b3-8952-15441eb420e9', 3, '10-12', 60, 4),
	('f973e2b6-5d73-422c-9a0e-7cb3e8eebc1d', '6ad82da5-6703-4e9c-823b-c64bc3d2bdd2', '014f11c3-ed6b-4341-8427-40c2f3bbd265', 3, '10-12', 60, 5),
	('6b0f5608-7243-4ce5-a6c1-a9b9fa2daad3', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 4, '8-10', 90, 0),
	('a033d10b-5ef5-49b6-915a-decd7326e95b', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '10-12', 90, 1),
	('a7eab9c9-306c-4aba-8353-dbf7d2a96fce', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', '83175099-81bc-418f-abb2-16ba49ed6363', 3, '12-15', 60, 2),
	('7335ad2c-c1b9-4a98-b87c-2fa2ca2a0eeb', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '12-15', 60, 3),
	('92621c34-1ce5-498c-b1bb-180d390458fd', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 4, '12-15', 60, 4),
	('7680914f-82cb-4f34-9d78-a13ee0391dda', 'fdfa2e9e-55e6-4469-b092-0eda4645e007', 'dbea7825-931e-4fd6-bccc-078be70de920', 3, '12-15', 60, 5),
	('0a4ae77f-5c35-4b13-b7c9-99d8f46a85e5', '0c2c6bb9-2555-41e9-b003-27ba922a5081', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 4, '6-8', 90, 0),
	('1c2fc711-5644-4a5a-a5c4-acbe47ea4478', '0c2c6bb9-2555-41e9-b003-27ba922a5081', '05cd8d6c-f135-49d8-81ba-88829337965d', 3, '10-12', 60, 1),
	('da1b85f6-9aa1-4b44-91a5-7379be525396', '0c2c6bb9-2555-41e9-b003-27ba922a5081', '861f2c4d-939a-48c1-88a3-01f652db30c4', 3, '8-10', 90, 2),
	('058cbce2-62fa-4d48-8cab-d639fad77d45', '0c2c6bb9-2555-41e9-b003-27ba922a5081', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('317df4ea-0be0-4042-8a61-f41128a06a5b', '0c2c6bb9-2555-41e9-b003-27ba922a5081', '91e4d4d8-4a12-48b3-8952-15441eb420e9', 3, '10-12', 60, 4),
	('2292047a-24ac-4050-9724-00e3029953dd', '0c2c6bb9-2555-41e9-b003-27ba922a5081', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '12-15', 60, 5),
	('06f78f25-eb72-42dc-a6c3-bfb9928b056a', 'ad0aad58-0913-402a-9f92-fb807871b1ab', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 4, '6-8', 90, 0),
	('32d48379-edaf-4432-b638-eaf5d821f1e1', 'ad0aad58-0913-402a-9f92-fb807871b1ab', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '8-10', 90, 1),
	('f9cb0ccc-fd27-4e19-b36b-4110a06f0e84', 'ad0aad58-0913-402a-9f92-fb807871b1ab', '03437f4d-7863-45d2-b123-ebd88d4c73c9', 3, '12-15', 60, 2),
	('76659a17-ff1e-44cf-ab85-bbbcb813dc97', 'ad0aad58-0913-402a-9f92-fb807871b1ab', '2d6dc208-5ed7-44f1-afaf-0a1435b880c1', 3, '10-12', 60, 3),
	('f219d67f-c5f8-4300-a60d-ed38904cae33', 'ad0aad58-0913-402a-9f92-fb807871b1ab', 'bceeb967-21c2-4ce3-a601-c1059e06e3a7', 3, '8-10', 60, 4),
	('6cab6851-bc62-42f3-b655-587ad61d2eec', 'ad0aad58-0913-402a-9f92-fb807871b1ab', '014f11c3-ed6b-4341-8427-40c2f3bbd265', 3, '10-12', 60, 5),
	('1995e9d3-c0a1-4b6e-b2f7-10990953b775', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 4, '6-8', 120, 0),
	('f138b2b4-953f-4bcf-be3a-b89d9441d24d', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '10-12', 90, 1),
	('ac298470-c902-4f39-9abf-d8c519856d5d', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '8-10', 90, 2),
	('942e1d45-9630-46b5-bc6f-5d84e7eb4a4c', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '10-12', 60, 3),
	('5dc97c72-79c0-43d9-8060-d2f9f06af9af', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '33f779c5-50b5-4477-bab3-10b6589822f2', 4, '12-15', 60, 4),
	('e09be788-af30-4e7c-a6df-4c2b5ac076c2', 'b1cfafa3-b9f7-43a4-96b2-e00a47217546', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', 3, '12-15', 60, 5),
	('e6657bb7-3458-4053-b810-63f7d849dca0', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 4, '8-10', 90, 0),
	('e34e48bb-0b9c-4e4c-8063-3f204c5c93a4', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', '5f3407a5-1e11-423d-82dd-e4c306e19c5d', 3, '10-12', 60, 1),
	('112bf6d7-28ed-4cfb-94de-61faa7379336', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', '8fe89af4-833d-42bc-a427-bb2face6163d', 3, '8-10', 90, 2),
	('c49839d6-3ddb-4b27-ba22-32b282cf4ec6', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('ac5e7a2e-f2be-47cc-9f5e-178523b27401', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '12-15', 60, 4),
	('bc390c38-8201-466b-b069-67f9d76a6ff4', 'ec8b0eea-3fb7-4554-9f69-d55ccff4495a', 'a3980fb4-53c9-44d8-bfa3-d5526b4865ba', 3, '8-12', 60, 5),
	('4977cdb1-f9a1-4dc3-bef1-ca236e8a293e', '5126063c-27ed-432d-9e98-6ee31e3c8783', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 4, '8-10', 90, 0),
	('018260f6-c879-4691-872b-5d85b43c81b1', '5126063c-27ed-432d-9e98-6ee31e3c8783', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 3, '6-10', 90, 1),
	('a5a7daf2-a966-43c7-8371-bc959991debf', '5126063c-27ed-432d-9e98-6ee31e3c8783', '03437f4d-7863-45d2-b123-ebd88d4c73c9', 3, '12-15', 60, 2),
	('dcc75bbe-5b68-41fc-928c-9ea3338a1ab5', '5126063c-27ed-432d-9e98-6ee31e3c8783', '2d6dc208-5ed7-44f1-afaf-0a1435b880c1', 3, '10-12', 60, 3),
	('99462969-672e-44fe-94ea-a18f1cd2e982', '5126063c-27ed-432d-9e98-6ee31e3c8783', '6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 3, '10-12', 60, 4),
	('8b723456-a1c4-4dfd-80bf-581f37f46c44', '5126063c-27ed-432d-9e98-6ee31e3c8783', '014f11c3-ed6b-4341-8427-40c2f3bbd265', 3, '12-15', 60, 5),
	('11b1b013-09a4-47b3-bd5b-66fa06657c05', '41082da7-244a-459b-8719-6ea1080fa9c8', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 4, '8-10', 90, 0),
	('64669bf8-29b1-40cf-a7ad-0ef2e0d14a52', '41082da7-244a-459b-8719-6ea1080fa9c8', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 3, '10-12', 90, 1),
	('b783ff72-1721-4755-b7f7-3c15393d994d', '41082da7-244a-459b-8719-6ea1080fa9c8', '83175099-81bc-418f-abb2-16ba49ed6363', 3, '12-15', 60, 2),
	('dc3608a5-fdae-4870-9f18-f9a20ddbe1fd', '41082da7-244a-459b-8719-6ea1080fa9c8', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '12-15', 60, 3),
	('2980fc7c-49e4-4bd3-bc88-d809248179b0', '41082da7-244a-459b-8719-6ea1080fa9c8', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 4, '15-20', 45, 4),
	('6e67925e-7e14-4508-993e-452e3d752a85', '41082da7-244a-459b-8719-6ea1080fa9c8', 'dbea7825-931e-4fd6-bccc-078be70de920', 3, '12-15', 60, 5),
	('200f2c45-1d5b-4e6d-80a1-6dc10efafdc8', '992c4086-4310-46dd-889d-889b83e7fc89', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 5, '3-5', 180, 0),
	('d2647353-13ee-4f09-a3cb-fce01601742a', '992c4086-4310-46dd-889d-889b83e7fc89', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 3, '8-10', 120, 1),
	('b694676d-e887-43d8-8529-512d2059708d', '992c4086-4310-46dd-889d-889b83e7fc89', '676c14b2-e6df-483f-8ecc-c305c81a8c88', 3, '8-12', 90, 2),
	('d458cd0c-9796-4eda-a847-0b0b938cd2cf', '992c4086-4310-46dd-889d-889b83e7fc89', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '12-15', 60, 3),
	('ecac478e-9a5e-4fcf-a90d-27f40016c416', '992c4086-4310-46dd-889d-889b83e7fc89', 'dbea7825-931e-4fd6-bccc-078be70de920', 3, '10-15', 60, 4),
	('f99fdf13-eece-4b29-ba39-2ae109adc5e0', '2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', '13543f16-6735-4383-83db-073e2dde07a0', 5, '3-5', 180, 0),
	('1c678c23-d3c8-4f68-9344-53fb605def51', '2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', '861f2c4d-939a-48c1-88a3-01f652db30c4', 3, '8-10', 120, 1),
	('14e12ccf-8e5a-4e90-829f-7254bb3b1c55', '2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', 'e7d57068-ff89-41bc-8314-7302bef90176', 3, '8-12', 90, 2),
	('a2312764-4940-473f-8312-4198255e9c2b', '2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', 'bceeb967-21c2-4ce3-a601-c1059e06e3a7', 3, '8-12', 60, 3),
	('3e23ce7c-3f1a-4513-abc3-184545c9b453', '2536b9fd-0a7f-4cb5-b2fa-38b5f14c8208', 'bdc6cb44-7b36-4686-b01f-272bd8d2f215', 3, '10-12', 60, 4),
	('88e19a6a-b03b-4b3a-909d-b64d17810890', '9529fe9d-7c9e-4afb-b1c6-b13984c659a3', '6077f329-35ee-4a4c-b5e3-6aeb5db4a700', 5, '3-5', 180, 0),
	('c70cc571-071c-4a84-8d92-18532fd2362c', '9529fe9d-7c9e-4afb-b1c6-b13984c659a3', '6b5ade72-7789-43f8-9179-0da9d8e513e7', 3, '8-10', 120, 1),
	('445bd7b4-ed93-4a96-ad31-da1d14d0bf6e', '9529fe9d-7c9e-4afb-b1c6-b13984c659a3', '8a4dde13-c5e7-4e84-a6fb-fe09d719e827', 3, '8-12', 90, 2),
	('0a9756f3-b9d3-4e14-80f4-7f7d419ad77b', '9529fe9d-7c9e-4afb-b1c6-b13984c659a3', '014f11c3-ed6b-4341-8427-40c2f3bbd265', 3, '10-12', 60, 3),
	('d3ac8007-1f87-4d68-a77d-80e7b99bdd33', '9529fe9d-7c9e-4afb-b1c6-b13984c659a3', '91e4d4d8-4a12-48b3-8952-15441eb420e9', 3, '10-12', 60, 4),
	('40f03c88-8532-43b8-8579-ab1fbb4b9d90', '55882e74-e897-4597-b5e1-f2f962207267', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '15-20', 30, 0),
	('c5be7b4c-f7bb-40d0-aa0f-3b0ebfcfb1a8', '55882e74-e897-4597-b5e1-f2f962207267', '6f342c01-02b2-402b-a858-1e245db9bb73', 3, '15-20', 30, 1),
	('ac231354-180e-4d8a-94fe-213c7d6d474a', '55882e74-e897-4597-b5e1-f2f962207267', '8fe89af4-833d-42bc-a427-bb2face6163d', 3, '15-20', 30, 2),
	('31fcf010-52ea-4c3f-a2a3-87a3d65ea650', '55882e74-e897-4597-b5e1-f2f962207267', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '15-20', 30, 3),
	('96452184-b883-497a-a040-63cdba8e1ef4', '55882e74-e897-4597-b5e1-f2f962207267', 'e92b912e-c7fb-43b0-b61e-14ae288ac95f', 3, '15-20', 30, 4),
	('22bbb926-fbc3-4e5a-a13e-b5cc4dc27816', '55882e74-e897-4597-b5e1-f2f962207267', '6aa3541b-dd8c-43ad-944d-32b6bfe4d435', 3, '15-20', 30, 5),
	('673ec8d3-a632-4849-b72e-73081df0b5d2', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 3, '15-20', 30, 0),
	('42246581-4996-4276-8925-db539d4e23b1', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', '07449a45-3f43-4d4b-a935-fdae9dfa459d', 3, '15-20', 30, 1),
	('e1f608cf-80fc-4bb3-ad2c-5f1b7fc7d773', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', '2a02f529-f497-4bb7-8737-3c9ee40341db', 3, '15-20', 30, 2),
	('994a41cb-a88e-4ecb-b0e5-777d30509ef0', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', '83175099-81bc-418f-abb2-16ba49ed6363', 3, '15-20', 30, 3),
	('139d88b5-d903-40e8-bcbb-9cb02d795559', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', '33f779c5-50b5-4477-bab3-10b6589822f2', 3, '20-25', 30, 4),
	('92e06fd7-0420-4d4a-9bea-221bb02446e6', '7e78d9da-5dca-4e8e-8d15-8238e24d8211', '0f49a294-f9ce-4eb2-a258-68a98b5170e7', 3, '30-60s', 30, 5),
	('c780055c-9c99-421d-814d-6b31b9fd96db', '16232f24-98c9-443c-b774-bdc56baa810a', '62a2c1e5-c294-4ce0-9fc0-c74e48580dcd', 3, '15-20', 30, 0),
	('c3914cc2-f388-4d9b-b32a-61e6a2888f2e', '16232f24-98c9-443c-b774-bdc56baa810a', '4bdd60ca-6f08-489a-88a6-f7cdc52f5cec', 3, '20-25', 30, 1),
	('fd449964-9caf-4dde-bbe1-1a61d5665414', '16232f24-98c9-443c-b774-bdc56baa810a', '3dfcbefc-065d-4520-9f11-57d0b42dcaeb', 3, '8-12', 30, 2),
	('c1836659-2c2c-42d4-be38-1428bfd8bc63', '16232f24-98c9-443c-b774-bdc56baa810a', '4c319986-bbe4-4b13-92a4-b4506300a22f', 3, '15-20', 30, 3),
	('dd447c30-9d79-46ad-a89c-3a1c5a25144b', '16232f24-98c9-443c-b774-bdc56baa810a', '53a4d3f4-29be-4f76-af6d-88ec1c9ccfcc', 3, '20-25', 30, 4),
	('1e43a9fa-dacf-48a5-8fc4-bb19543394a0', '16232f24-98c9-443c-b774-bdc56baa810a', 'e2b9520e-98f5-42a1-8830-60d716a648cb', 3, '20-25', 30, 5);
INSERT INTO public.template_exercises VALUES
	('3c15d5c5-f692-4d4e-85c4-29301491eedc', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '7ad17438-48a3-4272-b3a9-60bdfdb5f2f0', 3, '15-20', 45, 0),
	('dd8ba1ed-c2a1-4717-af72-4eb69b912e4e', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '2767e88a-ed2b-4239-bc50-3a36b5b82c6a', 3, '15-20', 30, 1),
	('1f22ac56-4677-4622-aba1-a7c2c878ac0c', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', 'c8c93278-3f35-4101-a1f9-65882b9c184c', 3, '15-20', 30, 2),
	('c9ad8e05-d44d-4804-87d4-b70f275578a2', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '6f342c01-02b2-402b-a858-1e245db9bb73', 3, '15-20', 30, 3),
	('4ae02d30-22f0-4dd6-982a-0f6cb95e61a6', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '2590c96a-cbdd-4881-aef0-fa9df048dcdc', 3, '15-20', 30, 4),
	('de7eddc2-7f3d-4409-87d8-e81794b054fc', '30ec5ef9-0d28-4426-9c1f-74aa8005d9b0', '0703d417-1ad6-4e15-a2b4-002ea7ece381', 3, '20-25', 30, 5);


















INSERT INTO storage.buckets VALUES
	('exercise-media', 'exercise-media', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('avatars', 'avatars', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







