-- Functional index on lower(domain) for crm_accounts.
--
-- accountMatcher.matchEvidenceToAccounts and batchMatchEvidenceToAccounts
-- look up accounts with `WHERE company_id = $1 AND lower(domain) = ANY($2)`.
-- The existing idx_crm_accounts_company_domain is plain (company_id, domain)
-- and cannot serve the `lower(domain)` predicate, forcing a tenant-scoped scan
-- on every batch (50 evidence-matching calls × N historical tenants). This
-- expression index lets PostgreSQL satisfy both call sites with an index-only
-- lookup.
--
-- The old plain-domain index is kept for any case-sensitive lookups (e.g. the
-- crm-sync upsert path) and acts as a tiny safety net.

CREATE INDEX IF NOT EXISTS idx_crm_accounts_company_lower_domain
  ON crm_accounts (company_id, lower(domain))
  WHERE domain IS NOT NULL;
