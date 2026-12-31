-- ============================================================================
-- Migration: Data Tables (CRM Accounts, Product Areas)
-- ============================================================================
-- DEPENDENCY: Requires companies table from 20250101000003_core_tables.sql
-- Supporting tables for CRM enrichment and categorization.
-- This file MUST run after core_tables.sql in migration order.
-- ============================================================================

-- ============================================================================
-- CRM ACCOUNTS TABLE
-- ============================================================================

CREATE TABLE crm_accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- External reference
  external_id TEXT NOT NULL,
  provider TEXT NOT NULL DEFAULT 'manual'
    CHECK (provider IN ('salesforce', 'hubspot', 'manual')),
  
  -- Account info
  name TEXT NOT NULL,
  domain TEXT,
  
  -- Revenue data
  arr DECIMAL(15, 2),
  lifecycle_stage TEXT
    CHECK (lifecycle_stage IS NULL OR lifecycle_stage IN (
      'lead', 'prospect', 'customer', 'churned', 'other'
    )),
  
  -- Additional metadata
  metadata JSONB DEFAULT '{}'::JSONB,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unique external ID per company
CREATE UNIQUE INDEX unique_company_external_crm 
  ON crm_accounts(company_id, external_id);

-- Indexes for crm_accounts
CREATE INDEX idx_crm_accounts_company ON crm_accounts(company_id);
CREATE INDEX idx_crm_accounts_external ON crm_accounts(external_id);
CREATE INDEX idx_crm_accounts_arr ON crm_accounts(company_id, arr DESC) WHERE arr IS NOT NULL;
CREATE INDEX idx_crm_accounts_company_lifecycle 
  ON crm_accounts(company_id, lifecycle_stage);
CREATE INDEX idx_crm_accounts_company_domain 
  ON crm_accounts(company_id, domain) 
  WHERE domain IS NOT NULL;

COMMENT ON TABLE crm_accounts IS 'CRM account data for revenue correlation';
COMMENT ON COLUMN crm_accounts.external_id IS 'Account ID from CRM system';
COMMENT ON COLUMN crm_accounts.arr IS 'Annual Recurring Revenue';
COMMENT ON COLUMN crm_accounts.lifecycle_stage IS 'Customer lifecycle stage';

-- ============================================================================
-- PRODUCT AREAS TABLE
-- ============================================================================

CREATE TABLE product_areas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- Area info
  name TEXT NOT NULL,
  description TEXT,
  
  -- Display order
  display_order INT NOT NULL DEFAULT 0,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unique name per company
CREATE UNIQUE INDEX unique_company_area 
  ON product_areas(company_id, name);

-- Indexes for product_areas
CREATE INDEX idx_product_areas_company ON product_areas(company_id);
CREATE INDEX idx_product_areas_order ON product_areas(company_id, display_order);

-- Unique index to enable composite FK from evidence/insights tables
-- This ensures product_area_id + company_id can be referenced together
CREATE UNIQUE INDEX idx_product_areas_id_company 
  ON product_areas(id, company_id);

COMMENT ON TABLE product_areas IS 'Product areas for categorizing insights';
COMMENT ON COLUMN product_areas.display_order IS 'Order for UI display (lower = first)';

-- ============================================================================
-- EMBEDDING BACKFILL PROGRESS TABLE
-- ============================================================================

CREATE TABLE embedding_backfill_progress (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE UNIQUE,
  status TEXT NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed', 'failed', 'pending')),
  total_insights INTEGER NOT NULL DEFAULT 0,
  processed_insights INTEGER NOT NULL DEFAULT 0,
  failed_insights INTEGER NOT NULL DEFAULT 0,
  last_processed_id UUID,
  error_message TEXT,
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index for looking up progress by company
CREATE INDEX idx_embedding_backfill_progress_company 
  ON embedding_backfill_progress(company_id);

COMMENT ON TABLE embedding_backfill_progress IS 'Tracks progress of embedding backfill jobs per company';
COMMENT ON COLUMN embedding_backfill_progress.status IS 'Current status: in_progress, completed, or failed';
COMMENT ON COLUMN embedding_backfill_progress.last_processed_id IS 'ID of last successfully processed insight for resume capability';

-- ============================================================================
-- WORKER AUDIT LOG TABLE
-- ============================================================================
-- Security audit log for worker operations, particularly credential access.
-- Used for compliance (SOC2/GDPR) and security monitoring.
-- ============================================================================

CREATE TABLE worker_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- Worker identification
  worker_id TEXT NOT NULL,
  
  -- Operation details
  operation TEXT NOT NULL CHECK (operation IN ('read', 'create', 'update', 'delete', 'decrypt')),
  table_name TEXT NOT NULL,
  record_id UUID,
  
  -- Additional context
  metadata JSONB DEFAULT '{}'::JSONB,
  
  -- Timestamp
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for audit log queries
CREATE INDEX idx_worker_audit_log_company ON worker_audit_log(company_id);
CREATE INDEX idx_worker_audit_log_worker ON worker_audit_log(worker_id);
CREATE INDEX idx_worker_audit_log_operation ON worker_audit_log(company_id, operation);
CREATE INDEX idx_worker_audit_log_created ON worker_audit_log(created_at DESC);

COMMENT ON TABLE worker_audit_log IS 'Security audit log for worker operations';
COMMENT ON COLUMN worker_audit_log.worker_id IS 'Identifier of the worker process (e.g., worker:transcript-processor)';
COMMENT ON COLUMN worker_audit_log.operation IS 'Type of operation: read, create, update, delete, or decrypt';
COMMENT ON COLUMN worker_audit_log.table_name IS 'Database table involved in the operation';
COMMENT ON COLUMN worker_audit_log.record_id IS 'ID of the affected record (e.g., integration ID for credential decryption)';
COMMENT ON COLUMN worker_audit_log.metadata IS 'Additional context (timestamps, environment, etc.)';
