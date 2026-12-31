-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE article_embeddings, articles, auth.identities, auth.users, comments, favorites, likes, profiles, realtime.messages, storage.buckets, storage.objects, views CASCADE;





INSERT INTO auth.identities VALUES
	('58e0401f-a5c7-49eb-87a1-eecfb8b36d1f', '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '{"sub": "11111111-1111-1111-1111-111111111111", "email": "admin@readhub.test"}', 'email', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', NULL),
	('5d082c44-c59b-4272-aced-57260f38645b', '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '{"sub": "22222222-2222-2222-2222-222222222222", "email": "writer1@readhub.test"}', 'email', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', NULL),
	('31c7dd05-5105-4d18-aec9-0bbbda8786b5', '33333333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', '{"sub": "33333333-3333-3333-3333-333333333333", "email": "writer2@readhub.test"}', 'email', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', NULL),
	('273f6789-645c-44b8-afdc-b1fdfb3358df', '44444444-4444-4444-4444-444444444444', '44444444-4444-4444-4444-444444444444', '{"sub": "44444444-4444-4444-4444-444444444444", "email": "reader1@readhub.test"}', 'email', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', NULL),
	('8b0bb374-f83d-4ba2-88f6-ee77c965ac46', '55555555-5555-5555-5555-555555555555', '55555555-5555-5555-5555-555555555555', '{"sub": "55555555-5555-5555-5555-555555555555", "email": "reader2@readhub.test"}', 'email', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', '2026-12-31 11:22:16.408743+07', NULL);



INSERT INTO auth.users VALUES
	('11111111-1111-1111-1111-111111111111', 'admin@readhub.test', '{"full_name": "Admin ReadHub"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', NULL, '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$x6UEO6dXsnL0OaoFhSOkweWTNvveXb7bRrGMg43I.avELY57pXHMm', NULL, '', NULL, '', '2026-12-31 11:22:16.383852+07', '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('22222222-2222-2222-2222-222222222222', 'writer1@readhub.test', '{"full_name": "Writer Uno"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', NULL, '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$.Bl9YlPZ3TxHA4kC4ZmEK.AyVwbSBeU56bTIK3C7IzgmhFBycdEFi', NULL, '', NULL, '', '2026-12-31 11:22:16.383852+07', '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('33333333-3333-3333-3333-333333333333', 'writer2@readhub.test', '{"full_name": "Writer Dos"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', NULL, '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$OlvE7/fz4qX9kfTXpTX47uHJW4Z/PWTXrP.CL0X.Qkw9ZAhvF.Z1.', NULL, '', NULL, '', '2026-12-31 11:22:16.383852+07', '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('44444444-4444-4444-4444-444444444444', 'reader1@readhub.test', '{"full_name": "Reader Uno"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', NULL, '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$XojSMNn831m8SgPuPdsvyObNHiOyhI8xwJ9iLYlrgSXaxmbl2YSM2', NULL, '', NULL, '', '2026-12-31 11:22:16.383852+07', '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('55555555-5555-5555-5555-555555555555', 'reader2@readhub.test', '{"full_name": "Reader Dos"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', NULL, '2026-12-31 11:22:16.383852+07', '2026-12-31 11:22:16.383852+07', 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$haYK1iJ2WngB19ktexYESOqpVwRcHlGVeAuuc9iVsII93EyXwDT0q', NULL, '', NULL, '', '2026-12-31 11:22:16.383852+07', '', '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);



INSERT INTO public.profiles VALUES
	('11111111-1111-1111-1111-111111111111', NULL, NULL, 'reader', '2026-12-31 11:22:16.383852+07'),
	('22222222-2222-2222-2222-222222222222', NULL, NULL, 'reader', '2026-12-31 11:22:16.383852+07'),
	('33333333-3333-3333-3333-333333333333', NULL, NULL, 'reader', '2026-12-31 11:22:16.383852+07'),
	('44444444-4444-4444-4444-444444444444', NULL, NULL, 'reader', '2026-12-31 11:22:16.383852+07'),
	('55555555-5555-5555-5555-555555555555', NULL, NULL, 'reader', '2026-12-31 11:22:16.383852+07');



INSERT INTO public.articles VALUES
	('a1111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'Introducción a PostgreSQL', 'Fundamentos de bases de datos relacionales.', 'articles/writer1/intro-postgresql.md', 'articles/writer1/intro-postgresql.png', '2026-12-31 11:22:16.40918+07', true),
	('a1111111-1111-1111-1111-111111111112', '22222222-2222-2222-2222-222222222222', 'Borrador: RLS avanzado', 'Notas en progreso sobre Row Level Security.', 'articles/writer1/rls-avanzado-draft.md', NULL, '2026-12-31 11:22:16.40918+07', false),
	('a2222222-2222-2222-2222-222222222221', '33333333-3333-3333-3333-333333333333', 'Next.js 15 y App Router', 'Novedades del enrutador de aplicaciones.', 'articles/writer2/nextjs15-app-router.md', 'articles/writer2/nextjs15-app-router.png', '2026-12-31 11:22:16.40918+07', true),
	('a2222222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', 'Supabase Storage explicado', 'Cómo administrar archivos con Supabase.', 'articles/writer2/supabase-storage.md', 'articles/writer2/supabase-storage.png', '2026-12-31 11:22:16.40918+07', true);






INSERT INTO public.comments VALUES
	('7eafd7f2-3754-4e05-ba37-2f6594139080', 'a1111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', 'Excelente explicación, muy clara.', '2026-12-31 11:22:16.409569+07'),
	('6b92457b-ad46-4888-b43c-ae66f4222c8f', 'a1111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'Me sirvió para repasar los conceptos.', '2026-12-31 11:22:16.409569+07'),
	('9a354d85-f61b-4ba8-a313-87fcfef842fa', 'a2222222-2222-2222-2222-222222222221', '44444444-4444-4444-4444-444444444444', '¿Habrá una parte 2 sobre Server Actions?', '2026-12-31 11:22:16.409569+07'),
	('bc675e5e-6063-4dde-a49f-619136d12b1f', 'a2222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', 'Buen resumen, lo voy a compartir.', '2026-12-31 11:22:16.409569+07');



INSERT INTO public.favorites VALUES
	('34c94392-be70-4612-83fa-d1e28a07f12e', 'a1111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', '2026-12-31 11:22:16.410794+07'),
	('fa7f0ca6-bafc-4515-8ac9-95774c4bbbec', 'a2222222-2222-2222-2222-222222222221', '44444444-4444-4444-4444-444444444444', '2026-12-31 11:22:16.410794+07'),
	('c7b7ee7d-f3f0-462b-b724-90e50dd5a6f8', 'a2222222-2222-2222-2222-222222222222', '55555555-5555-5555-5555-555555555555', '2026-12-31 11:22:16.410794+07');



INSERT INTO public.likes VALUES
	('05ffad71-a7c9-4065-ab7e-e718dd5eca1e', 'a1111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', '2026-12-31 11:22:16.409937+07'),
	('ba252dfe-47a4-4bd3-9a59-3378a83634c3', 'a1111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', '2026-12-31 11:22:16.409937+07'),
	('064fdb64-78b4-44ca-a928-c1c10eed758b', 'a2222222-2222-2222-2222-222222222221', '44444444-4444-4444-4444-444444444444', '2026-12-31 11:22:16.409937+07'),
	('a683e277-284c-46f8-9041-e591bf165528', 'a2222222-2222-2222-2222-222222222222', '55555555-5555-5555-5555-555555555555', '2026-12-31 11:22:16.409937+07');



INSERT INTO public.views VALUES
	('de9b46e5-a39e-49be-a959-3f38e3607690', 'a1111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', '2026-12-29 11:22:16.41034+07'),
	('c91a9e47-ab26-442a-b52a-aeb97d45a317', 'a1111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', '2026-12-30 11:22:16.41034+07'),
	('2cb4f20d-7222-44e9-b1df-57e31b732900', 'a1111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', '2026-12-31 11:22:16.41034+07'),
	('9a1f1006-cd72-4e7f-be3a-35623bbcd4b0', 'a2222222-2222-2222-2222-222222222221', '55555555-5555-5555-5555-555555555555', '2026-12-31 08:22:16.41034+07'),
	('61ecf250-36f7-4bbf-ad60-9a1d290eb8a8', 'a2222222-2222-2222-2222-222222222222', '44444444-4444-4444-4444-444444444444', '2026-12-31 10:22:16.41034+07');






INSERT INTO storage.buckets VALUES
	('article-images', 'article-images', NULL, true, false, 5242880, '{image/png,image/jpeg,image/webp,image/gif}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('article-documents', 'article-documents', NULL, true, false, 10485760, '{text/plain,text/markdown,application/pdf,application/vnd.openxmlformats-officedocument.wordprocessingml.document}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');







