-- Add a second game "Stack Attack" for Thndr publisher
INSERT INTO public.games (
  publisher_id,
  game_id,
  name,
  description,
  platforms,
  status,
  sdk_version,
  unique_players,
  total_wagers,
  total_revenue,
  webhook_url
) VALUES (
  'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
  'stack-attack',
  'Stack Attack',
  'Fast-paced stacking puzzle game with competitive multiplayer modes',
  ARRAY['iOS', 'Android'],
  'live',
  '2.3.0',
  89432,
  623500,
  1850000,
  'https://api.thndr.games/webhooks/stack-attack'
)
ON CONFLICT (game_id) DO UPDATE SET 
  name = EXCLUDED.name,
  unique_players = EXCLUDED.unique_players,
  total_wagers = EXCLUDED.total_wagers,
  total_revenue = EXCLUDED.total_revenue;