-- Add missing fully blocked states for PLLAY real-prize games
INSERT INTO jurisdiction_rules (country_code, state_code, is_blocked, block_reason, notes, eligibility_criteria)
VALUES 
  ('US', 'AZ', true, 'State gambling regulations prohibit real-money wagering', 'Arizona state law prohibits real-money skill gaming', '{}'),
  ('US', 'MT', true, 'State gambling regulations prohibit real-money wagering', 'Montana state law prohibits real-money skill gaming', '{}'),
  ('US', 'SC', true, 'State gambling regulations prohibit real-money wagering', 'South Carolina state law prohibits real-money skill gaming', '{}'),
  ('US', 'TN', true, 'State gambling regulations prohibit real-money wagering', 'Tennessee state law prohibits real-money skill gaming', '{}')
ON CONFLICT (country_code, state_code) DO UPDATE SET
  is_blocked = EXCLUDED.is_blocked,
  block_reason = EXCLUDED.block_reason,
  notes = EXCLUDED.notes,
  updated_at = now();

-- Add partial restrictions for specific game types
INSERT INTO jurisdiction_rules (country_code, state_code, is_blocked, block_reason, notes, eligibility_criteria)
VALUES 
  ('US', 'ME', false, 'Card games restricted', 'Maine restricts real-prize card games only; other game types allowed', '{"restricted_game_types": ["card_games"]}'),
  ('US', 'IN', false, 'Card games restricted', 'Indiana restricts real-prize card games only; other game types allowed', '{"restricted_game_types": ["card_games"]}'),
  ('US', 'NJ', false, 'Dominoes restricted', 'New Jersey restricts real-prize dominoes games only; other game types allowed', '{"restricted_game_types": ["dominoes"]}')
ON CONFLICT (country_code, state_code) DO UPDATE SET
  is_blocked = EXCLUDED.is_blocked,
  block_reason = EXCLUDED.block_reason,
  notes = EXCLUDED.notes,
  eligibility_criteria = EXCLUDED.eligibility_criteria,
  updated_at = now();