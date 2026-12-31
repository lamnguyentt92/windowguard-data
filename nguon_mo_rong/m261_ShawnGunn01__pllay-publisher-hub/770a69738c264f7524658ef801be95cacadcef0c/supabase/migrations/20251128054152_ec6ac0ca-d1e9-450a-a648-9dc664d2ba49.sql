-- Create games table
CREATE TABLE public.games (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  game_id text UNIQUE NOT NULL,
  name text NOT NULL,
  description text,
  platforms text[] DEFAULT ARRAY[]::text[],
  status text NOT NULL DEFAULT 'live',
  sdk_version text,
  webhook_url text,
  logo_url text,
  total_wagers integer DEFAULT 0,
  total_revenue integer DEFAULT 0,
  unique_players integer DEFAULT 0,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  CONSTRAINT games_status_check CHECK (status IN ('live', 'test', 'paused', 'deprecated'))
);

-- Create players table (profiles separate from wallets)
CREATE TABLE public.players (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id text UNIQUE NOT NULL,
  email text,
  country_code text,
  state_code text,
  kyc_status text DEFAULT 'not_started',
  allowed_to_wager boolean DEFAULT true,
  total_wagers integer DEFAULT 0,
  total_deposits integer DEFAULT 0,
  total_withdrawals integer DEFAULT 0,
  lifetime_value integer DEFAULT 0,
  first_wager_at timestamp with time zone,
  last_active_at timestamp with time zone DEFAULT now(),
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  CONSTRAINT players_kyc_status_check CHECK (kyc_status IN ('not_started', 'pending', 'under_review', 'approved', 'rejected'))
);

-- Enable RLS on games
ALTER TABLE public.games ENABLE ROW LEVEL SECURITY;

-- RLS Policies for games
CREATE POLICY "Authenticated users can view games"
ON public.games
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Admins can insert games"
ON public.games
FOR INSERT
TO authenticated
WITH CHECK (has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "Admins can update games"
ON public.games
FOR UPDATE
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "Admins can delete games"
ON public.games
FOR DELETE
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));

-- Enable RLS on players
ALTER TABLE public.players ENABLE ROW LEVEL SECURITY;

-- RLS Policies for players
CREATE POLICY "Authenticated users can view players"
ON public.players
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Admins and moderators can update players"
ON public.players
FOR UPDATE
TO authenticated
USING (
  has_role(auth.uid(), 'admin'::app_role) 
  OR has_role(auth.uid(), 'moderator'::app_role)
);

-- Update trigger for games
CREATE TRIGGER update_games_updated_at
BEFORE UPDATE ON public.games
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Update trigger for players
CREATE TRIGGER update_players_updated_at
BEFORE UPDATE ON public.players
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Add foreign key to matches table to reference games
ALTER TABLE public.matches
ADD CONSTRAINT matches_game_id_fkey 
FOREIGN KEY (game_id) 
REFERENCES public.games(game_id) 
ON DELETE CASCADE;

-- Create index for better performance
CREATE INDEX idx_games_status ON public.games(status);
CREATE INDEX idx_games_game_id ON public.games(game_id);
CREATE INDEX idx_players_player_id ON public.players(player_id);
CREATE INDEX idx_players_country ON public.players(country_code);
CREATE INDEX idx_players_last_active ON public.players(last_active_at DESC);

-- Seed data for games
INSERT INTO public.games (game_id, name, description, platforms, status, sdk_version, total_wagers, total_revenue, unique_players) VALUES
('battle-arena-1', 'Battle Arena', 'Epic multiplayer battle royale with competitive wagering', ARRAY['iOS', 'Android', 'Web'], 'live', '2.4.1', 15234, 456780, 3421),
('pixel-warriors', 'Pixel Warriors', 'Retro-style PvP combat with real-money stakes', ARRAY['iOS', 'Android'], 'live', '1.9.2', 8765, 234560, 2156),
('space-combat', 'Space Combat', 'Sci-fi space battles with tournament modes', ARRAY['CTV', 'Web'], 'live', '3.1.0', 6543, 187920, 1834),
('racing-legends', 'Racing Legends', 'High-speed racing with head-to-head wagering', ARRAY['iOS', 'Android', 'CTV'], 'live', '2.2.5', 4321, 123450, 1567),
('trivia-master', 'Trivia Master', 'Real-time trivia competition platform', ARRAY['Web', 'iOS'], 'test', '0.8.0', 543, 12340, 234),
('strategy-conquest', 'Strategy Conquest', 'Turn-based strategy with ranked matches', ARRAY['iOS', 'Android', 'Web'], 'paused', '1.5.3', 2109, 67890, 876);

