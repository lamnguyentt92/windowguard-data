-- ============================================================================
-- Migration: Fix function search_path mutable warnings
-- ============================================================================
-- The Supabase database linter flags functions without an explicit
-- SET search_path, because a mutable search_path can be exploited
-- by a malicious actor who prepends a schema with a trojaned object.
--
-- This migration re-creates 7 functions with SET search_path = ''
-- to harden them against search_path injection.
--
-- NOTE: The custom aggregate public.first(anyelement) is also flagged,
-- but PostgreSQL aggregates do not support SET search_path. Its underlying
-- function first_agg() already has SET search_path = '' (since the initial
-- migration 20250101000007_functions.sql), so it is safe as-is.
-- ============================================================================

-- ============================================================================
-- 1. get_team_seat_limit
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_team_seat_limit(p_tier TEXT)
RETURNS INT AS $$
BEGIN
  RETURN CASE p_tier
    WHEN 'free'       THEN 1
    WHEN 'starter'    THEN 3
    WHEN 'pro'        THEN 10
    WHEN 'enterprise' THEN NULL  -- unlimited
    ELSE NULL
  END;
END;
$$ LANGUAGE plpgsql IMMUTABLE SET search_path = '';

-- ============================================================================
-- 2. check_team_seat_limit
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_team_seat_limit()
RETURNS TRIGGER AS $$
DECLARE
  v_tier TEXT;
  v_limit INT;
  v_current_count INT;
BEGIN
  -- Lock the company row to serialize concurrent user inserts
  SELECT subscription_tier INTO v_tier
  FROM public.companies
  WHERE id = NEW.company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  v_limit := public.get_team_seat_limit(v_tier);

  IF v_limit IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT count(*) INTO v_current_count
  FROM public.users
  WHERE company_id = NEW.company_id;

  IF v_current_count >= v_limit THEN
    RAISE EXCEPTION 'Team seat limit reached: % plan allows up to % members',
      v_tier, v_limit
      USING ERRCODE = 'P0007';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = '';

-- ============================================================================
-- 3. prevent_last_owner_removal
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_last_owner_removal()
RETURNS TRIGGER AS $$
DECLARE
  v_owner_count INT;
BEGIN
  IF TG_OP = 'DELETE' AND OLD.role != 'owner' THEN
    RETURN OLD;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.role != 'owner' THEN
      RETURN NEW;
    END IF;
    IF NEW.role = 'owner' AND OLD.company_id = NEW.company_id THEN
      RETURN NEW;
    END IF;
  END IF;

  PERFORM 1 FROM public.companies WHERE id = OLD.company_id FOR UPDATE;

  SELECT count(*) INTO v_owner_count
  FROM public.users
  WHERE company_id = OLD.company_id
    AND role = 'owner'
    AND id != OLD.id;

  IF v_owner_count = 0 THEN
    RAISE EXCEPTION 'Cannot remove or demote the last owner of a company'
      USING ERRCODE = 'P0008';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = '';

-- ============================================================================
-- 4. insert_invitation_within_seat_limit
-- ============================================================================

CREATE OR REPLACE FUNCTION public.insert_invitation_within_seat_limit(
  p_company_id uuid,
  p_email text,
  p_role text,
  p_token_hash text,
  p_invited_by uuid,
  p_expires_at timestamptz,
  p_max_seats int
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  existing_member_id uuid;
  existing_invite_id uuid;
  total_occupied int;
  result_row record;
BEGIN
  PERFORM 1 FROM public.companies WHERE id = p_company_id FOR UPDATE;

  SELECT id INTO existing_member_id FROM public.users
  WHERE company_id = p_company_id AND lower(email) = lower(p_email)
  LIMIT 1;

  IF existing_member_id IS NOT NULL THEN
    RETURN jsonb_build_object('action', 'already_member', 'id', existing_member_id);
  END IF;

  UPDATE public.invitations SET status = 'expired'
  WHERE company_id = p_company_id
    AND status = 'pending'
    AND expires_at < now();

  SELECT id INTO existing_invite_id FROM public.invitations
  WHERE company_id = p_company_id
    AND lower(email) = lower(p_email)
    AND status = 'pending'
  LIMIT 1;

  IF existing_invite_id IS NOT NULL THEN
    RETURN jsonb_build_object('action', 'duplicate_invite', 'id', existing_invite_id);
  END IF;

  IF p_max_seats IS NOT NULL THEN
    SELECT (
      (SELECT count(*) FROM public.users WHERE company_id = p_company_id) +
      (SELECT count(*) FROM public.invitations WHERE company_id = p_company_id AND status = 'pending')
    ) INTO total_occupied;

    IF total_occupied >= p_max_seats THEN
      RETURN jsonb_build_object(
        'action', 'seat_limit_exceeded',
        'current', total_occupied,
        'limit', p_max_seats
      );
    END IF;
  END IF;

  INSERT INTO public.invitations (company_id, email, role, token_hash, invited_by, expires_at)
  VALUES (p_company_id, p_email, p_role, p_token_hash, p_invited_by, p_expires_at)
  RETURNING id, email, role, status, expires_at, created_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

-- ============================================================================
-- 5. upsert_integration_within_limit
-- ============================================================================

CREATE OR REPLACE FUNCTION public.upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  existing_row record;
  active_count int;
  result_row record;
BEGIN
  PERFORM 1 FROM public.companies WHERE id = p_company_id FOR UPDATE;

  SELECT id, status INTO existing_row FROM public.integrations
  WHERE company_id = p_company_id AND provider = p_provider;

  IF existing_row.id IS NOT NULL THEN
    IF existing_row.status = 'active' THEN
      RETURN jsonb_build_object('action', 'conflict', 'id', existing_row.id);
    END IF;

    UPDATE public.integrations SET
      credentials = p_encrypted_credentials::bytea,
      status = 'pending',
      backfill_status = 'pending',
      error_message = NULL,
      last_sync_at = NULL,
      updated_at = now()
    WHERE id = existing_row.id
    RETURNING id, company_id, provider, status, last_sync_at,
              last_health_check_at, error_message, metadata,
              backfill_status, created_at, updated_at
    INTO result_row;

    RETURN jsonb_build_object('action', 'updated') || to_jsonb(result_row);
  END IF;

  SELECT count(*) INTO active_count FROM public.integrations
  WHERE company_id = p_company_id AND status IN ('active', 'pending');

  IF active_count >= p_max_integrations THEN
    RETURN jsonb_build_object(
      'action', 'limit_exceeded',
      'current', active_count,
      'limit', p_max_integrations
    );
  END IF;

  INSERT INTO public.integrations (company_id, provider, credentials, status, backfill_status)
  VALUES (p_company_id, p_provider, p_encrypted_credentials::bytea, 'pending', 'pending')
  RETURNING id, company_id, provider, status, last_sync_at,
            last_health_check_at, error_message, metadata,
            backfill_status, created_at, updated_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

-- ============================================================================
-- 6. update_stripe_events_updated_at
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_stripe_events_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = '';

-- ============================================================================
-- 7. normalize_evidence_quote
-- ============================================================================

CREATE OR REPLACE FUNCTION public.normalize_evidence_quote(quote text)
RETURNS text
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
SET search_path = ''
AS $$
  SELECT lower(trim(regexp_replace(quote, '\s+', ' ', 'g')));
$$;
