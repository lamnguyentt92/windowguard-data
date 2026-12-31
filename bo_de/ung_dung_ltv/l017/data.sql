-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, bets, events, events_users_participation, matchs, profiles, realtime.messages, results, storage.buckets, storage.objects CASCADE;








INSERT INTO auth.users VALUES
	('d65e1ec1-ac6a-4d97-b4c2-469f43da5d91', 'test@chouquettebet.fr', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', NULL, '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$vQCyRoGamfEBXOR05iNgseK.ukEUPV52W1B95Qt6Tb3kN4N32odji', NULL, '', NULL, '', NULL, '', '', NULL, false, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL, false, NULL),
	('a9b07459-a01e-447a-9ec5-919bc5da33e1', 'test2@chouquettebet.fr', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', NULL, '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$vQCyRoGamfEBXOR05iNgseK.ukEUPV52W1B95Qt6Tb3kN4N32odji', NULL, '', NULL, '', NULL, '', '', NULL, false, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL, false, NULL),
	('8b30718d-85f6-449a-9347-be1bac1b406c', 'test3@chouquettebet.fr', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', NULL, '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$vQCyRoGamfEBXOR05iNgseK.ukEUPV52W1B95Qt6Tb3kN4N32odji', NULL, '', NULL, '', NULL, '', '', NULL, false, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL, false, NULL),
	('6404ecda-a3af-4b50-bf8c-c102bf6e05a7', 'test4@chouquettebet.fr', '{}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', NULL, '2026-12-31 11:21:57.23219+07', '2026-12-31 11:21:57.23219+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$10$vQCyRoGamfEBXOR05iNgseK.ukEUPV52W1B95Qt6Tb3kN4N32odji', NULL, '', NULL, '', NULL, '', '', NULL, false, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL, false, NULL);



INSERT INTO public.profiles VALUES
	('a9b07459-a01e-447a-9ec5-919bc5da33e1', 'test2', '{}'),
	('8b30718d-85f6-449a-9347-be1bac1b406c', 'test3', '{}'),
	('6404ecda-a3af-4b50-bf8c-c102bf6e05a7', 'test4', '{}'),
	('d65e1ec1-ac6a-4d97-b4c2-469f43da5d91', 'test', '{Michel,Cédric,Thomas}');



INSERT INTO public.events VALUES
	(1, '2022-11-01 11:30:28+07', '2023-11-25 11:31:44+07', 'Le Grand champion', 'Une bataille incontournable', 'Le parie se fait sur la forme d un pot commun', 'Nantes', 'd65e1ec1-ac6a-4d97-b4c2-469f43da5d91', '{Jean,Ervin}', 'http://wg-sink:8080/storage/v1/object/public/bucket-public/versus1.jpg', NULL, false, NULL, '46b5883c-9c93-4d48-9af3-49a835454633', 'private', NULL, 'beer'),
	(2, '2022-11-01 11:30:28+07', '2022-11-25 11:31:44+07', 'Event 2 (not for test3)', 'Une bataille incontournable', 'Le parie se fait sur la forme d un pot commun', 'Nantes', 'd65e1ec1-ac6a-4d97-b4c2-469f43da5d91', '{Jean,Ervin}', 'http://wg-sink:8080/storage/v1/object/public/bucket-public/versus2.jpg', 'Jean', true, NULL, 'b2037202-c155-4ea5-99c0-6c37fe4717bf', 'private', '2022-11-26 11:30:28+07', 'beer');



INSERT INTO public.bets VALUES
	(2, 'd65e1ec1-ac6a-4d97-b4c2-469f43da5d91', '2026-12-31 11:21:57.237221+07', 3, 'Ervin'),
	(2, 'a9b07459-a01e-447a-9ec5-919bc5da33e1', '2026-12-31 11:21:57.237221+07', 1, 'Jean'),
	(2, '8b30718d-85f6-449a-9347-be1bac1b406c', '2026-12-31 11:21:57.237221+07', 2, 'Jean');



INSERT INTO public.events_users_participation VALUES
	('d65e1ec1-ac6a-4d97-b4c2-469f43da5d91', 'b2037202-c155-4ea5-99c0-6c37fe4717bf', '2026-12-31 11:21:57.237594+07'),
	('a9b07459-a01e-447a-9ec5-919bc5da33e1', 'b2037202-c155-4ea5-99c0-6c37fe4717bf', '2026-12-31 11:21:57.237594+07'),
	('8b30718d-85f6-449a-9347-be1bac1b406c', 'b2037202-c155-4ea5-99c0-6c37fe4717bf', '2026-12-31 11:21:57.237594+07');



INSERT INTO public.matchs VALUES
	(1, '2026-12-31 11:21:57.24079+07', 'football', 'Coupe de France', '2053-04-30 02:00:00+07', 'Nantes', 'Toulouse', 'Stade de France', 1020767, 'Saint-Denis'),
	(2, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-07 17:45:00+07', 'Paris Saint Germain W', 'Paris FC W', 'Stade Municipal Georges Lefèvre', 931888, 'Saint-Germain-en-Laye'),
	(3, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-06 18:30:00+07', 'Soyaux W', 'Guingamp W', 'Stade Léo Lagrange', 931889, 'Soyaux'),
	(4, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-06 18:30:00+07', 'Rodez W', 'Bordeaux W', 'Stade Paul Lignon', 931890, 'Rodez'),
	(5, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-06 18:30:00+07', 'FC Fleury 91 W', 'Montpellier W', 'Terrain Walter Felder', 931891, 'Fleury Merogis'),
	(6, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-06 18:30:00+07', 'Le Havre W', 'Stade de Reims W', 'Stade Océane', 931892, 'Le Havre'),
	(7, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-06 18:30:00+07', 'Dijon W', 'Lyon W', 'Stade Gaston-Gérard', 931893, 'Dijon'),
	(8, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-22 02:00:00+07', 'Paris Saint Germain W', 'Lyon W', 'Stade Jean Bouin', 931894, 'Paris'),
	(9, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-21 17:30:00+07', 'Paris FC W', 'Soyaux W', 'Stade Robert Bobin', 931895, 'Bondoufle'),
	(10, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-21 17:30:00+07', 'Guingamp W', 'Rodez W', 'Stade Fred Aubert', 931896, 'Saint-Brieuc'),
	(11, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-21 17:30:00+07', 'Bordeaux W', 'FC Fleury 91 W', 'Stade Sainte-Germaine', 931897, 'Le-Bouscat'),
	(12, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-21 17:30:00+07', 'Montpellier W', 'Le Havre W', 'Stade Bernard Gasset Terrain n°7', 931898, 'Montpellier'),
	(13, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-21 17:30:00+07', 'Stade de Reims W', 'Dijon W', 'Stade Louis Blériot N°2', 931899, 'Bétheny'),
	(14, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'Soyaux W', 'Paris Saint Germain W', 'Stade Lebon', 931900, 'Angoulême'),
	(15, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'Rodez W', 'Paris FC W', 'Stade Paul Lignon', 931901, 'Rodez'),
	(16, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'FC Fleury 91 W', 'Guingamp W', 'Stade Auguste Gentelet', 931902, 'Fleury-Mérogis'),
	(17, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'Le Havre W', 'Bordeaux W', 'Stade Océane', 931903, 'Le Havre'),
	(18, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'Dijon W', 'Montpellier W', 'Stade des Poussots', 931904, 'Dijon'),
	(19, '2026-12-31 11:21:57.24079+07', 'football', 'Feminine Division 1', '2053-05-27 20:00:00+07', 'Lyon W', 'Stade de Reims W', 'Stade Gérard Houllier 1', 931905, 'Décines-Charpieu'),
	(20, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 20:00:00+07', 'Ajaccio', 'Stade Brestois 29', 'Stade François Coty', 871780, 'Ajaccio'),
	(21, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 20:00:00+07', 'Lorient', 'Toulouse', 'Stade Yves Allainmat - Le Moustoir', 871783, 'Lorient'),
	(22, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 20:00:00+07', 'Nantes', 'Estac Troyes', 'Stade de la Beaujoire - Louis Fonteneau', 871784, 'Nantes'),
	(23, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 22:05:00+07', 'Montpellier', 'Rennes', 'Stade de la Mosson', 871785, 'Montpellier'),
	(24, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 20:00:00+07', 'Nice', 'Clermont Foot', 'Allianz Riviera', 871786, 'Nice'),
	(25, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-24 01:45:00+07', 'Lyon', 'Marseille', 'Groupama Stadium', 871787, 'Décines-Charpieu'),
	(26, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 02:00:00+07', 'Lens', 'Monaco', 'Stade Bollaert-Delelis', 871788, 'Lens'),
	(27, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-23 18:00:00+07', 'Reims', 'Strasbourg', 'Stade Auguste-Delaune II', 871789, 'Reims'),
	(28, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-30 18:00:00+07', 'Monaco', 'Montpellier', 'Stade Louis II', 871790, 'Monaco'),
	(29, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-30 20:00:00+07', 'Clermont Foot', 'Reims', 'Stade Gabriel Montpied', 871791, 'Clermont-Ferrand'),
	(30, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-29 22:00:00+07', 'Lille', 'Ajaccio', 'Decathlon Arena – Stade Pierre-Mauroy', 871792, 'Villeneuve d''Ascq'),
	(31, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-01 01:45:00+07', 'Marseille', 'Auxerre', 'Stade Orange Vélodrome', 871793, 'Marseille'),
	(32, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-30 22:05:00+07', 'Paris Saint Germain', 'Lorient', 'Parc des Princes', 871794, 'Paris'),
	(33, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-29 02:00:00+07', 'Strasbourg', 'Lyon', 'Stade de la Meinau', 871795, 'Strasbourg'),
	(34, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-04 02:00:00+07', 'Stade Brestois 29', 'Nantes', 'Stade Francis-Le Blé', 871796, 'Brest'),
	(35, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-30 20:00:00+07', 'Rennes', 'Angers', 'Roazhon Park', 871797, 'Rennes'),
	(36, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-03 02:00:00+07', 'Toulouse', 'Lens', 'Stadium de Toulouse', 871798, 'Toulouse'),
	(37, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-04-30 20:00:00+07', 'Estac Troyes', 'Nice', 'Stade de l''Aube', 871799, 'Troyes'),
	(38, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 20:00:00+07', 'Ajaccio', 'Toulouse', 'Stade François Coty', 871800, 'Ajaccio'),
	(39, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 20:00:00+07', 'Auxerre', 'Clermont Foot', 'Stade de l''Abbé Deschamps', 871801, 'Auxerre'),
	(40, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 18:00:00+07', 'Angers', 'Monaco', 'Stade Raymond-Kopa', 871802, 'Angers'),
	(41, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 20:00:00+07', 'Lorient', 'Stade Brestois 29', 'Stade Yves Allainmat - Le Moustoir', 871803, 'Lorient'),
	(42, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 20:00:00+07', 'Nantes', 'Strasbourg', 'Stade de la Beaujoire - Louis Fonteneau', 871804, 'Nantes'),
	(43, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-06 22:00:00+07', 'Nice', 'Rennes', 'Allianz Riviera', 871805, 'Nice'),
	(44, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 22:05:00+07', 'Lyon', 'Montpellier', 'Groupama Stadium', 871806, 'Décines-Charpieu'),
	(45, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 02:00:00+07', 'Lens', 'Marseille', 'Stade Bollaert-Delelis', 871807, 'Lens'),
	(46, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-07 00:00:00+07', 'Reims', 'Lille', 'Stade Auguste-Delaune II', 871808, 'Reims'),
	(47, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-08 01:45:00+07', 'Estac Troyes', 'Paris Saint Germain', 'Stade de l''Aube', 871809, 'Troyes'),
	(48, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-14 20:00:00+07', 'Montpellier', 'Lorient', 'Stade de la Mosson', 871812, 'Montpellier'),
	(49, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-14 02:00:00+07', 'Paris Saint Germain', 'Ajaccio', 'Parc des Princes', 871814, 'Paris'),
	(50, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-14 20:00:00+07', 'Stade Brestois 29', 'Auxerre', 'Stade Francis-Le Blé', 871817, 'Brest'),
	(51, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-14 20:00:00+07', 'Rennes', 'Estac Troyes', 'Roazhon Park', 871818, 'Rennes'),
	(52, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-14 20:00:00+07', 'Toulouse', 'Nantes', 'Stadium de Toulouse', 871819, 'Toulouse'),
	(53, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Angers', 'Estac Troyes', 'Stade Raymond-Kopa', 871830, 'Angers'),
	(54, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Clermont Foot', 'Lorient', 'Stade Gabriel Montpied', 871831, 'Clermont-Ferrand'),
	(55, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Lille', 'Nantes', 'Decathlon Arena – Stade Pierre-Mauroy', 871832, 'Villeneuve d''Ascq'),
	(56, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Montpellier', 'Nice', 'Stade de la Mosson', 871833, 'Montpellier'),
	(57, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Lyon', 'Reims', 'Groupama Stadium', 871834, 'Décines-Charpieu'),
	(58, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Marseille', 'Stade Brestois 29', 'Stade Orange Vélodrome', 871835, 'Marseille'),
	(59, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Lens', 'Ajaccio', 'Stade Bollaert-Delelis', 871836, 'Lens'),
	(60, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Strasbourg', 'Paris Saint Germain', 'Stade de la Meinau', 871837, 'Strasbourg'),
	(61, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Rennes', 'Monaco', 'Roazhon Park', 871838, 'Rennes'),
	(62, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-05-28 02:00:00+07', 'Toulouse', 'Auxerre', 'Stadium de Toulouse', 871839, 'Toulouse'),
	(63, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Ajaccio', 'Marseille', 'Stade François Coty', 871840, 'Ajaccio'),
	(64, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Auxerre', 'Lens', 'Stade de l''Abbé Deschamps', 871841, 'Auxerre'),
	(65, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Monaco', 'Toulouse', 'Stade Louis II', 871842, 'Monaco'),
	(66, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Lorient', 'Strasbourg', 'Stade Yves Allainmat - Le Moustoir', 871843, 'Lorient'),
	(67, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Nantes', 'Angers', 'Stade de la Beaujoire - Louis Fonteneau', 871844, 'Nantes'),
	(68, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Nice', 'Lyon', 'Allianz Riviera', 871845, 'Nice'),
	(69, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Paris Saint Germain', 'Clermont Foot', 'Parc des Princes', 871846, 'Paris'),
	(70, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Stade Brestois 29', 'Rennes', 'Stade Francis-Le Blé', 871847, 'Brest'),
	(71, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Reims', 'Montpellier', 'Stade Auguste-Delaune II', 871848, 'Reims'),
	(72, '2026-12-31 11:21:57.24079+07', 'football', 'Ligue 1', '2053-06-04 02:00:00+07', 'Estac Troyes', 'Lille', 'Stade de l''Aube', 871849, 'Troyes'),
	(73, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League', '2053-05-10 02:00:00+07', 'Real Madrid', 'Manchester City', 'Estadio Santiago Bernabéu', 1022981, 'Madrid'),
	(74, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League', '2053-05-18 02:00:00+07', 'Manchester City', 'Real Madrid', 'Etihad Stadium', 1022982, 'Manchester'),
	(75, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League', '2053-05-11 02:00:00+07', 'AC Milan', 'Inter', 'Stadio Giuseppe Meazza', 1022983, 'Milano'),
	(76, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League', '2053-05-17 02:00:00+07', 'Inter', 'AC Milan', 'Stadio Giuseppe Meazza', 1022984, 'Milano'),
	(77, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League Women', '2053-04-23 20:30:00+07', 'VfL Wolfsburg W', 'Arsenal W', 'VOLKSWAGEN ARENA', 1019860, 'Wolfsburg'),
	(78, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League Women', '2053-05-01 23:45:00+07', 'Arsenal W', 'VfL Wolfsburg W', 'Emirates Stadium', 1019861, 'London'),
	(79, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Champions League Women', '2053-04-27 23:45:00+07', 'Barcelona W', 'Chelsea W', 'Spotify Camp Nou', 1019863, 'Barcelona'),
	(80, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Europa League', '2053-05-12 02:00:00+07', 'Juventus', 'Sevilla', 'Allianz Stadium', 1022970, 'Torino'),
	(81, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Europa League', '2053-05-19 02:00:00+07', 'Sevilla', 'Juventus', 'Estadio Ramón Sánchez Pizjuán', 1022971, 'Sevilla'),
	(82, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Europa League', '2053-05-12 02:00:00+07', 'AS Roma', 'Bayer Leverkusen', 'Stadio Olimpico', 1022972, 'Roma'),
	(83, '2026-12-31 11:21:57.24079+07', 'football', 'UEFA Europa League', '2053-05-19 02:00:00+07', 'Bayer Leverkusen', 'AS Roma', 'BayArena', 1022973, 'Leverkusen');



INSERT INTO public.results VALUES
	(1, 2, 'd65e1ec1-ac6a-4d97-b4c2-469f43da5d91', 'a9b07459-a01e-447a-9ec5-919bc5da33e1', 1),
	(2, 2, 'd65e1ec1-ac6a-4d97-b4c2-469f43da5d91', '8b30718d-85f6-449a-9347-be1bac1b406c', 2);






INSERT INTO storage.buckets VALUES
	('events', 'events', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.bets_event_id_seq', 1, false);



SELECT pg_catalog.setval('public.events_id_seq', 2, true);



SELECT pg_catalog.setval('public.matchs_id_seq', 83, true);



SELECT pg_catalog.setval('public.results_id_seq', 2, true);




