-- Seed 12 months of game_stats_daily data for existing games
INSERT INTO game_stats_daily (game_id, publisher_id, stat_date, total_wagers, unique_players, total_revenue, avg_wager_size, match_type)
SELECT 
  g.game_id,
  g.publisher_id,
  (CURRENT_DATE - (n || ' days')::interval)::date as stat_date,
  (50 + floor(random() * 200))::int as total_wagers,
  (20 + floor(random() * 80))::int as unique_players,
  (5000 + floor(random() * 15000))::int as total_revenue,
  (100 + floor(random() * 400))::int as avg_wager_size,
  CASE WHEN random() > 0.5 THEN '1v1' ELSE 'tournament' END as match_type
FROM games g
CROSS JOIN generate_series(7, 364) as n
ON CONFLICT DO NOTHING;