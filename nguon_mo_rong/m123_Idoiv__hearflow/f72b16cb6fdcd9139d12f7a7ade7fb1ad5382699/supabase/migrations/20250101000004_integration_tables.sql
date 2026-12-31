-- ============================================================================
-- Migration: Integration Tables (Integrations, Calls)
-- ============================================================================
-- DEPENDENCY: Requires companies table from 20250101000003_core_tables.sql
-- Tables for external service integrations and call data ingestion.
-- This file MUST run after core_tables.sql in migration order.
-- ============================================================================

-- ============================================================================
-- INTEGRATIONS TABLE
-- ============================================================================
-- 
-- Integration Status Lifecycle:
--   pending  → User initiated OAuth but hasn't completed callback yet
--   active   → OAuth completed, credentials stored, ready for sync
--   inactive → User manually disabled the integration
--   revoked  → Provider revoked access (e.g., user disconnected in provider UI)
--   error    → Repeated sync failures, requires user intervention
--
-- Default is 'active' because OAuth callback only inserts after successful
-- token exchange. The 'pending' status is used by the frontend to show
-- "connecting..." state during the OAuth flow window.
-- ============================================================================

CREATE TABLE integrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- Provider info
  provider TEXT NOT NULL CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase')),
  
  -- Encrypted credentials storage
  credentials BYTEA,
  
  -- Integration status (see lifecycle documentation above)
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'inactive', 'revoked', 'error', 'pending')),
  
  -- Backfill tracking
  backfill_status TEXT DEFAULT 'pending'
    CHECK (backfill_status IN ('pending', 'in_progress', 'completed', 'failed')),
  backfill_started_at TIMESTAMPTZ,
  backfill_completed_at TIMESTAMPTZ,
  backfill_error TEXT,
  backfill_job_id TEXT,
  backfill_queued_at TIMESTAMPTZ, -- When backfill job was added to queue (for stuck job detection)
  
  -- Sync tracking
  last_sync_at TIMESTAMPTZ,
  last_sync_cursor TEXT,
  
  -- Health monitoring
  health_status TEXT DEFAULT 'healthy'
    CHECK (health_status IN ('healthy', 'degraded', 'unhealthy', 'unknown')),
  last_health_check_at TIMESTAMPTZ,
  consecutive_failures INT DEFAULT 0,
  
  -- Provider-specific metadata (e.g., external_user_id, account info)
  metadata JSONB DEFAULT '{}'::JSONB,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Only one integration per provider per company
CREATE UNIQUE INDEX unique_company_provider 
  ON integrations(company_id, provider);

-- Indexes for integrations
CREATE INDEX idx_integrations_company ON integrations(company_id);
CREATE INDEX idx_integrations_provider ON integrations(provider) WHERE status = 'active';
CREATE INDEX idx_integrations_health_check 
  ON integrations(last_health_check_at) 
  WHERE status = 'active';
CREATE INDEX idx_integrations_metadata_external_user_id 
  ON integrations((metadata->>'external_user_id'));
CREATE INDEX idx_integrations_health_status 
  ON integrations(health_status, company_id);
CREATE INDEX idx_integrations_consecutive_failures 
  ON integrations(consecutive_failures) 
  WHERE consecutive_failures > 0;
CREATE INDEX idx_integrations_backfill_job_id 
  ON integrations(backfill_job_id) 
  WHERE backfill_job_id IS NOT NULL;
CREATE INDEX idx_integrations_stuck_backfill 
  ON integrations(backfill_status, backfill_started_at) 
  WHERE backfill_status = 'in_progress';
CREATE INDEX idx_integrations_backfill_queued
  ON integrations(backfill_status, backfill_queued_at)
  WHERE backfill_status = 'pending';

COMMENT ON TABLE integrations IS 'External service integrations with encrypted credentials';
COMMENT ON COLUMN integrations.credentials IS 'PGP encrypted OAuth tokens';
COMMENT ON COLUMN integrations.backfill_status IS 'Status of historical data import: pending, in_progress, completed, failed';
COMMENT ON COLUMN integrations.health_status IS 'Current health state from monitoring';
COMMENT ON COLUMN integrations.metadata IS 'Provider-specific data like external_user_id';

-- ============================================================================
-- CALLS TABLE
-- ============================================================================

