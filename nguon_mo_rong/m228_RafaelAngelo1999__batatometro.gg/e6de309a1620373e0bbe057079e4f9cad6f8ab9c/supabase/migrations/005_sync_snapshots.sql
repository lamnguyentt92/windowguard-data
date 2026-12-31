-- ==========================================
-- Batatometro.gg — Migration 005: Snapshots por sync
-- ==========================================
-- Mantem historico detalhado por execucao de sync para graficos intradia.
-- A tabela daily_snapshots continua como visao agregada diaria (1 linha por dia).

CREATE TABLE sync_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  snapshot_date DATE NOT NULL,
  synced_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  rating INTEGER,
  rating_max INTEGER,
  rating_min INTEGER,
  level INTEGER,
  kdr DECIMAL(5,2),
  adr DECIMAL(5,2),
  kast_percent INTEGER,
  hs_percent INTEGER,
  wins INTEGER,
  losses INTEGER,
  matches_played INTEGER,
  total_kills INTEGER,
  total_deaths INTEGER,
  multi_kills INTEGER,
  first_kills INTEGER,
  bombs_planted INTEGER,
  bombs_defused INTEGER
);

CREATE INDEX idx_sync_snapshots_player_synced_at
  ON sync_snapshots(player_id, synced_at DESC);

CREATE INDEX idx_sync_snapshots_snapshot_date
  ON sync_snapshots(snapshot_date);
