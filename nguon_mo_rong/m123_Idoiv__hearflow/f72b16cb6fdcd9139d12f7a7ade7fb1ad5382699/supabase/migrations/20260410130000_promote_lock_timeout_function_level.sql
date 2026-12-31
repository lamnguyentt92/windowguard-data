-- ============================================================================
-- Fix: Promote lock_timeout to function-level SET for consistency
-- ============================================================================
-- The previous migration (20260410125722) added statement_timeout as a
-- function-level SET but lock_timeout as SET LOCAL inside the function body.
--
-- Function-level SET is restored on function exit regardless of transaction
-- state. SET LOCAL is restored on transaction commit/rollback. If this
-- function were called within a larger transaction, the SET LOCAL lock_timeout
-- would persist beyond the function return until the outer transaction ends.
--
-- This migration promotes lock_timeout to a function-level SET for
-- consistency with statement_timeout, ensuring both are properly scoped.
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
SET lock_timeout = '3s'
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