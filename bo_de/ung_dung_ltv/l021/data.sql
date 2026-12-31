-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE activity_logs, announcement_receipts, announcements, assignment_responses, attendance, auth.identities, auth.users, channel_reads, custom_roles, dance_notes, event_assignments, events, feedback_reports, join_requests, member_usage_daily, member_usage_state, message_channel_members, message_channels, message_reads, messages, mobile_annotations, mobile_command_receipts, mobile_deleted_records, mobile_download_assets, mobile_download_manifests, mobile_download_records, mobile_record_bases, mobile_service_assignment_changes, mobile_service_assignment_state, mobile_setlist_command_receipts, mobile_workflow_attendance_changes, mobile_workflow_attendance_state, mobile_workflow_command_receipts, monthly_schedules, notifications, practice_files, prayer_requests, presentation_assets, private.mobile_announcement_edit_receipts, private.mobile_custom_role_create_receipts, private.mobile_custom_role_delete_receipts, private.mobile_custom_role_edit_receipts, private.mobile_custom_role_retirement_receipts, private.mobile_direct_conversation_receipts, private.mobile_event_deletions, private.mobile_group_channel_receipts, private.mobile_member_invitation_receipts, private.mobile_member_removal_receipts, private.mobile_member_request_batch_receipts, private.mobile_member_request_decision_receipts, private.mobile_member_role_assignment_receipts, private.mobile_message_attachment_receipts, private.mobile_ownership_transfer_receipts, private.mobile_person_permission_override_receipts, private.mobile_profile_avatar_receipts, private.mobile_profile_edit_receipts, private.mobile_reminder_edit_receipts, private.mobile_role_permission_override_receipts, private.mobile_self_member_leave_receipts, private.mobile_song_purge_receipts, private.mobile_song_restore_receipts, private.mobile_support_request_close_receipts, private.mobile_team_creation_receipts, private.mobile_team_settings_edit_receipts, private.stage_live_leases, private.worship_remote_pairing_attempts, profiles, push_subscriptions, realtime.messages, rehearsal_plans, rehearsal_task_responses, service_orders, service_templates, setlist_change_log, setlist_songs, setlist_templates, setlists, shared_edit_requests, song_edit_requests, song_favorites, song_readiness, song_versions, songs, storage.buckets, storage.objects, team_invitations, team_members, team_permission_overrides, team_settings, teams, user_annotations, user_push_tokens, wooly_help_articles, wooly_support_accounts, wooly_support_messages, wooly_support_requests, wooly_tutorial_progress, worship_remote_pairing_sessions, worship_sync_changes, worship_sync_receipts CASCADE;








