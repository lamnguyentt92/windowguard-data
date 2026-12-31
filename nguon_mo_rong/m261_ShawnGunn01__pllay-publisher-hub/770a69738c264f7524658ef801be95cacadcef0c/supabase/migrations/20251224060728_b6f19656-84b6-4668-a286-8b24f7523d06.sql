-- Create table for collusion ring history
CREATE TABLE public.collusion_ring_history (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ring_id TEXT NOT NULL,
  players TEXT[] NOT NULL,
  risk_score INTEGER NOT NULL,
  risk_level TEXT NOT NULL,
  patterns JSONB NOT NULL DEFAULT '[]',
  total_matches_between INTEGER NOT NULL DEFAULT 0,
  win_trade_score NUMERIC(5,2) NOT NULL DEFAULT 0,
  financial_flow INTEGER NOT NULL DEFAULT 0,
  detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  snapshot_date DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create index for efficient queries
CREATE INDEX idx_collusion_ring_history_ring_id ON public.collusion_ring_history(ring_id);
CREATE INDEX idx_collusion_ring_history_snapshot_date ON public.collusion_ring_history(snapshot_date);
CREATE INDEX idx_collusion_ring_history_players ON public.collusion_ring_history USING GIN(players);

-- Create table for player collusion involvement tracking
CREATE TABLE public.player_collusion_history (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  player_id TEXT NOT NULL,
  ring_id TEXT NOT NULL,
  involvement_count INTEGER NOT NULL DEFAULT 1,
  first_detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  total_rings_involved INTEGER NOT NULL DEFAULT 1,
  is_repeat_offender BOOLEAN NOT NULL DEFAULT false,
  risk_escalation_trend TEXT CHECK (risk_escalation_trend IN ('increasing', 'stable', 'decreasing')),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(player_id, ring_id)
);

-- Create index for player lookups
CREATE INDEX idx_player_collusion_history_player_id ON public.player_collusion_history(player_id);
CREATE INDEX idx_player_collusion_history_repeat_offender ON public.player_collusion_history(is_repeat_offender) WHERE is_repeat_offender = true;

-- Enable RLS
ALTER TABLE public.collusion_ring_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_collusion_history ENABLE ROW LEVEL SECURITY;

-- RLS policies for admin access (using service role in edge functions)
CREATE POLICY "Allow service role full access to collusion_ring_history"
ON public.collusion_ring_history
FOR ALL
USING (true)
WITH CHECK (true);

CREATE POLICY "Allow service role full access to player_collusion_history"
ON public.player_collusion_history
FOR ALL
USING (true)
WITH CHECK (true);

-- Add trigger for updated_at
CREATE TRIGGER update_player_collusion_history_updated_at
BEFORE UPDATE ON public.player_collusion_history
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();