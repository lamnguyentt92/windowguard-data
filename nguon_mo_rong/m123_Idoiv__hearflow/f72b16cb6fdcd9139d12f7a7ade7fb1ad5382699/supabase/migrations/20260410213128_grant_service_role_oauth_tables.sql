-- Fix: Grant service_role access to OAuth/MCP connector tables
--
-- The oauth_clients, oauth_authorization_codes, oauth_tokens, and api_keys
-- tables were created in 20260311000001_mcp_connector_tables.sql with RLS
-- policies for service_role, but missing table-level GRANT statements.
-- service_role bypasses RLS but still needs table-level GRANT permissions.
-- This causes "permission denied for table" (42501) errors on all OAuth
-- operations — including Dynamic Client Registration (DCR), which blocks
-- MCP clients like Claude Desktop from connecting.
--
-- Same root cause as 20260321000002_stripe_events_grant_service_role.sql.
-- ROLLBACK: REVOKE ALL ON TABLE api_keys, oauth_clients, oauth_authorization_codes, oauth_tokens FROM service_role;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE api_keys TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE oauth_clients TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE oauth_authorization_codes TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE oauth_tokens TO service_role;
