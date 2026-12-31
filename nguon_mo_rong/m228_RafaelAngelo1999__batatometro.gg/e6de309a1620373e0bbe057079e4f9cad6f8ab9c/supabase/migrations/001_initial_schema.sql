-- ==========================================
-- Batatômetro.gg — Migration 001: Schema Inicial
-- ==========================================

-- Players
CREATE TABLE players (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  gamer_club_id INTEGER NOT NULL UNIQUE,
  nickname TEXT NOT NULL,
  level INTEGER DEFAULT 0,
  current_rating INTEGER DEFAULT 0,
  is_subscriber BOOLEAN DEFAULT false,
  is_calibrating BOOLEAN DEFAULT false,
  calibration_matches INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  last_sync_at TIMESTAMPTZ
);
CREATE INDEX idx_players_gamer_club_id ON players(gamer_club_id);

-- Daily Snapshots
CREATE TABLE daily_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  snapshot_date DATE NOT NULL,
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
  bombs_defused INTEGER,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id, snapshot_date)
);
CREATE INDEX idx_snapshots_player_date ON daily_snapshots(player_id, snapshot_date);
CREATE INDEX idx_snapshots_date ON daily_snapshots(snapshot_date);

-- Matches
CREATE TABLE matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  gamer_club_match_id BIGINT UNIQUE,
  map TEXT,
  team_name_a TEXT,
  score_a INTEGER,
  team_name_b TEXT,
  score_b INTEGER,
  win BOOLEAN,
  rating_diff INTEGER,
  match_type TEXT DEFAULT 'lobby',
  -- ATENÇÃO: API não retorna timestamp de partida. played_at = momento do sync.
  played_at TIMESTAMPTZ DEFAULT now(),
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_matches_player_id ON matches(player_id);
CREATE INDEX idx_matches_played_at ON matches(played_at);
CREATE INDEX idx_matches_gc_id ON matches(gamer_club_match_id);

-- Player Medals
CREATE TABLE player_medals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  medal_id TEXT NOT NULL,
  name TEXT NOT NULL,
  category TEXT,
  medal_type TEXT,
  product_slug TEXT,
  collected_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id, medal_id)
);
CREATE INDEX idx_medals_player_id ON player_medals(player_id);

-- Player Honors
CREATE TABLE player_honors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  honor_level INTEGER,
  honor_name TEXT,
  total_medals INTEGER,
  medals_to_next_level INTEGER,
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id)
);

-- Sync Logs
CREATE TABLE sync_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID REFERENCES players(id) ON DELETE SET NULL,
  sync_type TEXT,
  status TEXT,
  error_message TEXT,
  synced_at TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_sync_logs_player_id ON sync_logs(player_id);
CREATE INDEX idx_sync_logs_synced_at ON sync_logs(synced_at);

-- Feed Events
CREATE TABLE feed_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  value DECIMAL(10,2),
  metadata JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_feed_player ON feed_events(player_id);
CREATE INDEX idx_feed_created ON feed_events(created_at DESC);
CREATE INDEX idx_feed_type ON feed_events(event_type);

-- Achievement Definitions
CREATE TABLE achievement_definitions (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT NOT NULL,
  emoji TEXT NOT NULL,
  category TEXT,
  rarity TEXT DEFAULT 'common'
);

INSERT INTO achievement_definitions VALUES
  ('sangue_frio',    'Sangue Frio',       '5 vitórias consecutivas',              '🩸', 'streak',      'rare'),
  ('entrega_tudo',   'Entrega Tudo',      '5 derrotas consecutivas',              '💀', 'streak',      'common'),
  ('tap_head',       'Tap Head',          'HS% acima de 70% em um snapshot',      '🎯', 'performance', 'epic'),
  ('turista',        'Turista',           '7+ dias sem registrar partidas',       '🐢', 'inatividade', 'common'),
  ('sem_cura',       'Sem Cura',          '3+ losses seguidas 3 semanas no mês',  '😵', 'streak',      'legendary'),
  ('clutch_god',     'Clutch God',        'Multi kills > 10 em um snapshot',      '🔥', 'performance', 'epic'),
  ('fantasma',       'Fantasma',          '30 dias sem jogar',                    '👻', 'inatividade', 'legendary'),
  ('invicto',        'Invicto',           '10 vitórias consecutivas',             '🏆', 'streak',      'legendary'),
  ('mira_laser',     'Mira Laser',        'ADR acima de 100 em um snapshot',      '💥', 'performance', 'rare'),
  ('primeira_queda', 'Primeira Queda',    'Primeira derrota registrada',          '📉', 'humor',       'common');

-- Player Achievements
CREATE TABLE player_achievements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  achievement_id TEXT NOT NULL REFERENCES achievement_definitions(id),
  unlocked_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id, achievement_id)
);
CREATE INDEX idx_achievements_player ON player_achievements(player_id);

-- Weekly Rankings
CREATE TABLE weekly_rankings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  week_start DATE NOT NULL,
  rating_start INTEGER,
  rating_end INTEGER,
  rating_delta INTEGER,
  wins INTEGER DEFAULT 0,
  losses INTEGER DEFAULT 0,
  position INTEGER,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id, week_start)
);
CREATE INDEX idx_weekly_week ON weekly_rankings(week_start DESC);

-- Challenges
CREATE TABLE challenges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  metric TEXT NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  winner_player_id UUID REFERENCES players(id) ON DELETE SET NULL,
  status TEXT DEFAULT 'active',
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Duo Stats
CREATE TABLE duo_stats (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id_a UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  player_id_b UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  matches_together INTEGER DEFAULT 0,
  wins_together INTEGER DEFAULT 0,
  losses_together INTEGER DEFAULT 0,
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(player_id_a, player_id_b)
);

-- Enable Realtime for feed_events
ALTER PUBLICATION supabase_realtime ADD TABLE feed_events;
