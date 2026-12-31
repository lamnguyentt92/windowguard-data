-- ============================================================================
-- Migration: Add statement_timeout and lock_timeout to invitation RPC
-- ============================================================================
-- Production issue: insert_invitation_within_seat_limit times out when the
-- FOR UPDATE lock on the companies row is held by another transaction.
-- Without any timeout the caller waits indefinitely until Supabase's
-- connection-level timeout kills the statement.
--
-- Fix:
--   • statement_timeout = 5 s  — hard cap on total execution time
--   • lock_timeout      = 3 s  — fail fast when the row lock is contended
--
-- The function itself runs in < 100 ms normally; the timeouts only fire
-- under lock contention.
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
SET statement_timeout = '5s'
AS $$
DECLARE
  existing_member_id uuid;
  existing_invite_id uuid;
  total_occupied int;
  result_row record;
BEGIN
  -- Fail fast if the companies row is locked by another transaction
  SET LOCAL lock_timeout = '3s';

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