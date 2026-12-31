-- ============================================================================
-- Migration: Core Tables (Companies, Users, Company Contexts)
-- ============================================================================
-- Foundation tables for multi-tenant architecture.
-- ============================================================================

-- ============================================================================
-- COMPANIES TABLE
-- ============================================================================

CREATE TABLE companies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Identity
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  
  -- Subscription (for future billing)
  -- Tiers: free (default), starter, pro, enterprise
  subscription_tier TEXT NOT NULL DEFAULT 'free'
    CHECK (subscription_tier IN ('free', 'starter', 'pro', 'enterprise')),
  -- Status: active (default for new signups), trial (time-limited), inactive, cancelled
  -- Note: 'trial' is NOT deprecated - it's used when trial_ends_at is set.
  -- New signups default to 'active' with no trial period. Set to 'trial' with
  -- trial_ends_at when offering time-limited trials.
  subscription_status TEXT NOT NULL DEFAULT 'active'
    CHECK (subscription_status IN ('active', 'inactive', 'cancelled', 'trial')),
  trial_ends_at TIMESTAMPTZ,
  
  -- Settings
  settings JSONB NOT NULL DEFAULT '{}'::JSONB,
  
  -- Sync timing
  last_sync_at TIMESTAMPTZ,
  next_sync_at TIMESTAMPTZ,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for companies
CREATE INDEX idx_companies_slug ON companies(slug);
CREATE INDEX idx_companies_subscription ON companies(subscription_tier, subscription_status);
CREATE INDEX idx_companies_sync_time ON companies(next_sync_at) WHERE next_sync_at IS NOT NULL;

COMMENT ON TABLE companies IS 'Multi-tenant company accounts';
COMMENT ON COLUMN companies.slug IS 'URL-friendly unique identifier';
COMMENT ON COLUMN companies.settings IS 'Company-specific configuration as JSONB';

-- ============================================================================
-- USERS TABLE
-- ============================================================================

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Foreign keys
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  auth_id UUID UNIQUE NOT NULL, -- Links to auth.users
  
  -- Profile info
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  avatar_url TEXT,
  
  -- Role in company (single role per user - owner has all permissions)
  role TEXT NOT NULL DEFAULT 'member'
    CHECK (role IN ('owner', 'member')),
  
  -- Feature tracking
  last_viewed_insights_at TIMESTAMPTZ,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for users
CREATE INDEX idx_users_company ON users(company_id);
CREATE INDEX idx_users_auth ON users(auth_id);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_rls_lookup ON users(auth_id, company_id);
CREATE INDEX idx_users_last_viewed_insights ON users(auth_id, last_viewed_insights_at);

COMMENT ON TABLE users IS 'User profiles linked to auth.users';
COMMENT ON COLUMN users.auth_id IS 'References auth.users.id for Supabase Auth';
COMMENT ON COLUMN users.role IS 'User role: owner (full access) or member (read access)';
COMMENT ON COLUMN users.last_viewed_insights_at IS 'Timestamp of when the user last viewed the insights dashboard. Used to show "New" badge on insights with evidence added since this time.';

-- ============================================================================
-- COMPANY CONTEXTS TABLE
-- ============================================================================

CREATE TABLE company_contexts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  version INTEGER NOT NULL DEFAULT 1,

  -- Core context fields (required)
  company_description TEXT NOT NULL,
  product_lines JSONB NOT NULL DEFAULT '[]', -- Array of {name, description}
  target_personas JSONB NOT NULL DEFAULT '[]', -- Array of {title, seniority, department}

  -- Optional enrichment fields
  business_goals JSONB DEFAULT '[]', -- Array of strings
  use_cases JSONB DEFAULT '[]', -- Array of {name, description}
  competitors TEXT[],
  technical_stack TEXT[],
  industry VARCHAR(100),

  -- Versioning metadata
  is_active BOOLEAN NOT NULL DEFAULT true,
  effective_from TIMESTAMPTZ NOT NULL DEFAULT now(),
  effective_to TIMESTAMPTZ,
  changed_by UUID REFERENCES auth.users(id) ON DELETE SET NULL, -- FK to auth.users
  change_reason TEXT,
  change_type TEXT DEFAULT 'minor', -- minor, major
  source TEXT DEFAULT 'manual', -- 'prefilled' (AI-enriched) or 'manual' (user-entered)

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT valid_change_type CHECK (change_type IN ('minor', 'major')),
  CONSTRAINT valid_source CHECK (source IN ('prefilled', 'manual'))
);

-- Only one active context per company
CREATE UNIQUE INDEX unique_active_context 
  ON company_contexts(company_id, is_active) 
  WHERE is_active = true;

-- Indexes for company_contexts
CREATE INDEX idx_company_contexts_version ON company_contexts(company_id, version DESC);
CREATE INDEX idx_company_contexts_effective ON company_contexts(company_id, effective_from DESC);
CREATE INDEX idx_company_contexts_changed_by ON company_contexts(changed_by) WHERE changed_by IS NOT NULL;

COMMENT ON TABLE company_contexts IS 'Versioned context documents for AI processing';
COMMENT ON COLUMN company_contexts.version IS 'Monotonically increasing version number per company';
COMMENT ON COLUMN company_contexts.is_active IS 'Only one row per company should be active';
COMMENT ON COLUMN company_contexts.company_description IS 'Company description for AI context';

