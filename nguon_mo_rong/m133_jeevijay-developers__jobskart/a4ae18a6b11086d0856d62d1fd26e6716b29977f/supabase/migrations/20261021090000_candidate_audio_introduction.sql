-- Candidate Audio Introduction: one optional audio clip per candidate, max 120s.
-- Live-joined everywhere it's shown (profile, applications, unlocked DB profiles) — never
-- snapshotted per application, unlike resume. Storage access model copies interview-cards:
-- a private bucket with NO storage policies; all authorization lives in these RPCs, and only
-- the server (service-role client) ever uploads or signs URLs.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'candidate-audio-intro',
  'candidate-audio-intro',
  false,
  5242880, -- 5MiB covers ~120s of opus/aac comfortably
  ARRAY['audio/webm', 'audio/webm;codecs=opus', 'audio/mp4', 'audio/ogg', 'audio/ogg;codecs=opus', 'audio/mpeg', 'audio/wav']
)
ON CONFLICT (id) DO NOTHING;
-- No storage.objects policies for this bucket, intentionally — see note above.

ALTER TABLE public.candidate_profiles
  ADD COLUMN IF NOT EXISTS audio_intro_path text,
  ADD COLUMN IF NOT EXISTS audio_intro_duration_seconds int
    CHECK (audio_intro_duration_seconds IS NULL OR audio_intro_duration_seconds BETWEEN 1 AND 120);

-- Candidate sets/replaces their own audio intro reference. Returns the previous storage path
-- (or NULL) so the caller (server, service-role client) can delete the old object AFTER
-- confirming this update succeeded — upload-then-swap-then-cleanup, never the other order.
-- SELECT ... FOR UPDATE + a separate UPDATE (not a self-referencing UPDATE ... RETURNING)
-- correctly captures the pre-update value and matches this codebase's existing lock pattern
-- (see unlock_candidate's job-row lock).
CREATE OR REPLACE FUNCTION public.set_candidate_audio_intro(
  _path text,
  _duration_seconds int
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _uid uuid := auth.uid();
  _old_path text;
BEGIN
  IF _uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;
  IF _path IS NULL OR length(_path) = 0 THEN
    RAISE EXCEPTION 'invalid_path';
  END IF;
  IF _duration_seconds IS NULL OR _duration_seconds < 1 OR _duration_seconds > 120 THEN
    RAISE EXCEPTION 'invalid_duration';
  END IF;

  SELECT audio_intro_path INTO _old_path
  FROM public.candidate_profiles
  WHERE user_id = _uid
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'profile_not_found';
  END IF;

  UPDATE public.candidate_profiles
  SET audio_intro_path = _path,
      audio_intro_duration_seconds = _duration_seconds
  WHERE user_id = _uid;

  RETURN _old_path;
END;
$$;

REVOKE ALL ON FUNCTION public.set_candidate_audio_intro(text, int) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_candidate_audio_intro(text, int) TO authenticated;

-- Candidate deletes their own audio intro. Returns the storage path to delete (or NULL if
-- there wasn't one) so the server performs the actual Storage removal afterward.
CREATE OR REPLACE FUNCTION public.delete_candidate_audio_intro()
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _uid uuid := auth.uid();
  _old_path text;
BEGIN
  IF _uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  SELECT audio_intro_path INTO _old_path
  FROM public.candidate_profiles
  WHERE user_id = _uid
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'profile_not_found';
  END IF;

  UPDATE public.candidate_profiles
  SET audio_intro_path = NULL,
      audio_intro_duration_seconds = NULL
  WHERE user_id = _uid;

  RETURN _old_path;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_candidate_audio_intro() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_candidate_audio_intro() TO authenticated;

-- Employer read path #1: Candidate Database unlocked profile. Mirrors
-- get_unlocked_candidate_contact exactly — raises for non-members (not a silent empty
-- result), and only returns empty for the "not yet unlocked" case.
CREATE OR REPLACE FUNCTION public.get_unlocked_candidate_audio(
  _company_id uuid,
  _candidate_user_id uuid
)
RETURNS TABLE (audio_intro_path text, audio_intro_duration_seconds int)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.has_company_membership(auth.uid(), _company_id) THEN
    RAISE EXCEPTION 'insufficient_permissions';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.candidate_unlocks
    WHERE company_id = _company_id AND candidate_user_id = _candidate_user_id
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
    SELECT cp.audio_intro_path, cp.audio_intro_duration_seconds
    FROM public.candidate_profiles cp
    WHERE cp.user_id = _candidate_user_id;
END;
$$;

REVOKE ALL ON FUNCTION public.get_unlocked_candidate_audio(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_unlocked_candidate_audio(uuid, uuid) TO authenticated;

-- Employer read path #2: an authorized job applicant (Responses page). The caller already
-- has "Employers can view applicant candidate profiles" RLS access to the candidate_profiles
-- row via the applications join, so no new RPC is required there — this RPC exists only to
-- give the applicant-id-scoped path (used when minting a signed URL) a single, auditable,
-- exception-based authorization check equivalent to get_applicant_interview_card's.
CREATE OR REPLACE FUNCTION public.get_applicant_audio_intro(_application_id uuid)
RETURNS TABLE (audio_intro_path text, audio_intro_duration_seconds int)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _app RECORD;
BEGIN
  SELECT a.candidate_id, a.company_id INTO _app
  FROM public.applications a
  WHERE a.id = _application_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'application_not_found';
  END IF;

  IF NOT public.has_company_membership(auth.uid(), _app.company_id) THEN
    RAISE EXCEPTION 'insufficient_permissions';
  END IF;

  RETURN QUERY
    SELECT cp.audio_intro_path, cp.audio_intro_duration_seconds
    FROM public.candidate_profiles cp
    WHERE cp.user_id = _app.candidate_id;
END;
$$;

REVOKE ALL ON FUNCTION public.get_applicant_audio_intro(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_applicant_audio_intro(uuid) TO authenticated;
