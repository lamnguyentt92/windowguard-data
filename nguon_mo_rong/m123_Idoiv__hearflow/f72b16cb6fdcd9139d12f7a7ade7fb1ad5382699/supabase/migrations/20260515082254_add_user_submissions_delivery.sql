-- User submissions and webhook delivery state.
--
-- Stores feedback and integration-request submissions durably before webhook
-- delivery. Webhook workers receive only row IDs in Trigger payloads and fetch
-- the sensitive content from Postgres inside a company-scoped worker context.

CREATE TABLE IF NOT EXISTS public.user_submissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  user_email text,
  submission_type text NOT NULL CHECK (
    submission_type IN ('feedback', 'integration_request')
  ),
  integration_name text,
  content text NOT NULL CHECK (char_length(content) BETWEEN 1 AND 5000),
  delivery_status text NOT NULL DEFAULT 'pending' CHECK (
    delivery_status IN ('pending', 'delivering', 'delivered', 'failed', 'not_configured')
  ),
  delivery_attempts integer NOT NULL DEFAULT 0 CHECK (delivery_attempts >= 0),
  last_delivery_attempt_at timestamptz,
  delivered_at timestamptz,
  webhook_status integer CHECK (webhook_status BETWEEN 100 AND 599),
  last_delivery_error text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (
    (submission_type = 'integration_request' AND integration_name IS NOT NULL)
    OR (submission_type = 'feedback' AND integration_name IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_user_submissions_company_id
  ON public.user_submissions(company_id);

CREATE INDEX IF NOT EXISTS idx_user_submissions_delivery_status_created_at
  ON public.user_submissions(delivery_status, created_at);

CREATE INDEX IF NOT EXISTS idx_user_submissions_company_created_at
  ON public.user_submissions(company_id, created_at DESC);

ALTER TABLE public.user_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_submissions FORCE ROW LEVEL SECURITY;

CREATE POLICY "Users can insert own company submissions"
  ON public.user_submissions
  FOR INSERT
  TO authenticated
  WITH CHECK (
    user_id = (SELECT auth.uid())
    AND company_id IN (
      SELECT users.company_id
      FROM public.users
      WHERE users.auth_id = (SELECT auth.uid())
    )
  );

CREATE POLICY "Workers can manage scoped company submissions"
  ON public.user_submissions
  AS PERMISSIVE
  FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

REVOKE ALL ON public.user_submissions FROM anon;
REVOKE ALL ON public.user_submissions FROM authenticated;
GRANT INSERT ON public.user_submissions TO authenticated;
GRANT ALL ON public.user_submissions TO service_role;

CREATE TRIGGER set_user_submissions_updated_at
  BEFORE UPDATE ON public.user_submissions
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

COMMENT ON TABLE public.user_submissions IS
  'Durable user feedback and integration requests with webhook delivery state';
COMMENT ON COLUMN public.user_submissions.content IS
  'Raw user-submitted text. Do not emit to logs, Trigger metadata, or metrics.';
COMMENT ON COLUMN public.user_submissions.last_delivery_error IS
  'Sanitized delivery failure summary only; never store webhook URLs or response bodies.';

-- ROLLBACK: DROP TABLE IF EXISTS public.user_submissions;