INSERT INTO auth.users VALUES
	('11111111-1111-1111-1111-111111111111', 'alex.member@example.com', '{"full_name": "Alex Morgan"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.536629+07', NULL, '2026-12-31 11:22:54.536629+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$bG/fw.zT15EHM7qSsDG1peVXwrNesOlQa8L2tpRKwuKA6tExB6tWe', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('22222222-2222-2222-2222-222222222222', 'casey.member@example.com', '{"full_name": "Casey Lee"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.536629+07', NULL, '2026-12-31 11:22:54.536629+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$ORbC9wSliVLw/BtayM2KFOO9NIY3HWZZh8DDvD.8zl2N8GDm2knLa', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL),
	('33333333-3333-3333-3333-333333333333', 'jordan.member@example.com', '{"full_name": "Jordan Reed"}', '{"provider": "email", "providers": ["email"]}', '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.536629+07', NULL, '2026-12-31 11:22:54.536629+07', NULL, 'authenticated', false, '00000000-0000-0000-0000-000000000000', 'authenticated', '$2a$06$jN45vam8VWfCD7QUDpbpqOkGR0BDpzsu2Z4w7QuW5d7ZU3juCFivS', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);





















INSERT INTO public.profiles VALUES
	('11111111-1111-1111-1111-111111111111', 'Alex Morgan', 'alex.member@example.com', NULL, '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.548502+07', NULL),
	('22222222-2222-2222-2222-222222222222', 'Casey Lee', 'casey.member@example.com', NULL, '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.548502+07', NULL),
	('33333333-3333-3333-3333-333333333333', 'Jordan Reed', 'jordan.member@example.com', NULL, '2026-12-31 11:22:54.536629+07', '2026-12-31 11:22:54.548502+07', NULL);



INSERT INTO public.teams VALUES
	('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Demo Worship Team', 'DM-10001', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.549025+07', '2026-12-31 11:22:54.549025+07');


































































INSERT INTO public.events VALUES
	('dddddddd-dddd-dddd-dddd-dddddddddddd', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'service', 'Sunday Morning Worship', '2026-07-12', '09:00:00', '12:30:00', 'Main Sanctuary', NULL, '08:00:00', '08:15:00', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.552646+07', '2026-12-31 11:22:54.552646+07', 'approved', NULL, NULL, NULL, 1, NULL, NULL, '[]');



INSERT INTO public.team_members VALUES
	('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'owner', 'active', 'Worship Leader', '2026-12-31 11:22:54.549535+07', '2026-12-31 11:22:54.549535+07', '{}', NULL, NULL),
	('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'band_member', 'active', 'Vocals', '2026-12-31 11:22:54.549535+07', '2026-12-31 11:22:54.549535+07', '{}', NULL, NULL),
	('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb3', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '33333333-3333-3333-3333-333333333333', 'band_member', 'active', 'Guitar', '2026-12-31 11:22:54.549535+07', '2026-12-31 11:22:54.549535+07', '{}', NULL, NULL);



INSERT INTO public.setlists VALUES
	('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'Sunday Service', '2026-07-12', 'Main Sanctuary', '08:00:00', '08:15:00', '{"09:00 AM","11:00 AM"}', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', NULL, '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.554521+07', '2026-12-31 11:22:54.556375+07', '{}', NULL, 4);

































INSERT INTO public.songs VALUES
	('cccccccc-cccc-cccc-cccc-ccccccccccc1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Classic Song', 'Demo Writer', 'G', 76, '4/4', 'G Em\nSample classic line one\nC\nSample classic line two\nD\nSample classic line three', NULL, NULL, NULL, '{Classic,Worship}', 'approved', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.550621+07', '2026-12-31 11:22:54.550621+07', NULL, NULL, NULL, 1, NULL),
	('cccccccc-cccc-cccc-cccc-ccccccccccc2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Opening Song', 'Demo Writer', 'B', 90, '4/4', 'B\nOpening line for the demo verse\nE\nSecond line for the demo verse', NULL, NULL, NULL, '{Praise,Upbeat}', 'approved', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.550621+07', '2026-12-31 11:22:54.550621+07', NULL, NULL, NULL, 1, NULL),
	('cccccccc-cccc-cccc-cccc-ccccccccccc3', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Closing Song', 'Demo Writer', 'F', 66, '4/4', 'F\nSample declaration line one\nC G Am\nSample declaration line two', NULL, NULL, NULL, '{Declaration,Anthem}', 'approved', '11111111-1111-1111-1111-111111111111', '2026-12-31 11:22:54.550621+07', '2026-12-31 11:22:54.550621+07', NULL, NULL, NULL, 1, NULL);






























INSERT INTO public.setlist_songs VALUES
	('579917da-f0b6-4978-864b-91e9962f9092', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'cccccccc-cccc-cccc-cccc-ccccccccccc2', 1, 'B', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', NULL, '2026-12-31 11:22:54.556375+07', NULL, NULL, NULL, NULL, NULL, '2026-12-31 11:22:54.556375+07', 1),
	('d8706de0-d94a-4e2d-a903-a94f3deeb436', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'cccccccc-cccc-cccc-cccc-ccccccccccc1', 2, 'G', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', NULL, '2026-12-31 11:22:54.556375+07', NULL, NULL, NULL, NULL, NULL, '2026-12-31 11:22:54.556375+07', 1),
	('b27f350c-d815-4055-a0df-5110280ec429', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'cccccccc-cccc-cccc-cccc-ccccccccccc3', 3, 'F', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', NULL, '2026-12-31 11:22:54.556375+07', NULL, NULL, NULL, NULL, NULL, '2026-12-31 11:22:54.556375+07', 1);



























































































































INSERT INTO public.worship_sync_changes OVERRIDING SYSTEM VALUE VALUES
	(1, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'song', 'cccccccc-cccc-cccc-cccc-ccccccccccc1', 'upsert', 1, '{"id": "cccccccc-cccc-cccc-cccc-ccccccccccc1", "bpm": 76, "tags": ["Classic", "Worship"], "album": null, "title": "Classic Song", "artist": "Demo Writer", "status": "approved", "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "image_url": null, "created_at": "2026-12-31T11:22:54.550621+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.550621+07:00", "seed_source": null, "spotify_url": null, "youtube_url": null, "original_key": "G", "lyrics_chords": "G Em\\nSample classic line one\\nC\\nSample classic line two\\nD\\nSample classic line three", "sync_revision": 1, "time_signature": "4/4", "nashville_numbers": null}', '2026-12-31 11:22:54.550621+07'),
	(2, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'song', 'cccccccc-cccc-cccc-cccc-ccccccccccc2', 'upsert', 1, '{"id": "cccccccc-cccc-cccc-cccc-ccccccccccc2", "bpm": 90, "tags": ["Praise", "Upbeat"], "album": null, "title": "Opening Song", "artist": "Demo Writer", "status": "approved", "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "image_url": null, "created_at": "2026-12-31T11:22:54.550621+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.550621+07:00", "seed_source": null, "spotify_url": null, "youtube_url": null, "original_key": "B", "lyrics_chords": "B\\nOpening line for the demo verse\\nE\\nSecond line for the demo verse", "sync_revision": 1, "time_signature": "4/4", "nashville_numbers": null}', '2026-12-31 11:22:54.550621+07'),
	(3, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'song', 'cccccccc-cccc-cccc-cccc-ccccccccccc3', 'upsert', 1, '{"id": "cccccccc-cccc-cccc-cccc-ccccccccccc3", "bpm": 66, "tags": ["Declaration", "Anthem"], "album": null, "title": "Closing Song", "artist": "Demo Writer", "status": "approved", "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "image_url": null, "created_at": "2026-12-31T11:22:54.550621+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.550621+07:00", "seed_source": null, "spotify_url": null, "youtube_url": null, "original_key": "F", "lyrics_chords": "F\\nSample declaration line one\\nC G Am\\nSample declaration line two", "sync_revision": 1, "time_signature": "4/4", "nashville_numbers": null}', '2026-12-31 11:22:54.550621+07'),
	(4, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'event', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'upsert', 1, '{"id": "dddddddd-dddd-dddd-dddd-dddddddddddd", "name": "Sunday Morning Worship", "type": "service", "ends_at": "12:30:00", "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "location": "Main Sanctuary", "call_time": "08:00:00", "starts_at": "09:00:00", "created_at": "2026-12-31T11:22:54.552646+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "event_date": "2026-07-12", "updated_at": "2026-12-31T11:22:54.552646+07:00", "description": null, "sync_revision": 1, "rehearsal_date": null, "rehearsal_time": "08:15:00", "approval_status": "approved", "recurrence_rule": null, "rehearsal_end_time": null, "recurrence_parent_id": null, "requested_assignments": []}', '2026-12-31 11:22:54.552646+07'),
	(5, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'upsert', 1, '{"id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "name": "Sunday Service", "notes": null, "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "event_id": "dddddddd-dddd-dddd-dddd-dddddddddddd", "location": "Main Sanctuary", "call_time": "08:00:00", "created_at": "2026-12-31T11:22:54.554521+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.554521+07:00", "setlist_date": "2026-07-12", "service_times": ["09:00 AM", "11:00 AM"], "sync_revision": 1, "rehearsal_time": "08:15:00", "leader_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "presentation_settings": {}}', '2026-12-31 11:22:54.554521+07'),
	(6, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'upsert', 2, '{"id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "name": "Sunday Service", "notes": null, "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "event_id": "dddddddd-dddd-dddd-dddd-dddddddddddd", "location": "Main Sanctuary", "call_time": "08:00:00", "created_at": "2026-12-31T11:22:54.554521+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.556375+07:00", "setlist_date": "2026-07-12", "service_times": ["09:00 AM", "11:00 AM"], "sync_revision": 2, "rehearsal_time": "08:15:00", "leader_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "presentation_settings": {}}', '2026-12-31 11:22:54.556375+07'),
	(7, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'upsert', 3, '{"id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "name": "Sunday Service", "notes": null, "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "event_id": "dddddddd-dddd-dddd-dddd-dddddddddddd", "location": "Main Sanctuary", "call_time": "08:00:00", "created_at": "2026-12-31T11:22:54.554521+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.556375+07:00", "setlist_date": "2026-07-12", "service_times": ["09:00 AM", "11:00 AM"], "sync_revision": 3, "rehearsal_time": "08:15:00", "leader_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "presentation_settings": {}}', '2026-12-31 11:22:54.556375+07'),
	(8, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'upsert', 4, '{"id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "name": "Sunday Service", "notes": null, "team_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", "event_id": "dddddddd-dddd-dddd-dddd-dddddddddddd", "location": "Main Sanctuary", "call_time": "08:00:00", "created_at": "2026-12-31T11:22:54.554521+07:00", "created_by": "11111111-1111-1111-1111-111111111111", "deleted_at": null, "updated_at": "2026-12-31T11:22:54.556375+07:00", "setlist_date": "2026-07-12", "service_times": ["09:00 AM", "11:00 AM"], "sync_revision": 4, "rehearsal_time": "08:15:00", "leader_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "presentation_settings": {}}', '2026-12-31 11:22:54.556375+07'),
	(9, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist_song', '579917da-f0b6-4978-864b-91e9962f9092', 'upsert', 1, '{"id": "579917da-f0b6-4978-864b-91e9962f9092", "notes": null, "song_id": "cccccccc-cccc-cccc-cccc-ccccccccccc2", "band_notes": null, "created_at": "2026-12-31T11:22:54.556375+07:00", "deleted_at": null, "setlist_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "song_order": 1, "updated_at": "2026-12-31T11:22:54.556375+07:00", "arrangement": null, "youtube_url": null, "assigned_key": "B", "sync_revision": 1, "lead_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "slide_settings": null}', '2026-12-31 11:22:54.556375+07'),
	(10, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist_song', 'd8706de0-d94a-4e2d-a903-a94f3deeb436', 'upsert', 1, '{"id": "d8706de0-d94a-4e2d-a903-a94f3deeb436", "notes": null, "song_id": "cccccccc-cccc-cccc-cccc-ccccccccccc1", "band_notes": null, "created_at": "2026-12-31T11:22:54.556375+07:00", "deleted_at": null, "setlist_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "song_order": 2, "updated_at": "2026-12-31T11:22:54.556375+07:00", "arrangement": null, "youtube_url": null, "assigned_key": "G", "sync_revision": 1, "lead_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2", "slide_settings": null}', '2026-12-31 11:22:54.556375+07'),
	(11, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'setlist_song', 'b27f350c-d815-4055-a0df-5110280ec429', 'upsert', 1, '{"id": "b27f350c-d815-4055-a0df-5110280ec429", "notes": null, "song_id": "cccccccc-cccc-cccc-cccc-ccccccccccc3", "band_notes": null, "created_at": "2026-12-31T11:22:54.556375+07:00", "deleted_at": null, "setlist_id": "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", "song_order": 3, "updated_at": "2026-12-31T11:22:54.556375+07:00", "arrangement": null, "youtube_url": null, "assigned_key": "F", "sync_revision": 1, "lead_member_id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1", "slide_settings": null}', '2026-12-31 11:22:54.556375+07');









INSERT INTO storage.buckets VALUES
	('practice-files', 'practice-files', NULL, false, false, 15728640, '{application/pdf,application/vnd.openxmlformats-officedocument.wordprocessingml.document,audio/mpeg,audio/wav,image/jpeg,image/png}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('profile-avatars', 'profile-avatars', NULL, true, false, 5242880, '{image/jpeg,image/png,image/webp}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('presentation-media', 'presentation-media', NULL, false, false, 5242880, '{image/jpeg,image/png,image/webp,image/gif,video/mp4,video/webm}', '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.mobile_service_assignment_changes_cursor_seq', 1, false);



SELECT pg_catalog.setval('public.mobile_workflow_attendance_changes_cursor_seq', 1, false);



SELECT pg_catalog.setval('public.worship_sync_changes_cursor_seq', 11, true);




