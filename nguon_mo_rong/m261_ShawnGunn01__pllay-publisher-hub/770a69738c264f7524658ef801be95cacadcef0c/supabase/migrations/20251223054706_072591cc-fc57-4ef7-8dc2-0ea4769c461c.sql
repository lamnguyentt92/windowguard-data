-- Create enum for package tiers
CREATE TYPE public.package_tier AS ENUM ('starter', 'pro', 'enterprise');

-- Create packages table
CREATE TABLE public.packages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  tier package_tier NOT NULL,
  name TEXT NOT NULL,
  annual_fee_cents INTEGER NOT NULL,
  max_games INTEGER,
  max_monthly_active_players INTEGER,
  features JSONB DEFAULT '[]'::jsonb,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create add-ons table
CREATE TABLE public.addons (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  annual_fee_cents INTEGER NOT NULL,
  is_variable_pricing BOOLEAN DEFAULT false,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create publisher subscriptions table
CREATE TABLE public.publisher_subscriptions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  package_id UUID NOT NULL REFERENCES public.packages(id),
  start_date DATE NOT NULL,
  end_date DATE,
  annual_fee_cents INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'active',
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(publisher_id, package_id, start_date)
);

-- Create publisher add-ons table (many-to-many)
CREATE TABLE public.publisher_addons (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  addon_id UUID NOT NULL REFERENCES public.addons(id),
  start_date DATE NOT NULL,
  end_date DATE,
  annual_fee_cents INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'active',
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.addons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_addons ENABLE ROW LEVEL SECURITY;

-- Packages policies (viewable by all authenticated, manageable by super_admin)
CREATE POLICY "Anyone can view packages" ON public.packages FOR SELECT USING (true);
CREATE POLICY "Super admins can manage packages" ON public.packages FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Add-ons policies
CREATE POLICY "Anyone can view addons" ON public.addons FOR SELECT USING (true);
CREATE POLICY "Super admins can manage addons" ON public.addons FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Publisher subscriptions policies
CREATE POLICY "Users can view subscriptions based on publisher access" ON public.publisher_subscriptions 
  FOR SELECT USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));
CREATE POLICY "Super admins can manage subscriptions" ON public.publisher_subscriptions 
  FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Publisher add-ons policies
CREATE POLICY "Users can view publisher addons based on publisher access" ON public.publisher_addons 
  FOR SELECT USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));
CREATE POLICY "Super admins can manage publisher addons" ON public.publisher_addons 
  FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Insert the three package tiers
INSERT INTO public.packages (tier, name, annual_fee_cents, max_games, max_monthly_active_players, features) VALUES
('starter', 'Starter Publisher', 15000000, 3, 250000, '["Up to 3 games", "Up to 250,000 monthly active players", "Standard wagering engine, wallets, and escrow", "Shared infrastructure and business-hours support", "Optional feature add-ons"]'::jsonb),
('pro', 'Pro Publisher', 50000000, 10, 2000000, '["Up to 10 games", "Up to 2 million monthly active players", "Advanced wallet features and tournament infrastructure", "AI-driven matchmaking and fraud protection", "24/7 technical support and a dedicated account manager"]'::jsonb),
('enterprise', 'Enterprise Publisher', 120000000, NULL, 10000000, '["Unlimited games", "Up to 10 million monthly active players", "Dedicated infrastructure and service-level agreement", "Real-time analytics powered by Game Intelligence™", "White-label options and custom integrations (Unity, Unreal, Salesforce, Kraken Wallet, etc.)"]'::jsonb);

-- Insert the add-ons
INSERT INTO public.addons (name, description, annual_fee_cents, is_variable_pricing) VALUES
('Game Intelligence Analytics', 'Player behavior, ARPU, and wagering trend insights', 15000000, false),
('Tournament Infrastructure', 'Co-branded events, sponsor dashboards, automated payouts', 12000000, false),
('KYC / AML Suite', 'Verification, risk scoring, and fraud analytics', 7500000, false),
('AI Matchmaking Engine', 'ELO-based skill optimization and balancing', 9000000, false),
('Custom Integration Pack', 'Deep SDK/API work for bespoke systems', 20000000, true);

-- Seed Thndr with Pro Publisher subscription and some add-ons
INSERT INTO public.publisher_subscriptions (publisher_id, package_id, start_date, annual_fee_cents, status)
SELECT 
  p.id,
  pkg.id,
  '2024-01-01'::date,
  pkg.annual_fee_cents,
  'active'
FROM public.publishers p
CROSS JOIN public.packages pkg
WHERE p.slug = 'thndr' AND pkg.tier = 'pro';

-- Add Game Intelligence Analytics and Tournament Infrastructure to Thndr
INSERT INTO public.publisher_addons (publisher_id, addon_id, start_date, annual_fee_cents, status)
SELECT 
  p.id,
  a.id,
  '2024-01-01'::date,
  a.annual_fee_cents,
  'active'
FROM public.publishers p
CROSS JOIN public.addons a
WHERE p.slug = 'thndr' AND a.name IN ('Game Intelligence Analytics', 'Tournament Infrastructure');

-- Add triggers for updated_at
CREATE TRIGGER update_packages_updated_at BEFORE UPDATE ON public.packages FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_addons_updated_at BEFORE UPDATE ON public.addons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_publisher_subscriptions_updated_at BEFORE UPDATE ON public.publisher_subscriptions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_publisher_addons_updated_at BEFORE UPDATE ON public.publisher_addons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();