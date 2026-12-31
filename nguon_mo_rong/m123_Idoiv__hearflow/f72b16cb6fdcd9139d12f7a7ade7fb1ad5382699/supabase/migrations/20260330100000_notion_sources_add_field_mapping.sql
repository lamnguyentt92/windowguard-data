-- Add field_mapping column to notion_sources
--
-- Stores purpose-aware field-to-role mappings for structured synthesis.
-- NULL means "use legacy synthesis" (backward-compatible).
-- JSONB contains a FeedbackFieldMappingConfig or EnrichmentFieldMappingConfig
-- discriminated by the "purpose" key, validated at the application layer.

ALTER TABLE notion_sources ADD COLUMN field_mapping JSONB DEFAULT NULL;

COMMENT ON COLUMN notion_sources.field_mapping IS
  'User-configured or auto-detected property-to-role mappings for structured synthesis. '
  'NULL = legacy synthesis. Discriminated by purpose: feedback or enrichment roles.';
