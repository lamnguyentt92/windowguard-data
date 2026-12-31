-- Tighten authenticated inserts into user_submissions so direct PostgREST
-- inserts cannot forge delivery state. API routes still insert through the
-- authenticated Supabase client, then Trigger workers update delivery fields
-- via the service_role worker-context policy.

DROP POLICY IF EXISTS "Users can insert own company submissions"
  ON public.user_submissions;

CREATE POLICY "Users can insert own company submissions"
  ON public.user_submissions
  FOR INSERT
  TO authenticated
  WITH CHECK (
    user_id = (SELECT auth.uid())
    AND delivery_status IN ('pending', 'not_configured')
    AND delivery_attempts = 0
    AND last_delivery_attempt_at IS NULL
    AND delivered_at IS NULL
    AND webhook_status IS NULL
    AND last_delivery_error IS NULL
    AND company_id IN (
      SELECT users.company_id
      FROM public.users
      WHERE users.auth_id = (SELECT auth.uid())
    )
  );

-- ROLLBACK:
-- DROP POLICY IF EXISTS "Users can insert own company submissions" ON public.user_submissions;
-- CREATE POLICY "Users can insert own company submissions"
--   ON public.user_submissions
--   FOR INSERT
--   TO authenticated
--   WITH CHECK (
--     user_id = (SELECT auth.uid())
--     AND company_id IN (
--       SELECT users.company_id
--       FROM public.users
--       WHERE users.auth_id = (SELECT auth.uid())
--     )
--   );
