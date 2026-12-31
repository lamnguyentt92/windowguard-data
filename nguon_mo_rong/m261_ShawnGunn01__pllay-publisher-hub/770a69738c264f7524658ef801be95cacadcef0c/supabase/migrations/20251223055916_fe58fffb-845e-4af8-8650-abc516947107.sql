-- Create the new publishers
INSERT INTO public.publishers (name, slug, status, contact_email) VALUES
('KSA', 'ksa', 'active', 'contact@ksa.com'),
('Vegas Gems', 'vegas-gems', 'active', 'contact@vegasgems.com'),
('Galaxy Gaming', 'galaxy-gaming', 'active', 'contact@galaxygaming.com'),
('Tapzi', 'tapzi', 'active', 'contact@tapzi.com'),
('Lotomattica 2', 'lotomattica-2', 'active', 'contact@lotomattica2.com'),
('Remix', 'remix', 'active', 'contact@remix.com'),
('Sneaker Legend', 'sneaker-legend', 'active', 'contact@sneakerlegend.com'),
('BuddyBet', 'buddybet', 'active', 'contact@buddybet.com')
ON CONFLICT (slug) DO NOTHING;

-- Get package IDs
DO $$
DECLARE
  starter_pkg_id UUID;
  pro_pkg_id UUID;
  kyc_addon_id UUID;
  ai_matchmaking_id UUID;
  
  ksa_id UUID;
  vegas_gems_id UUID;
  galaxy_gaming_id UUID;
  tapzi_id UUID;
  lotomattica_id UUID;
  remix_id UUID;
  sneaker_legend_id UUID;
  buddybet_id UUID;
BEGIN
  -- Get package IDs
  SELECT id INTO starter_pkg_id FROM public.packages WHERE tier = 'starter';
  SELECT id INTO pro_pkg_id FROM public.packages WHERE tier = 'pro';
  
  -- Get add-on IDs
  SELECT id INTO kyc_addon_id FROM public.addons WHERE name = 'KYC / AML Suite';
  SELECT id INTO ai_matchmaking_id FROM public.addons WHERE name = 'AI Matchmaking Engine';
  
  -- Get publisher IDs
  SELECT id INTO ksa_id FROM public.publishers WHERE slug = 'ksa';
  SELECT id INTO vegas_gems_id FROM public.publishers WHERE slug = 'vegas-gems';
  SELECT id INTO galaxy_gaming_id FROM public.publishers WHERE slug = 'galaxy-gaming';
  SELECT id INTO tapzi_id FROM public.publishers WHERE slug = 'tapzi';
  SELECT id INTO lotomattica_id FROM public.publishers WHERE slug = 'lotomattica-2';
  SELECT id INTO remix_id FROM public.publishers WHERE slug = 'remix';
  SELECT id INTO sneaker_legend_id FROM public.publishers WHERE slug = 'sneaker-legend';
  SELECT id INTO buddybet_id FROM public.publishers WHERE slug = 'buddybet';

  -- Create subscriptions for Starter tier publishers
  -- KSA - Jan 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (ksa_id, starter_pkg_id, '2025-01-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- Vegas Gems - Jan 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (vegas_gems_id, starter_pkg_id, '2025-01-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- Galaxy Gaming - Jan 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (galaxy_gaming_id, starter_pkg_id, '2025-01-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- Remix - Jun 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (remix_id, starter_pkg_id, '2025-06-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- Sneaker Legend - Jun 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (sneaker_legend_id, starter_pkg_id, '2025-06-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- BuddyBet - Sep 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (buddybet_id, starter_pkg_id, '2025-09-01', 15000000, 'active')
  ON CONFLICT DO NOTHING;

  -- Create subscriptions for Pro tier publishers
  -- Tapzi - Jan 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (tapzi_id, pro_pkg_id, '2025-01-01', 50000000, 'active')
  ON CONFLICT DO NOTHING;
  
  -- Lotomattica 2 - Apr 2025
  INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
  VALUES (lotomattica_id, pro_pkg_id, '2025-04-01', 50000000, 'active')
  ON CONFLICT DO NOTHING;

  -- Add KYC/AML Suite to all publishers
  INSERT INTO public.publisher_addons (publisher_id, addon_id, start_date, annual_fee_cents, status) VALUES
  (ksa_id, kyc_addon_id, '2025-01-01', 7500000, 'active'),
  (vegas_gems_id, kyc_addon_id, '2025-01-01', 7500000, 'active'),
  (galaxy_gaming_id, kyc_addon_id, '2025-01-01', 7500000, 'active'),
  (tapzi_id, kyc_addon_id, '2025-01-01', 7500000, 'active'),
  (lotomattica_id, kyc_addon_id, '2025-04-01', 7500000, 'active'),
  (remix_id, kyc_addon_id, '2025-06-01', 7500000, 'active'),
  (sneaker_legend_id, kyc_addon_id, '2025-06-01', 7500000, 'active'),
  (buddybet_id, kyc_addon_id, '2025-09-01', 7500000, 'active')
  ON CONFLICT DO NOTHING;

  -- Add AI Matchmaking to Tapzi only
  INSERT INTO public.publisher_addons (publisher_id, addon_id, start_date, annual_fee_cents, status)
  VALUES (tapzi_id, ai_matchmaking_id, '2025-01-01', 9000000, 'active')
  ON CONFLICT DO NOTHING;
  
END $$;