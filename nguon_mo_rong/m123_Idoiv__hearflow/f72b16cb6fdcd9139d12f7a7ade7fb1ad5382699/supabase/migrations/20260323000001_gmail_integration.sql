-- ============================================================================
-- Migration: Gmail Integration
-- Created: 2026-03-23
-- Purpose: Add Gmail as an integration provider with label selection
-- ============================================================================
-- DEPENDENCIES:
--   - integrations table from 20250101000004_integration_tables.sql
--   - companies table from 20250101000003_core_tables.sql
-- ============================================================================

-- ============================================================================
-- 1. UPDATE INTEGRATIONS PROVIDER CONSTRAINT
-- ============================================================================
-- Add 'gmail' to the allowed providers list

DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.integrations'::regclass
      AND contype = 'c'
      AND conname = 'integrations_provider_check'
  LOOP
    EXECUTE format('ALTER TABLE public.integrations DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No provider constraint found, will add fresh constraint';
  END IF;
END;
$$;

ALTER TABLE integrations
ADD CONSTRAINT integrations_provider_check
CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase', 'google_meet', 'slack', 'gmail', 'manual_upload'));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';

-- ============================================================================
-- 2. UPDATE CALLS PROVIDER CONSTRAINT (if exists)
-- ============================================================================
-- Add 'gmail' to the calls table provider constraint

DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.calls'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%provider%'
  LOOP
    EXECUTE format('ALTER TABLE public.calls DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped calls constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No calls provider constraint found';
  END IF;
END;
$$;

-- Re-add calls provider constraint with gmail included
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'calls' AND column_name = 'provider'
  ) THEN
    EXECUTE 'ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check CHECK (provider IN (''zoom'', ''fireflies'', ''tally'', ''google_sheets'', ''external_supabase'', ''google_meet'', ''slack'', ''gmail'', ''manual_upload''))';
  END IF;
END;
$$;

-- ============================================================================
-- 3. GMAIL_LABELS TABLE
-- ============================================================================
-- Tracks which Gmail labels are selected for syncing by each company.
-- Users optionally select specific labels after OAuth to scope ingestion.

CREATE TABLE gmail_labels (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- Gmail label identifiers
  external_label_id TEXT NOT NULL,
  label_name TEXT NOT NULL,
  label_type TEXT NOT NULL DEFAULT 'user'
    CHECK (label_type IN ('system', 'user')),

  -- Sync settings
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  last_sync_at TIMESTAMPTZ,
  last_history_id TEXT,  -- Gmail historyId for future incremental sync

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Defense-in-depth: include company_id in unique constraint
  CONSTRAINT gmail_labels_unique
    UNIQUE (company_id, integration_id, external_label_id)
);

-- Indexes for gmail_labels
CREATE INDEX idx_gmail_labels_company ON gmail_labels(company_id);
-- sync_enabled only in WHERE clause, not in index columns (per Slack fix migration)
CREATE INDEX idx_gmail_labels_integration_enabled
  ON gmail_labels(integration_id)
  WHERE sync_enabled = true;

COMMENT ON TABLE gmail_labels IS 'Gmail labels selected for syncing by company';
COMMENT ON COLUMN gmail_labels.external_label_id IS 'Gmail label ID';
COMMENT ON COLUMN gmail_labels.label_type IS 'Label type: system or user-created';
COMMENT ON COLUMN gmail_labels.sync_enabled IS 'Whether this label should be synced';
COMMENT ON COLUMN gmail_labels.last_history_id IS 'Gmail historyId for incremental sync (v2)';

-- ============================================================================
-- 4. RLS POLICIES
-- ============================================================================

ALTER TABLE gmail_labels ENABLE ROW LEVEL SECURITY;

-- Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "gmail_labels_company_scoped_read"
  ON gmail_labels FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "gmail_labels_company_scoped_insert"
  ON gmail_labels FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "gmail_labels_company_scoped_update"
  ON gmail_labels FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "gmail_labels_company_scoped_delete"
  ON gmail_labels FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "gmail_labels_worker_access"
  ON gmail_labels AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner
ALTER TABLE gmail_labels FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 5. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.gmail_labels FROM anon;
REVOKE ALL ON public.gmail_labels FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.gmail_labels TO authenticated;
GRANT ALL ON public.gmail_labels TO service_role;

-- ============================================================================
-- 6. UPDATED_AT TRIGGER
-- ============================================================================

CREATE TRIGGER set_gmail_labels_updated_at
  BEFORE UPDATE ON gmail_labels
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
