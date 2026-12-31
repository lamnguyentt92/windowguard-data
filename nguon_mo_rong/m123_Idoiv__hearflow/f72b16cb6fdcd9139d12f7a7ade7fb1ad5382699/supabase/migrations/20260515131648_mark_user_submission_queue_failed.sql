-- ============================================================================
-- Migration: mark_user_submission_queue_failed RPC
-- ============================================================================
-- API routes insert user_submissions with delivery_status = 'pending' before
-- enqueueing the Trigger.dev delivery task. If enqueueing fails, no worker run
-- exists to claim or fail the row. This scoped RPC lets the authenticated route
-- mark only the caller's freshly pending row as failed without granting direct
-- UPDATE privileges on user_submissions to the authenticated role.
--
-- ROLLBACK: DROP FUNCTION public.mark_user_submission_queue_failed(uuid, uuid, uuid, text);
-- ============================================================================

CREATE OR REPLACE FUNCTION public.mark_user_submission_queue_failed(
  p_submission_id uuid,
  p_company_id uuid,
  p_user_auth_id uuid,
  p_error_message text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  updated_count integer;
BEGIN
  IF p_submission_id IS NULL THEN
    RAISE EXCEPTION 'Submission ID must not be null'
      USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null'
      USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_user_auth_id IS NULL OR p_user_auth_id IS DISTINCT FROM (SELECT auth.uid()) THEN
    RAISE EXCEPTION 'User mismatch'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  UPDATE public.user_submissions AS submissions
     SET delivery_status = 'failed',
         last_delivery_error = LEFT(
           COALESCE(NULLIF(p_error_message, ''), 'Webhook queueing failed'),
           200
         )
   WHERE submissions.id = p_submission_id
     AND submissions.company_id = p_company_id
     AND submissions.user_id = (SELECT auth.uid())
     AND submissions.company_id IN (
       SELECT users.company_id
         FROM public.users
        WHERE users.auth_id = (SELECT auth.uid())
     )
     AND submissions.delivery_status = 'pending'
     AND submissions.delivery_attempts = 0
     AND submissions.last_delivery_attempt_at IS NULL
     AND submissions.delivered_at IS NULL
     AND submissions.webhook_status IS NULL;

  GET DIAGNOSTICS updated_count = ROW_COUNT;

  RETURN jsonb_build_object(
    'success', updated_count = 1,
    'updated', updated_count,
    'submission_id', p_submission_id
  );
END;
$$;

COMMENT ON FUNCTION public.mark_user_submission_queue_failed(uuid, uuid, uuid, text) IS
  'SECURITY DEFINER: marks a caller-owned pending user_submission as failed '
  'when Trigger.dev enqueueing fails. Validates auth.uid(), company ownership, '
  'and untouched delivery state before updating.';

REVOKE EXECUTE ON FUNCTION public.mark_user_submission_queue_failed(uuid, uuid, uuid, text)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.mark_user_submission_queue_failed(uuid, uuid, uuid, text)
  TO authenticated;
