-- ============================================================================
-- Allow Google OAuth verification test account
-- ============================================================================
-- Google requires us to allowlist their test account (petyrmanderly.705732@gmail.com)
-- for OAuth app verification review. The signup hook blocks gmail.com as a personal
-- domain, so we add an email-level allowlist check before the domain check.
-- ============================================================================

-- Update the signup restriction hook to support per-email allowlisting
CREATE OR REPLACE FUNCTION public.hook_restrict_signup_by_email_domain(event jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  user_email TEXT;
  email_domain TEXT;
  domain_rule signup_email_domain_type;
  error_message TEXT;
  -- Allowlisted emails that bypass domain checks (e.g., Google OAuth verification)
  allowlisted_emails TEXT[] := ARRAY[
    'petyrmanderly.705732@gmail.com'
  ];
BEGIN
  -- Extract email and domain (lowercase for consistency)
  user_email := lower(event->'user'->>'email');
  email_domain := split_part(user_email, '@', 2);

  -- Check email-level allowlist first (bypasses domain restrictions)
  IF user_email = ANY(allowlisted_emails) THEN
    RETURN jsonb_build_object();
  END IF;

  -- Check if domain has a rule
  SELECT type INTO domain_rule
  FROM public.signup_email_domains
  WHERE domain = email_domain;
  
  -- Determine error message based on domain type
  CASE domain_rule
    WHEN 'personal' THEN
      error_message := 'Please sign in with your work email. Personal email domains aren''t supported.';
    WHEN 'competitor' THEN
      error_message := 'This email domain isn''t eligible for access.';
    WHEN 'disposable' THEN
      error_message := 'This email domain isn''t eligible for access.';
    ELSE
      error_message := NULL;
  END CASE;
  
  -- If domain is blocked, reject signup
  IF error_message IS NOT NULL THEN
    RETURN jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', error_message
      )
    );
  END IF;
  
  -- Allow signup (no rule or explicitly allowed)
  RETURN jsonb_build_object();
END;
$$;
