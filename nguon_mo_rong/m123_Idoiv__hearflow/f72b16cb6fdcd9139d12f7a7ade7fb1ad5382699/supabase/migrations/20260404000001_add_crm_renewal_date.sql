-- Add renewal_date to crm_accounts for contract renewal tracking
-- This enables HubSpot integration to surface renewal dates alongside ARR data

ALTER TABLE crm_accounts
  ADD COLUMN renewal_date DATE;

COMMENT ON COLUMN crm_accounts.renewal_date IS 'Contract renewal date from CRM (e.g. HubSpot closedate)';

-- Index for queries that filter/sort by upcoming renewals within a company
CREATE INDEX idx_crm_accounts_renewal
  ON crm_accounts(company_id, renewal_date)
  WHERE renewal_date IS NOT NULL;
