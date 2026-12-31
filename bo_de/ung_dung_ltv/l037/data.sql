-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, players, profiles, realtime.messages, settings, storage.buckets, storage.objects, team_players, teams CASCADE;











INSERT INTO public.teams VALUES
	('b68bf231-3c26-470a-8bfa-97c4b31bd07a', 'Chennai Super kings', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('95837293-51e4-4de0-ab38-f5c1c3924f14', 'Delhi Capitals', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('0d52832e-ce79-457c-87cb-40266c2af4dc', 'Gujarat Titans', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('357af9e6-dd43-4449-b2a0-d57c2fd015b3', 'Kolkata Knight Riders', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('129da0aa-3225-4c3e-a516-ce940479b40d', 'Mumbai Indians', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('c61d149c-76e5-4912-8fea-25c800a9842d', 'Royal Challengers Bangalore', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0),
	('0a8b7d30-58c2-45b6-83de-a60f928cadbc', 'Sunrisers Hyderabad', '00000000-0000-0000-0000-000000000001', 100, '2026-12-31 11:22:42.623947+07', '2026-12-31 11:22:42.623947+07', 0);



INSERT INTO public.players VALUES
	('ebc44984-5801-400f-8364-aca612453311', 'Abhishek Sharma', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 91, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521494680.jpg'),
	('0c1d1ee8-cb0d-41d0-b44e-91fd04c97608', 'Arshdeep Singh', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775493474212.jpg'),
	('fec35b84-5aa1-46a2-ba9e-03475b66dd09', 'Axar Patel', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495887425.jpg'),
	('799d82f8-b9e6-43ee-83ae-ac6bf3090f37', 'Bhuvneshwar Kumar', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 94, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497723393.jpg'),
	('0b1de717-e96a-4247-9133-20d892188984', 'Hardik pandya', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 94, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775491461870.jpg'),
	('fa2cc9e8-9957-44b7-9bd4-cb4a1b1b4d5a', 'Heinrich Klaasen', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521930251.jpg'),
	('a824e97d-e669-4d88-bd12-42e9a79b06f9', 'Ishan Kishan', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 91, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521806463.jpg'),
	('f2e490f9-7656-45e9-ba0e-4f0c5a634050', 'Jaspirit Bumrah', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 98, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494432256.jpg'),
	('ddb702e1-5921-4737-ab8b-85a13ccaa96e', 'Jofra Archer', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522870558.jpg'),
	('99ff155e-cae5-4c4b-a666-37eb897bd6e9', 'Jos Butler', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775529291333.jpg'),
	('7f8bff76-f9de-44ca-89a9-b683c488469c', 'Jos Hazelwood', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 91, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497631011.jpg'),
	('d08cbdc7-61d5-4c50-b41f-9f6caaa5140b', 'Kagiso Rabada', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497039260.jpg'),
	('3e8ccbf7-2bd8-4f60-ac36-4472441e0cb7', 'KL Rahul', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495991219.jpg'),
	('5661c90b-d715-4974-9363-006c59844b6f', 'Krunal Pandya', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497385311.jpg'),
	('2feb3c4a-9cef-4b8c-b77f-bf417c347ee9', 'Kuldeep Yadav', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496170326.jpg'),
	('14fc9c31-9aed-4c59-9c4e-d1636218a2e8', 'Mitchell Starc', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496298051.jpg'),
	('2a2b2594-1baf-49b6-a31a-7eb917fcf1fe', 'Mohammed Shami', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523929103.jpg'),
	('99d772b6-3431-45ac-8d40-63f9c9bd38aa', 'Mohammed Siraj', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496859537.jpg'),
	('ffe5534a-b1aa-487a-a81d-6d202f594c24', 'MS Dhoni', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 95, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495147850.jpg'),
	('c4e6d30f-78a6-4b82-819d-b0a83173784f', 'Nicholas Pooran', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523637825.jpg'),
	('134620b8-adb3-4dcc-acae-f7d9f91fd080', 'Rashid Khan', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528583977.jpg'),
	('ab19ccda-2c97-4967-a4e4-59f9324a4243', 'Ravindra Jadeja', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522730983.jpg'),
	('adc5fe42-9b57-47b4-bdcf-aa776ac5d86d', 'Rishab Pant', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523568130.jpg'),
	('5bc3ee15-b2ad-499f-bee1-19fc0265eeb5', 'Rohit Sharma', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 95, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775491226374.jpg'),
	('16b55c85-82b9-4a44-bf6f-b18f3cfcac39', 'Ruturaj Gaikwad', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494785424.jpg'),
	('c7d8e3e4-4e21-43b9-99d4-9f9ddabf3f92', 'Sanju Samson', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495224456.jpg'),
	('f5c66582-b5eb-4971-a332-2594e721dd27', 'Shivam Dube', 'All-Rounder', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495057062.jpg'),
	('f3a36b4c-7e63-4c2c-8245-8b73e9d5b0a9', 'Shreyas Iyer', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775492938503.jpg'),
	('34c95e61-b928-4f2d-aab6-1604c0a956fe', 'Shubman Gill', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496589282.jpg'),
	('95538797-c539-4da4-b944-2c0bb4daa947', 'Sunil Narine', 'All-Rounder', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 92, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775493676764.jpg'),
	('9550ed6e-4694-4c5c-8302-d5d9237727f2', 'Surya Kumar Yadav', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527190263.jpg'),
	('6b423f9f-6d95-4260-9047-2f2ad28efdeb', 'Tilak Varma', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527290488.jpg'),
	('f69c9463-ecee-4a78-8e49-b348a437a1a6', 'Tim David', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 91, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497185468.jpg'),
	('c6dc2e90-a9f3-4bde-a87c-ab51c0da06b3', 'Trent Boult', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528045573.jpg'),
	('0c868de1-fb82-44ee-9d47-1ae174e10eb6', 'Virat Kohli', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 95, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775491179662.jpg'),
	('b92f376d-6397-4c34-b79c-792f43173460', 'Yashasvi Jaiswal', 'Batter', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522578032.jpg'),
	('9dd1fbde-1347-4e7b-97b7-6dc01d4ad05c', 'Yuzevendra Chahal', 'Bowler', 2, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 93, 1, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775493596960.jpg'),
	('8e7ac8b9-5651-4c1c-bf87-2fb9e38a7699', 'Aiden Markram', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523193401.jpg'),
	('44c624b3-b40f-454f-a3dc-3f6611c6898c', 'David Miller', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495789406.jpg'),
	('7bf5aea9-9640-43fe-8309-266885597340', 'Deepak Chahar', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528125370.jpg'),
	('98981e0f-1d35-4de5-a074-b69ea81688dc', 'Devdutt Padikkal', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775529084515.jpg'),
	('511fa0cb-3045-4399-b3d7-e831b06f0e41', 'Liam Livingstone', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521722842.jpg'),
	('ace85364-9902-4406-a1be-d75bfd2cfb8d', 'Marcus Stonis', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494550126.jpg'),
	('a70d5ca3-c9e7-4bcc-8855-745ad0982852', 'Matheesha Pathirana', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494101769.jpg'),
	('c735829c-afd3-4418-9b41-5ecf7de11f0b', 'Mitchell Marsh', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523422727.jpg'),
	('9ac450ad-c8d0-4a31-a5cc-641648af8f4f', 'Mitchell Santner', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527497414.jpg'),
	('985ce4a9-6862-424d-b604-54bd1555bc41', 'Mraco Jansen', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494666451.jpg'),
	('6ca53a22-4f3d-41d6-806b-48ed740df24e', 'Nitish Kumar Reddy', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521611706.jpg'),
	('5e344278-94fe-4e4f-b154-4fce48867fed', 'Pat Cummins', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522025450.jpg'),
	('21178b10-b3bf-42d7-993b-eefacf86baa7', 'Philp Salt', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497556279.jpg'),
	('44a2cc2a-e0e7-4717-80fc-83d828effb17', 'Prasidh Krishna', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496941472.jpg'),
	('8afa04bf-b640-421e-bf6c-46852a828947', 'Quinton de kock', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527817724.jpg'),
	('792a9fc9-9cf8-4e47-bd4e-757d655ad5d2', 'Rajat Patidar', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497104446.jpg'),
	('2cab89d5-a01a-4547-9d21-e9b6594a4a78', 'Ravi Bishnoi', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523098988.jpg'),
	('0f0882a4-1d45-41b3-80fd-9763fc866a5b', 'Rinku Singh', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 90, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775493058124.jpg'),
	('43bc8982-01a8-4fc7-bba0-a0aa2677f6e9', 'Riyan Parag', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522643080.jpg'),
	('c31bca9c-10aa-4983-b04d-a3b73ec5928d', 'Sai Sudharsan', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496656975.jpg'),
	('67daf397-7918-484f-a00e-13e1141edc54', 'Sandeep Sharma', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523032347.jpg'),
	('ee89bc6f-2a42-4ce8-804d-02d8a8ee08ff', 'Shimron Hetmyer', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522361166.jpg'),
	('0a32361a-8c2d-4920-8885-8391aa432c4b', 'Travis Head', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775521401406.jpg'),
	('2072c548-4ae4-41a1-9f2b-3daba2d30e78', 'Vaibhav Sooryavanshi', 'Batter', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 88, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522466096.jpg'),
	('82043e33-9d54-4f10-8fcc-bf96e68ba025', 'Varun Chakaravarty', 'Bowler', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 89, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775493895386.jpg'),
	('f7405038-7f1c-4502-932b-955c96ceb54b', 'Venkatesh Iyer', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528965152.jpg'),
	('4f9ff71a-c4f3-47a3-8b42-b3c516d6e682', 'Will Jacks', 'All-Rounder', 1.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 87, 2, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527401333.jpg'),
	('33780fdf-666e-48a0-8a0f-a635c10cba80', 'Abdul Samad', 'All-Rounder', 0.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 80, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523285145.jpg'),
	('d55d60c8-2661-479a-8bd1-a7b9b8c63d03', 'Anrich Nortje', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 84, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775524009443.jpg'),
	('aaf5d8b4-30ba-4a3d-82e5-1a7215d5d616', 'Avesh Khan', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 82, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523701426.jpg'),
	('10dcc47a-92c8-4d59-ad3e-87175b1f16fb', 'Ayush Matra', 'Batter', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 80, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528317703.jpg'),
	('3dbfec2d-2521-423d-8311-f53d7d5790d0', 'Dewald Brevis', 'Batter', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528496596.jpg'),
	('aee813ed-6957-47f5-b5a7-b4ba62b13b78', 'Dhruv Jurel', 'Batter', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522801761.jpg'),
	('f410be8f-ff6c-48ae-a102-684c962b260a', 'Harshal Patel', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522266565.jpg'),
	('9679b519-6404-41bb-9821-059f7c4d01cc', 'Ishant Sharma', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775529454301.jpg'),
	('6028bc91-519b-410a-9859-733cc7aeb9b8', 'Jaydev Unadkat', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 83, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522167312.jpg'),
	('11880242-1ba7-4da3-bac5-2da60ac844df', 'Khaleel Ahmed', 'Bowler', 0.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 80, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495398218.jpg'),
	('8ee81dda-5720-489f-9421-2a794e1d50cc', 'Lockie Ferguson', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775528798078.jpg'),
	('79eda8f5-44b4-41c7-b1ca-f5ac69373a8a', 'Lungi Ngidi', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496415893.jpg'),
	('be687093-043f-4cce-a6c9-c979f6078db8', 'Nitish rana', 'Batter', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 84, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495680108.jpg'),
	('fc167db8-22a1-4da2-86c4-177328807159', 'Noor Ahmad', 'Bowler', 0.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 82, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495568320.jpg'),
	('bec03120-3daa-4119-a8ad-f87afe9d2adc', 'Rahul Chahar', 'Bowler', 0.5, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 80, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775495311750.jpg'),
	('d5be495f-7f4f-470a-8a83-8fc959cbc7bf', 'Romario Sheperd', 'All-Rounder', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775497488423.jpg'),
	('9bb50f5f-4428-43d4-b2ec-a95f3f5e8db2', 'Shardul Thakur', 'All-Rounder', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775527587826.jpg'),
	('cd4a2782-32dc-438e-ae32-598a2334dd86', 'T Natarajan', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775529714827.jpg'),
	('17a0f947-84b4-4200-8fb1-368e8c65d1e1', 'Tristan Stubbs', 'Batter', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775496086009.jpg'),
	('e8185a98-6d07-46b5-95e4-3a3f614a5a76', 'Tushar Deshpande', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 84, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775522961664.jpg'),
	('ac18f9ec-4fc6-4055-b4eb-f6201afa5ddc', 'Umran Malik', 'Bowler', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 85, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775494178810.jpg'),
	('1988639f-8da9-424d-9bc7-208fc0a45842', 'Wanindu Hasaranga', 'All-Rounder', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 84, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775523494285.jpg'),
	('c6fc5110-2dd6-47a3-8a72-8533b7f73ca8', 'Washington Sundar', 'All-Rounder', 1, NULL, NULL, '2026-12-31 11:22:42.624199+07', '2026-12-31 11:22:42.624199+07', 86, 3, false, NULL, 'http://wg-sink:8080/storage/v1/object/public/player-images/player_1775529562867.jpg');






INSERT INTO public.settings VALUES
	('5412215b-4227-4590-8049-f345506305a1', 5, 100, '2026-12-31 11:22:42.623684+07', '2026-12-31 11:22:42.623684+07');









INSERT INTO storage.buckets VALUES
	('player-images', 'player-images', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