-- Seed data for players
INSERT INTO public.players (player_id, email, country_code, state_code, kyc_status, allowed_to_wager, total_wagers, total_deposits, total_withdrawals, lifetime_value, first_wager_at, last_active_at) VALUES
('player_001', 'john.doe@example.com', 'US', 'CA', 'approved', true, 156, 50000, 25000, 75000, '2023-08-15 10:23:45', now() - interval '2 hours'),
('player_002', 'sarah.smith@example.com', 'US', 'NY', 'approved', true, 234, 75000, 50000, 125000, '2023-07-22 14:12:33', now() - interval '5 hours'),
('player_003', 'mike.jones@example.com', 'GB', NULL, 'approved', true, 89, 30000, 15000, 45000, '2023-09-01 09:45:12', now() - interval '1 day'),
('player_004', 'emma.wilson@example.com', 'CA', 'ON', 'under_review', true, 45, 20000, 5000, 25000, '2023-10-10 16:30:00', now() - interval '3 days'),
('player_005', 'david.brown@example.com', 'US', 'TX', 'approved', true, 312, 100000, 80000, 180000, '2023-06-01 11:15:22', now() - interval '6 hours'),
('player_006', 'lisa.garcia@example.com', 'US', 'FL', 'pending', false, 12, 5000, 0, 5000, '2024-01-05 13:45:10', now() - interval '2 days'),
('player_007', 'chris.martinez@example.com', 'DE', NULL, 'approved', true, 178, 60000, 35000, 95000, '2023-08-20 08:20:15', now() - interval '12 hours'),
('player_008', 'anna.lee@example.com', 'US', 'WA', 'not_started', false, 3, 1000, 0, 1000, '2024-01-10 10:00:00', now() - interval '4 days'),
('player_009', 'robert.taylor@example.com', 'FR', NULL, 'approved', true, 267, 85000, 60000, 145000, '2023-07-15 12:35:40', now() - interval '8 hours'),
('player_010', 'jessica.anderson@example.com', 'US', 'CA', 'approved', true, 198, 65000, 40000, 105000, '2023-09-10 15:50:25', now() - interval '1 hour');

-- Update matches table with realistic data (connect to games and players)
INSERT INTO public.matches (match_id, game_id, match_type, status, entry_tokens, pot_tokens, winner_player_id, loser_player_id, created_at, settled_at) VALUES
('match_001', 'battle-arena-1', 'P2P', 'completed', 100, 180, 'player_001', 'player_002', now() - interval '5 hours', now() - interval '4 hours 55 minutes'),
('match_002', 'pixel-warriors', 'P2P', 'completed', 200, 360, 'player_005', 'player_007', now() - interval '3 hours', now() - interval '2 hours 50 minutes'),
('match_003', 'space-combat', 'Tournament', 'completed', 500, 4500, 'player_009', NULL, now() - interval '2 days', now() - interval '2 days' + interval '2 hours'),
('match_004', 'battle-arena-1', 'P2P', 'in_progress', 150, 270, NULL, NULL, now() - interval '30 minutes', NULL),
('match_005', 'racing-legends', 'P2P', 'disputed', 300, 540, NULL, NULL, now() - interval '6 hours', NULL),
('match_006', 'battle-arena-1', 'P2P', 'completed', 100, 180, 'player_003', 'player_004', now() - interval '1 day', now() - interval '1 day' + interval '15 minutes'),
('match_007', 'pixel-warriors', 'Tournament', 'completed', 1000, 9000, 'player_010', NULL, now() - interval '3 days', now() - interval '3 days' + interval '3 hours'),
('match_008', 'space-combat', 'P2P', 'completed', 200, 360, 'player_002', 'player_006', now() - interval '12 hours', now() - interval '11 hours 45 minutes'),
('match_009', 'racing-legends', 'P2P', 'pending', 150, 270, NULL, NULL, now() - interval '5 minutes', NULL),
('match_010', 'battle-arena-1', 'P2P', 'completed', 250, 450, 'player_007', 'player_008', now() - interval '8 hours', now() - interval '7 hours 50 minutes');

-- Update player wallets with realistic balances
INSERT INTO public.player_wallets (player_id, balance_tokens, lifetime_deposits, lifetime_wagered, lifetime_winnings, lifetime_withdrawals, pending_withdrawal_tokens) VALUES
('player_001', 2500, 50000, 15600, 18000, 25000, 0),
('player_002', 5000, 75000, 23400, 28000, 50000, 1000),
('player_003', 1500, 30000, 8900, 10500, 15000, 0),
('player_004', 800, 20000, 4500, 5200, 5000, 500),
('player_005', 8000, 100000, 31200, 42000, 80000, 0),
('player_006', 500, 5000, 1200, 800, 0, 0),
('player_007', 3000, 60000, 17800, 21500, 35000, 0),
('player_008', 200, 1000, 300, 250, 0, 0),
('player_009', 6500, 85000, 26700, 35000, 60000, 2000),
('player_010', 4200, 65000, 19800, 24000, 40000, 0)
ON CONFLICT (player_id) DO NOTHING;