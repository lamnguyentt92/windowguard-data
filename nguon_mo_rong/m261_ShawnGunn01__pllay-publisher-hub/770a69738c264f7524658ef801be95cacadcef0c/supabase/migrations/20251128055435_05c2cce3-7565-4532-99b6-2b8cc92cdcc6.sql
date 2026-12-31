-- Create publishers table
CREATE TABLE public.publishers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  contact_email TEXT,
  contact_phone TEXT,
  status TEXT NOT NULL DEFAULT 'active',
  api_key TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  total_games INTEGER DEFAULT 0,
  total_revenue INTEGER DEFAULT 0,
  total_players INTEGER DEFAULT 0
);

-- Add publisher_id to games table
ALTER TABLE public.games
ADD COLUMN publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE;

-- Add publisher_id to matches table
ALTER TABLE public.matches
ADD COLUMN publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE;

-- Add publisher_id to players table
ALTER TABLE public.players
ADD COLUMN publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE;

-- Create index for better query performance
CREATE INDEX idx_games_publisher_id ON public.games(publisher_id);
CREATE INDEX idx_matches_publisher_id ON public.matches(publisher_id);
CREATE INDEX idx_players_publisher_id ON public.players(publisher_id);

-- Enable RLS on publishers table
ALTER TABLE public.publishers ENABLE ROW LEVEL SECURITY;

-- RLS Policies for publishers table
CREATE POLICY "Super admins can view all publishers"
ON public.publishers
FOR SELECT
TO authenticated
USING (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Super admins can insert publishers"
ON public.publishers
FOR INSERT
TO authenticated
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Super admins can update publishers"
ON public.publishers
FOR UPDATE
TO authenticated
USING (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Super admins can delete publishers"
ON public.publishers
FOR DELETE
TO authenticated
USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Update games RLS policies to support multi-publisher access
DROP POLICY IF EXISTS "Authenticated users can view games" ON public.games;
CREATE POLICY "Users can view games"
ON public.games
FOR SELECT
TO authenticated
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR publisher_id IS NULL
);

-- Update matches RLS policies
DROP POLICY IF EXISTS "Users can view their publisher's matches" ON public.matches;
CREATE POLICY "Users can view matches"
ON public.matches
FOR SELECT
TO authenticated
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR publisher_id IS NULL
);

-- Update players RLS policies
DROP POLICY IF EXISTS "Users can view their publisher's players" ON public.players;
CREATE POLICY "Users can view players"
ON public.players
FOR SELECT
TO authenticated
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR publisher_id IS NULL
);

-- Create trigger for updating publishers updated_at
CREATE TRIGGER update_publishers_updated_at
BEFORE UPDATE ON public.publishers
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Insert sample publishers
INSERT INTO public.publishers (name, slug, contact_email, status, total_games, total_revenue, total_players)
VALUES
  ('Epic Studios', 'epic-studios', 'contact@epicstudios.com', 'active', 8, 250000, 15000),
  ('Pixel Games Inc', 'pixel-games', 'hello@pixelgames.com', 'active', 5, 180000, 12000),
  ('Retro Gaming Co', 'retro-gaming', 'info@retrogaming.com', 'active', 4, 120000, 8000),
  ('Mobile Masters', 'mobile-masters', 'support@mobilemasters.com', 'paused', 3, 90000, 5000);

-- Update existing games to have publisher_id (distribute among publishers)
UPDATE public.games
SET publisher_id = (
  SELECT id FROM public.publishers ORDER BY random() LIMIT 1
)
WHERE publisher_id IS NULL;

-- Update existing matches to have publisher_id based on their game
UPDATE public.matches m
SET publisher_id = (
  SELECT g.publisher_id FROM public.games g WHERE g.game_id = m.game_id LIMIT 1
)
WHERE publisher_id IS NULL;

-- Update existing players to have publisher_id (distribute among publishers)
UPDATE public.players
SET publisher_id = (
  SELECT id FROM public.publishers ORDER BY random() LIMIT 1
)
WHERE publisher_id IS NULL;