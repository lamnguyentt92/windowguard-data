-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE auth.identities, auth.users, gallery_items, projects, realtime.messages, site_settings, storage.buckets, storage.objects, team_members CASCADE;











INSERT INTO public.gallery_items VALUES
	('a4d7ef94-2ddd-4288-aa69-14cac5b85b48', '33kV Primary Substation Transformer Installation', 'installations', NULL, '33kV Primary Substation Transformer Installation in Tema', 1, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('af10f9c8-9502-4ce2-86c8-0c0495b9af39', 'FLIR Thermal Imaging & Thermographic Scan', 'maintenance', NULL, 'FLIR Thermal Analysis on 1600A Busbar Joint', 2, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('7b233182-7d6a-44ff-ae01-9adf43d77f10', 'Power Quality Harmonic Analyzer Deployment', 'audits', NULL, 'IEC Class A 7-Day Power Logging in Spintex', 3, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('94dcb794-43e0-4b9b-bfe5-bf5cd7f4e34a', '750kWp Commercial Solar PV Array Installation', 'solar_custom', NULL, '750 kWp Commercial Solar Array in Airport Residential', 4, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('acd21a6f-dee1-48e6-aa3b-28bda582e4ba', 'Custom Motor Control Center (MCC) Panel Fabrication', 'installations', NULL, 'Form 4B MCC Panel Assembly in Accra Workshop', 5, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('c86f0cd6-f0f8-4795-880c-787190374e88', 'Emergency HV Underground Cable Jointing & TDR Testing', 'maintenance', NULL, '11kV Cable Jointing and TDR Testing in Ridge', 6, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('7fab60ba-6d7b-4847-b626-428970c540e8', 'Automated Power Factor Correction (PFC) Capacitor Bank', 'audits', NULL, '400 kVAR Detuned Capacitor Banks in Kumasi', 7, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07'),
	('d1d316a2-6212-496d-a408-bef9cd40fb17', 'Lithium BESS Energy Storage & Inverter Room', 'solar_custom', NULL, '1.2 MWh LiFePO4 BESS Storage Room in Data Center', 8, true, '2026-12-31 11:21:58.994147+07', '2026-12-31 11:21:58.994147+07');






INSERT INTO public.site_settings VALUES
	('default', NULL, NULL, NULL, NULL, '2026-12-31 11:21:58.977211+07', '2026-12-31 11:21:58.978814+07', false);



INSERT INTO public.team_members VALUES
	('b03f1e36-30a4-4330-bf31-e8624ded9dac', 'Ing. Emmanuel Modes Mensah', 'Managing Director & Lead Power Systems Engineer', '“True engineering excellence lies in building power systems that operate with zero compromise on safety and longevity.”', '{"BSc & MSc Electrical & Electronic Engineering (KNUST)","Fellow, Ghana Institution of Engineering (GhIE)","Energy Commission Certified Lead Electrical Inspector","Over 20 years leading high-voltage substation and industrial grid projects"}', NULL, 'https://linkedin.com/in/modes-power-lead', 1, true, '2026-12-31 11:21:59.000235+07', '2026-12-31 11:21:59.000235+07'),
	('1d809f95-306c-4029-b2f9-27e6e628faf1', 'Ing. Kwabena Osei-Tutu', 'Head of Industrial Projects & Substation Engineering', '“Precision in substation protection and switchgear timing is what prevents single-point failure across industrial plants.”', '{"BSc Electrical Engineering (University of Mines & Technology, Tarkwa)","Professional Member, GhIE & IEEE Power & Energy Society","Specialist in 33kV/11kV Protection Relay Coordination and Vacuum Switchgear","14+ years in heavy industrial and mining electrification"}', NULL, 'https://linkedin.com/in/modes-substation-head', 2, true, '2026-12-31 11:21:59.000235+07', '2026-12-31 11:21:59.000235+07'),
	('1b841abe-1cdf-4b6c-b520-1bc081902e08', 'Abena Serwaa Boateng', 'Director of Renewable Energy & Microgrids', '“Integrating solar PV and battery storage isn’t just green — it is the single best hedge against industrial power costs in Africa.”', '{"BSc Mechanical & Energy Engineering, MSc Renewable Power Systems","Certified Energy Manager (CEM®) & NABCEP PV Installation Professional","Pioneered 15+ commercial solar microgrid projects across West Africa","Expert in closed-transition ATS and BESS battery chemistry management"}', NULL, 'https://linkedin.com/in/modes-renewables-lead', 3, true, '2026-12-31 11:21:59.000235+07', '2026-12-31 11:21:59.000235+07'),
	('a938d0a6-41e1-4fd8-b77f-42daf0bcdb69', 'Ing. Michael Kofi Addo', 'Director of Safety, Quality Assurance & 24/7 Operations', '“In high-voltage engineering, safety isn’t a checklist — it is our culture, our duty, and our core promise to every client.”', '{"BSc Electrical Engineering (KNUST), NEBOSH International Diploma in HSE","Lead Auditor ISO 45001 (Occupational Health & Safety) & ISO 9001","Commander of Modes 24/7 Rapid Emergency Response Unit","12+ years zero-loss-time safety management in high-voltage environments"}', NULL, 'https://linkedin.com/in/modes-safety-ops', 4, true, '2026-12-31 11:21:59.000235+07', '2026-12-31 11:21:59.000235+07');






INSERT INTO storage.buckets VALUES
	('gallery', 'gallery', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('projects', 'projects', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('team', 'team', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('media', 'media', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('settings', 'settings', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







