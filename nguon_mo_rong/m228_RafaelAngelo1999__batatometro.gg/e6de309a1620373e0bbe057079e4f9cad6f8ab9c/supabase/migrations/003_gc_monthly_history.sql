-- ==========================================
-- Batatômetro.gg — Migration 003: Histórico Mensal GC
-- ==========================================
-- Cache do histórico mensal da API Gamers Club (/box/historyFilterDate/{id}/{yyyy-MM}).
-- Meses passados são marcados como is_closed = true e nunca re-buscados,
-- pois os dados não mudam. O mês atual sempre é re-buscado no sync.

CREATE TABLE gc_monthly_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,

  -- Período no formato da API GC: "2026-03"
  month_year TEXT NOT NULL,

  -- Dados agregados do mês (vindos do GC)
  wins     INTEGER NOT NULL DEFAULT 0,
  losses   INTEGER NOT NULL DEFAULT 0,
  matches  INTEGER NOT NULL DEFAULT 0,
  total_kills  INTEGER NOT NULL DEFAULT 0,
  total_deaths INTEGER NOT NULL DEFAULT 0,

  -- Flag de "mês fechado": true quando o mês já terminou (dados imutáveis).
  -- O sync ignora linhas com is_closed = true, economizando requests.
  is_closed BOOLEAN NOT NULL DEFAULT false,

  synced_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE(player_id, month_year)
);

CREATE INDEX idx_gc_monthly_player ON gc_monthly_history(player_id, month_year DESC);
