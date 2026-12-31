-- ============================================================================
-- Migration: Worker Audit Log (RLS & Functions)
-- ============================================================================
-- RLS policies and helper functions for the worker_audit_log table.
-- The table is created in 20250101000005_data_tables.sql.
-- ============================================================================

-- Enable RLS
ALTER TABLE worker_audit_log ENABLE ROW LEVEL SECURITY;

-- Service role can manage audit logs
CREATE POLICY "Service role can manage audit logs"
  ON worker_audit_log FOR ALL
  USING (auth.role() = 'service_role');

-- Company owners can view their company's audit logs
CREATE POLICY "Company admins can view audit logs"
  ON worker_audit_log FOR SELECT
  TO authenticated
  USING (
    company_id = public.company_id()
    AND (auth.jwt() ->> 'user_role') IN ('admin', 'owner')
  );

-- Helper function for logging credential access
CREATE OR REPLACE FUNCTION log_credential_access(
  p_company_id UUID,
  p_worker_id TEXT,
  p_operation TEXT,
  p_integration_id UUID,
  p_metadata JSONB DEFAULT NULL
) RETURNS UUID
SET search_path = public
AS $$
DECLARE
  audit_id UUID;
BEGIN
  INSERT INTO worker_audit_log (
    company_id,
    worker_id,
    operation,
    table_name,
    record_id,
    metadata
  ) VALUES (
    p_company_id,
    p_worker_id,
    p_operation,
    'integrations',
    p_integration_id,
    p_metadata
  )
  RETURNING id INTO audit_id;

  RETURN audit_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION log_credential_access TO service_role;

-- Grant table-level access to service_role (moved from 000008 to ensure table exists)
GRANT ALL ON public.worker_audit_log TO service_role;

-- Revoke unwanted default grants
REVOKE ALL ON public.worker_audit_log FROM anon;
REVOKE DELETE, INSERT, UPDATE, REFERENCES, TRIGGER, TRUNCATE ON public.worker_audit_log FROM authenticated;

-- Grant SELECT to authenticated users (required for RLS policy "Company admins can view audit logs")
GRANT SELECT ON public.worker_audit_log TO authenticated;

COMMENT ON TABLE worker_audit_log IS
  'Audit log for worker operations, especially credential access and decryption.';

-- ============================================================================
-- Worker Dead Letter Queue (DLQ)
-- ============================================================================
-- Stores background tasks that exhausted all retry attempts.
-- Enables manual replay, debugging, and monitoring of task failures.
-- ============================================================================

CREATE TABLE worker_dead_letter_queue (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

  -- Task identification
  task_id TEXT NOT NULL,
  run_id TEXT NOT NULL,

  -- Multi-tenant isolation
  company_id UUID REFERENCES companies(id) ON DELETE CASCADE,

  -- Failure details
  error TEXT NOT NULL,
  payload JSONB NOT NULL,

  -- Timestamps
  failed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  replayed_at TIMESTAMPTZ,

  -- Metadata for debugging
  attempt_count INTEGER,
  -- Error category for classification and retry decisions
  final_error_category TEXT,

  -- Payload truncation flag (true if payload exceeded 64KB and was truncated)
  payload_truncated BOOLEAN NOT NULL DEFAULT false,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for DLQ
CREATE INDEX idx_dlq_company_id ON worker_dead_letter_queue(company_id);
CREATE INDEX idx_dlq_task_id ON worker_dead_letter_queue(task_id);
CREATE INDEX idx_dlq_failed_at ON worker_dead_letter_queue(failed_at DESC);
CREATE INDEX idx_dlq_run_id ON worker_dead_letter_queue(run_id);

CREATE INDEX idx_dlq_unreplayed
  ON worker_dead_letter_queue(company_id, task_id, failed_at DESC)
  WHERE replayed_at IS NULL;

CREATE INDEX idx_dlq_error_category
  ON worker_dead_letter_queue(company_id, final_error_category, failed_at DESC)
  WHERE replayed_at IS NULL;

CREATE INDEX idx_dlq_admin_dashboard
  ON worker_dead_letter_queue(failed_at DESC, task_id, final_error_category)
  INCLUDE (run_id, company_id, attempt_count, replayed_at)
  WHERE replayed_at IS NULL;

-- RLS for DLQ
ALTER TABLE worker_dead_letter_queue ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view company DLQ entries"
  ON worker_dead_letter_queue FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Service role can manage DLQ entries"
  ON worker_dead_letter_queue FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

ALTER TABLE worker_dead_letter_queue FORCE ROW LEVEL SECURITY;

-- Explicit revokes to prevent drift (CRITICAL: anon must have NO access)
REVOKE ALL ON public.worker_dead_letter_queue FROM anon;
REVOKE ALL ON public.worker_dead_letter_queue FROM authenticated;
GRANT SELECT ON public.worker_dead_letter_queue TO authenticated;
GRANT ALL ON public.worker_dead_letter_queue TO service_role;

CREATE TRIGGER set_worker_dlq_updated_at
  BEFORE UPDATE ON worker_dead_letter_queue
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

COMMENT ON TABLE worker_dead_letter_queue IS
  'Dead letter queue for background tasks that exhausted all retry attempts.';
COMMENT ON COLUMN worker_dead_letter_queue.task_id IS
  'Trigger.dev task identifier (e.g., "backfill-ingestion")';
COMMENT ON COLUMN worker_dead_letter_queue.run_id IS
  'Trigger.dev run ID for correlation with task execution logs';
COMMENT ON COLUMN worker_dead_letter_queue.payload IS
  'Original task payload for manual replay';
COMMENT ON COLUMN worker_dead_letter_queue.replayed_at IS
  'Timestamp when this failed task was manually replayed (NULL = not replayed)';
COMMENT ON COLUMN worker_dead_letter_queue.final_error_category IS
  'Error classification: transient, permanent, rate_limit, unknown';
COMMENT ON COLUMN worker_dead_letter_queue.payload_truncated IS
  'True if the original payload exceeded 64KB and was truncated.';
