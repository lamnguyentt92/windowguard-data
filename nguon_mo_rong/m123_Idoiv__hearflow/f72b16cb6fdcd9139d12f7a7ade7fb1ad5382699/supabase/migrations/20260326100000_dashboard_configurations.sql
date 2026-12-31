-- Dashboard Configurations
-- Per-user widget layout and chart preferences, stored as JSONB.
-- One configuration per user per company (UNIQUE constraint).

CREATE TABLE IF NOT EXISTS public.dashboard_configurations (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  company_id  UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  layout      JSONB NOT NULL DEFAULT '{}',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT uq_dashboard_config_user_company UNIQUE (user_id, company_id)
);

-- Index for fast lookups by user + company
CREATE INDEX IF NOT EXISTS idx_dashboard_config_user_company
  ON public.dashboard_configurations (user_id, company_id);

-- Updated_at trigger (reuse existing helper function)
DROP TRIGGER IF EXISTS set_dashboard_configurations_updated_at ON public.dashboard_configurations;
CREATE TRIGGER set_dashboard_configurations_updated_at
  BEFORE UPDATE ON public.dashboard_configurations
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- RLS
-- ============================================================================
ALTER TABLE public.dashboard_configurations ENABLE ROW LEVEL SECURITY;

-- Users can only read their own dashboard config (matched via auth.uid() → users.auth_id)
CREATE POLICY dashboard_configurations_select ON public.dashboard_configurations
  FOR SELECT TO authenticated
  USING (
    user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
    )
  );

-- Users can only insert their own config
CREATE POLICY dashboard_configurations_insert ON public.dashboard_configurations
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
    )
  );

-- Users can only update their own config
CREATE POLICY dashboard_configurations_update ON public.dashboard_configurations
  FOR UPDATE TO authenticated
  USING (
    user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
    )
  );

-- Users can only delete their own config
CREATE POLICY dashboard_configurations_delete ON public.dashboard_configurations
  FOR DELETE TO authenticated
  USING (
    user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
    )
  );

-- Grant access to authenticated role
GRANT SELECT, INSERT, UPDATE, DELETE ON public.dashboard_configurations TO authenticated;
-- Service role (workers) gets full access
GRANT ALL ON public.dashboard_configurations TO service_role;
