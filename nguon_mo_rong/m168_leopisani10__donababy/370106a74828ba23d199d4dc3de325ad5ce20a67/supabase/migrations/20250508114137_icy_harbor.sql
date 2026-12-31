/*
  # Backup System

  1. New Tables
    - backup_configs: Store backup configuration
    - backups: Track backup operations
    - backup_logs: Detailed backup logs
*/

-- Backup Configurations
CREATE TABLE backup_configs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  backup_type text NOT NULL,
  frequency text NOT NULL,
  retention_days integer NOT NULL,
  storage_path text NOT NULL,
  enabled boolean DEFAULT true,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_backup_type CHECK (backup_type IN ('full', 'incremental', 'differential')),
  CONSTRAINT valid_frequency CHECK (frequency IN ('daily', 'weekly', 'monthly'))
);

-- Backups
CREATE TABLE backups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  backup_type text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  file_path text,
  file_size bigint,
  checksum text,
  started_at timestamptz DEFAULT now(),
  completed_at timestamptz,
  error_message text,
  metadata jsonb,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_backup_type CHECK (backup_type IN ('full', 'incremental', 'differential')),
  CONSTRAINT valid_status CHECK (status IN ('pending', 'in_progress', 'completed', 'failed'))
);

-- Backup Logs
CREATE TABLE backup_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  backup_id uuid REFERENCES backups(id) ON DELETE CASCADE,
  operation text NOT NULL,
  status text NOT NULL,
  message text,
  details jsonb,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Enable RLS
ALTER TABLE backup_configs ENABLE ROW LEVEL SECURITY;
ALTER TABLE backups ENABLE ROW LEVEL SECURITY;
ALTER TABLE backup_logs ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER update_backup_configs_updated_at
  BEFORE UPDATE ON backup_configs
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_backups_updated_at
  BEFORE UPDATE ON backups
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

-- Insert default backup configurations
INSERT INTO backup_configs (backup_type, frequency, retention_days, storage_path) VALUES
  ('full', 'weekly', 30, 'backups/full'),
  ('incremental', 'daily', 7, 'backups/incremental'),
  ('differential', 'daily', 14, 'backups/differential');