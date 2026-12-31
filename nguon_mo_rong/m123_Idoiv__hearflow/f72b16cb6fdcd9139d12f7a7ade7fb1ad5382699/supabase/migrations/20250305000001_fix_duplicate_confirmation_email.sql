-- ============================================================================
-- Migration: Fix duplicate confirmation email on signup
-- ============================================================================
-- PROBLEM: When a user signs up with email/password (email confirmation enabled),
-- Supabase GoTrue sends the first confirmation email. Then the
-- signup_create_company_and_profile RPC inserts into public.users, which fires
-- the on_user_created trigger → sync_user_metadata() → UPDATE auth.users.
-- This UPDATE to the unconfirmed auth user causes GoTrue to re-send the
-- confirmation email, resulting in 2 confirmation emails.
--
-- FIX: Skip the auth.users metadata UPDATE when the user hasn't confirmed
-- their email yet (email_confirmed_at IS NULL). This is safe because:
--   1. custom_access_token_hook is the primary RLS mechanism — it reads
--      company_id from public.users at token issuance time.
--   2. OAuth users are auto-confirmed, so the trigger still fires for them.
--   3. Local dev has enable_confirmations=false, so email_confirmed_at is
--      always set — trigger works normally in development.
--   4. The RLS helper company_id() falls back to app_metadata but primarily
--      uses the root-level JWT claim set by custom_access_token_hook.
--
-- REFERENCES: TASK-B.26
-- ============================================================================

CREATE OR REPLACE FUNCTION public.sync_user_metadata()
RETURNS TRIGGER AS $$
DECLARE
  v_email_confirmed_at TIMESTAMPTZ;
BEGIN
  -- Check if the auth user has confirmed their email.
  -- When email confirmations are enabled (e.g., staging/production),
  -- newly signed-up users have email_confirmed_at = NULL.
  -- Updating auth.users for unconfirmed users causes GoTrue to
  -- re-send the confirmation email, resulting in duplicates.
  SELECT email_confirmed_at INTO v_email_confirmed_at
  FROM auth.users
  WHERE id = NEW.auth_id;

  IF v_email_confirmed_at IS NULL THEN
    -- User hasn't confirmed email yet (e.g., just signed up via email/password).
    -- Skip the auth.users UPDATE to prevent duplicate confirmation emails.
    -- The custom_access_token_hook will set company_id in JWT claims
    -- when the user eventually confirms and logs in.
    RETURN NEW;
  END IF;

  -- User's email is confirmed (OAuth users, local dev, or re-running trigger).
  -- Safe to update auth.users metadata.
  UPDATE auth.users
  SET raw_app_meta_data = jsonb_set(
    COALESCE(raw_app_meta_data, '{}'::jsonb),
    '{company_id}',
    to_jsonb(NEW.company_id)
  )
  WHERE id = NEW.auth_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = '';

-- Trigger definition unchanged — just re-declare for clarity
DROP TRIGGER IF EXISTS on_user_created ON public.users;
CREATE TRIGGER on_user_created
  AFTER INSERT ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.sync_user_metadata();