CREATE TABLE calls (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID REFERENCES integrations(id) ON DELETE SET NULL,
  
  -- External reference
  external_id TEXT NOT NULL,
  provider TEXT NOT NULL
    CHECK (provider IN ('zoom', 'fireflies', 'gong', 'chorus', 'google_meet', 'teams', 'external_supabase')),
  
  -- Call metadata
  title TEXT,
  duration_seconds INT,
  date TIMESTAMPTZ NOT NULL,
  
  -- Participants (JSONB array of {name, email, role})
  participants JSONB DEFAULT '[]'::JSONB,
  
  -- Transcript
  transcript_text TEXT,
  transcript_json JSONB, -- Structured transcript with timestamps
  
  -- Processing status
  processing_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped')),
  processing_error TEXT,
  processed_at TIMESTAMPTZ,
  
  -- Distributed lock for transcript processing
  processing_claim_token UUID,
  processing_claim_expires_at TIMESTAMPTZ,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unique external ID per company per provider
-- This allows the same external_id to exist for different providers
ALTER TABLE calls
ADD CONSTRAINT calls_company_external_provider_unique
UNIQUE (company_id, external_id, provider);

-- Indexes for calls
CREATE INDEX idx_calls_company ON calls(company_id);
CREATE INDEX idx_calls_integration ON calls(integration_id);
CREATE INDEX idx_calls_date ON calls(company_id, date DESC);
CREATE INDEX idx_calls_company_processing_status 
  ON calls(company_id, processing_status);
CREATE INDEX idx_calls_external ON calls(external_id);
CREATE INDEX idx_calls_provider ON calls(provider);
CREATE INDEX idx_calls_company_status 
  ON calls(company_id, processing_status, date DESC);
CREATE INDEX idx_calls_company_provider 
  ON calls(company_id, provider, date DESC);
CREATE INDEX idx_calls_processing_claim 
  ON calls(processing_status, processing_claim_expires_at) 
  WHERE processing_status = 'pending';

COMMENT ON TABLE calls IS 'Call recordings and transcripts from integrations';
COMMENT ON COLUMN calls.external_id IS 'Provider-specific call ID';
COMMENT ON COLUMN calls.participants IS 'Array of participant objects with name, email, role';
COMMENT ON COLUMN calls.processing_status IS 'AI processing pipeline status';
COMMENT ON COLUMN calls.processing_claim_token IS 'Token for distributed lock during transcript processing';

-- ============================================================================
-- ADDITIONAL INTEGRATION COLUMNS
-- ============================================================================
-- Columns required by worker code for error tracking and health monitoring.
-- ============================================================================

-- Add error_message column for storing general integration errors
-- (distinct from backfill_error which is backfill-specific)
ALTER TABLE integrations
  ADD COLUMN IF NOT EXISTS error_message TEXT;

-- Add backfill_transcript_count for tracking number of transcripts processed during backfill
ALTER TABLE integrations
  ADD COLUMN IF NOT EXISTS backfill_transcript_count INTEGER DEFAULT 0;

-- Add last_health_latency_ms for tracking health check latency metrics
ALTER TABLE integrations
  ADD COLUMN IF NOT EXISTS last_health_latency_ms INTEGER;

COMMENT ON COLUMN integrations.error_message IS 'Last error message from integration operations';
COMMENT ON COLUMN integrations.backfill_transcript_count IS 'Number of transcripts processed during historical backfill';
COMMENT ON COLUMN integrations.last_health_latency_ms IS 'Latency in milliseconds of the last health check';

-- ============================================================================
-- SYNC LOCKS TABLE
-- ============================================================================
-- PostgreSQL-based sync locks for atomic verification within transactions.
-- Works alongside Redis locks - Redis for fast acquisition, PostgreSQL for
-- transaction-scoped verification to prevent TOCTOU race conditions.
--
-- Pattern:
-- 1. Acquire lock in Redis (fast, prevents concurrent starts)
-- 2. Register lock in PostgreSQL with same token
-- 3. Within each data-writing transaction, verify lock atomically
-- 4. On release, remove from both Redis and PostgreSQL
-- ============================================================================

CREATE TABLE IF NOT EXISTS sync_locks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  
  CONSTRAINT unique_integration_lock UNIQUE (integration_id)
);

-- Index for efficient lock lookups and expiration checks
CREATE INDEX IF NOT EXISTS idx_sync_locks_integration 
  ON sync_locks(integration_id);
CREATE INDEX IF NOT EXISTS idx_sync_locks_expires 
  ON sync_locks(expires_at);

COMMENT ON TABLE sync_locks IS 'PostgreSQL sync locks for atomic transaction verification';
COMMENT ON COLUMN sync_locks.token IS 'Lock token matching Redis lock for ownership verification';
COMMENT ON COLUMN sync_locks.expires_at IS 'Lock expiration time, must be extended periodically';

-- Revoke default grants (internal table - no user/anon access)
REVOKE ALL ON public.sync_locks FROM anon;
REVOKE ALL ON public.sync_locks FROM authenticated;

-- Only service_role (workers) should access this table
GRANT ALL ON public.sync_locks TO service_role;

-- Enable RLS (service_role bypasses RLS by default)
ALTER TABLE sync_locks ENABLE ROW LEVEL SECURITY;
-- Force RLS for defense-in-depth (even table owner follows RLS)
ALTER TABLE sync_locks FORCE ROW LEVEL SECURITY;

-- Explicit deny-all policy for non-service roles
-- This table is internal and should only be accessed via service_role (workers)
CREATE POLICY "sync_locks_service_role_only" ON sync_locks
  FOR ALL
  TO authenticated, anon
  USING (false)
  WITH CHECK (false);
