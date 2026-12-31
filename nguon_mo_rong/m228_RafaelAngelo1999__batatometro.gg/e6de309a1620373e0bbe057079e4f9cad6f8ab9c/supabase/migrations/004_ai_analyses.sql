-- ==========================================
-- Batatômetro.gg — Migration 004: Histórico de Análises IA
-- ==========================================
-- Armazena cada análise gerada para evitar regeneração desnecessária
-- e permitir visualização de histórico.

CREATE TABLE ai_analyses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

  -- 'player_roast' | 'weekly_summary' | 'group_analysis'
  analysis_type TEXT NOT NULL,

  -- Jogador alvo (apenas para player_roast)
  player_id UUID REFERENCES players(id) ON DELETE SET NULL,

  content TEXT NOT NULL,
  generated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_ai_analyses_type_player ON ai_analyses(analysis_type, player_id, generated_at DESC);
CREATE INDEX idx_ai_analyses_generated ON ai_analyses(generated_at DESC);
