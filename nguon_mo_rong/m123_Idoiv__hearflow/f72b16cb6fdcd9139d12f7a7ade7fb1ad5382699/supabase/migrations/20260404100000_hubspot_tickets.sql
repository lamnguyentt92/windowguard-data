-- ============================================================================
-- HubSpot Ticket Ingestion
-- ============================================================================
-- Adds 'hubspot' to the calls table provider constraint so that HubSpot
-- support tickets can be stored and processed through the transcript pipeline.
--
-- HubSpot is a dual-purpose integration:
--   1. CRM enrichment (crm_accounts — already supported)
--   2. Support ticket ingestion (calls table — this migration)
--
-- Dependencies: 20260401000002_asana_integration.sql (current calls provider CHECK)
-- ============================================================================

-- Add 'hubspot' to calls provider CHECK constraint
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE table_name = 'calls' AND constraint_name = 'calls_provider_check'
  ) THEN
    ALTER TABLE calls DROP CONSTRAINT calls_provider_check;
    ALTER TABLE calls ADD CONSTRAINT calls_provider_check
      CHECK (provider IN (
        'zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet',
        'slack', 'gmail', 'manual_upload', 'notion', 'asana', 'hubspot'
      ));
  END IF;
END $$;

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. HubSpot added for support ticket ingestion.';