-- ============================================================================
-- Trigger to auto-version company contexts
-- ============================================================================

-- Versioning trigger function with advisory lock to prevent race conditions
-- SECURITY DEFINER: Required to bypass RLS when deactivating previous context.
-- The INSERT is already protected by RLS (only owners can insert), so this is safe.
CREATE OR REPLACE FUNCTION version_company_context()
RETURNS TRIGGER AS $$
BEGIN
  -- Acquire advisory lock per company to prevent race conditions
  PERFORM pg_advisory_xact_lock(hashtext(NEW.company_id::text));

  -- Deactivate previous version
  UPDATE company_contexts
  SET is_active = false,
      effective_to = now()
  WHERE company_id = NEW.company_id
    AND is_active = true
    AND id != NEW.id;

  -- Set version number
  NEW.version = COALESCE(
    (SELECT MAX(version) + 1 FROM company_contexts WHERE company_id = NEW.company_id),
    1
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER before_insert_company_context
  BEFORE INSERT ON company_contexts
  FOR EACH ROW
  EXECUTE FUNCTION version_company_context();

-- ============================================================================
-- SIGNUP EMAIL DOMAIN RESTRICTIONS
-- ============================================================================
-- Blocks/allows signups from specific email domains.
-- Uses the before_user_created auth hook.
-- ============================================================================

-- Domain rule types:
-- allow: explicitly allowed domains
-- personal: personal email domains (gmail, etc.) - blocked
-- competitor: competitor company domains - blocked  
-- disposable: temporary/throwaway email services - blocked
CREATE TYPE signup_email_domain_type AS ENUM ('allow', 'personal', 'competitor', 'disposable');

-- Table to store domain rules
CREATE TABLE public.signup_email_domains (
  id SERIAL PRIMARY KEY,
  domain TEXT UNIQUE NOT NULL,
  type signup_email_domain_type NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.signup_email_domains IS 'Email domain allow/deny rules for signup restrictions';

-- Competitor domains
INSERT INTO public.signup_email_domains (domain, type) VALUES
  ('getbagel.com', 'competitor'),
  ('enterpret.com', 'competitor'),
  ('zeda.io', 'competitor'),
  ('productboard.com', 'competitor'),
  ('dovetail.com', 'competitor'),
  ('condens.io', 'competitor'),
  ('amplitude.com', 'competitor'),
  ('kraftfull.com', 'competitor'),
  ('reforge.com', 'competitor'),
  ('usepylon.com', 'competitor');

-- Personal email domains
INSERT INTO public.signup_email_domains (domain, type) VALUES
  ('gmail.com', 'personal'),
  ('googlemail.com', 'personal'),
  ('yahoo.com', 'personal'),
  ('yahoo.co.uk', 'personal'),
  ('hotmail.com', 'personal'),
  ('outlook.com', 'personal'),
  ('live.com', 'personal'),
  ('msn.com', 'personal'),
  ('icloud.com', 'personal'),
  ('me.com', 'personal'),
  ('mac.com', 'personal'),
  ('aol.com', 'personal'),
  ('proton.me', 'personal'),
  ('protonmail.com', 'personal'),
  ('tutanota.com', 'personal'),
  ('fastmail.com', 'personal'),
  ('zoho.com', 'personal'),
  ('yandex.com', 'personal'),
  ('gmx.com', 'personal'),
  ('mail.com', 'personal'),
  ('hey.com', 'personal');

-- Disposable email domains
INSERT INTO public.signup_email_domains (domain, type) VALUES
  ('tempmail.com', 'disposable'),
  ('guerrillamail.com', 'disposable'),
  ('mailinator.com', 'disposable'),
  ('10minutemail.com', 'disposable'),
  ('throwaway.email', 'disposable'),
  ('fakeinbox.com', 'disposable'),
  ('trashmail.com', 'disposable'),
  ('yopmail.com', 'disposable');

-- Auth hook function to restrict signups by email domain
CREATE OR REPLACE FUNCTION public.hook_restrict_signup_by_email_domain(event jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  email_domain TEXT;
  domain_rule signup_email_domain_type;
  error_message TEXT;
BEGIN
  -- Extract domain from email (lowercase for consistency)
  email_domain := lower(split_part(event->'user'->>'email', '@', 2));
  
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

-- Grant execute to supabase_auth_admin (required for auth hooks)
GRANT EXECUTE ON FUNCTION public.hook_restrict_signup_by_email_domain TO supabase_auth_admin;

-- Revoke from other roles for security
REVOKE EXECUTE ON FUNCTION public.hook_restrict_signup_by_email_domain FROM authenticated, anon, public;

-- ============================================================================
-- RLS for signup_email_domains
-- ============================================================================
-- Security: This table controls signup restrictions and must be protected.
-- Only service_role should have access (for admin management).
-- ============================================================================

ALTER TABLE public.signup_email_domains ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signup_email_domains FORCE ROW LEVEL SECURITY;

-- Revoke all access from public roles
REVOKE ALL ON public.signup_email_domains FROM anon;
REVOKE ALL ON public.signup_email_domains FROM authenticated;
REVOKE ALL ON public.signup_email_domains FROM public;

-- Only service_role can read/manage domain rules (explicit revoke to prevent drift)
REVOKE ALL ON public.signup_email_domains FROM service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.signup_email_domains TO service_role;

-- No RLS policies needed for anon/authenticated since they have no grants
-- service_role bypasses RLS by default
