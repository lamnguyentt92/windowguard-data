
-- ROLES
CREATE TYPE public.app_role AS ENUM ('admin', 'user');

CREATE TABLE public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role app_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, role)
);
GRANT SELECT ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users view own roles" ON public.user_roles FOR SELECT TO authenticated USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role app_role)
RETURNS BOOLEAN LANGUAGE SQL STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role) $$;

-- PROFILES
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  display_name TEXT,
  avatar_url TEXT,
  balance NUMERIC(14,2) NOT NULL DEFAULT 1000.00,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT ON public.profiles TO anon, authenticated;
GRANT UPDATE (username, display_name, avatar_url) ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Profiles are public" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- Auto-create profile + role on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  base_username TEXT;
  final_username TEXT;
  suffix INT := 0;
BEGIN
  base_username := COALESCE(
    NEW.raw_user_meta_data->>'username',
    split_part(NEW.email, '@', 1),
    'user_' || substr(NEW.id::text, 1, 8)
  );
  base_username := lower(regexp_replace(base_username, '[^a-zA-Z0-9_]', '', 'g'));
  IF base_username = '' THEN base_username := 'user_' || substr(NEW.id::text, 1, 8); END IF;
  final_username := base_username;
  WHILE EXISTS (SELECT 1 FROM public.profiles WHERE username = final_username) LOOP
    suffix := suffix + 1;
    final_username := base_username || suffix::text;
  END LOOP;
  INSERT INTO public.profiles (id, username, display_name, avatar_url)
  VALUES (NEW.id, final_username,
          COALESCE(NEW.raw_user_meta_data->>'display_name', NEW.raw_user_meta_data->>'full_name', final_username),
          NEW.raw_user_meta_data->>'avatar_url');
  INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, 'user');
  RETURN NEW;
END; $$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- MARKETS
CREATE TYPE public.market_status AS ENUM ('open', 'closed', 'resolved');
CREATE TYPE public.market_outcome AS ENUM ('yes', 'no');

CREATE TABLE public.markets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  question TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'General',
  image_url TEXT,
  status market_status NOT NULL DEFAULT 'open',
  outcome market_outcome,
  yes_price NUMERIC(4,3) NOT NULL DEFAULT 0.500 CHECK (yes_price > 0 AND yes_price < 1),
  yes_volume NUMERIC(14,2) NOT NULL DEFAULT 0,
  no_volume NUMERIC(14,2) NOT NULL DEFAULT 0,
  total_volume NUMERIC(14,2) NOT NULL DEFAULT 0,
  closes_at TIMESTAMPTZ NOT NULL,
  resolved_at TIMESTAMPTZ,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT ON public.markets TO anon, authenticated;
GRANT ALL ON public.markets TO service_role;
ALTER TABLE public.markets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Markets are public" ON public.markets FOR SELECT USING (true);
CREATE POLICY "Admins manage markets" ON public.markets FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin')) WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE INDEX markets_status_idx ON public.markets(status);
CREATE INDEX markets_closes_at_idx ON public.markets(closes_at);

-- POSITIONS (aggregated shares per user per market per side)
CREATE TABLE public.positions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  market_id UUID NOT NULL REFERENCES public.markets(id) ON DELETE CASCADE,
  side market_outcome NOT NULL,
  shares NUMERIC(14,4) NOT NULL DEFAULT 0,
  avg_price NUMERIC(4,3) NOT NULL DEFAULT 0,
  cost_basis NUMERIC(14,2) NOT NULL DEFAULT 0,
  realized_pnl NUMERIC(14,2) NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, market_id, side)
);
GRANT SELECT ON public.positions TO authenticated;
GRANT ALL ON public.positions TO service_role;
ALTER TABLE public.positions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users view own positions" ON public.positions FOR SELECT TO authenticated USING (auth.uid() = user_id);

-- TRADES (immutable log)
CREATE TABLE public.trades (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  market_id UUID NOT NULL REFERENCES public.markets(id) ON DELETE CASCADE,
  side market_outcome NOT NULL,
  shares NUMERIC(14,4) NOT NULL,
  price NUMERIC(4,3) NOT NULL,
  cost NUMERIC(14,2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT ON public.trades TO authenticated;
GRANT ALL ON public.trades TO service_role;
ALTER TABLE public.trades ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users view own trades" ON public.trades FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Market trades visible for market page" ON public.trades FOR SELECT USING (true);

CREATE INDEX trades_market_idx ON public.trades(market_id, created_at DESC);
CREATE INDEX trades_user_idx ON public.trades(user_id, created_at DESC);

-- PLACE TRADE FUNCTION (server-side; uses caller's auth.uid())
CREATE OR REPLACE FUNCTION public.place_trade(
  _market_id UUID,
  _side market_outcome,
  _cost NUMERIC
) RETURNS JSONB LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid UUID := auth.uid();
  m RECORD;
  price NUMERIC(4,3);
  shares NUMERIC(14,4);
  cur_balance NUMERIC(14,2);
  new_yes_vol NUMERIC(14,2);
  new_no_vol NUMERIC(14,2);
  new_price NUMERIC(4,3);
  new_total NUMERIC(14,2);
BEGIN
  IF uid IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;
  IF _cost <= 0 THEN RAISE EXCEPTION 'Cost must be positive'; END IF;

  SELECT * INTO m FROM public.markets WHERE id = _market_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Market not found'; END IF;
  IF m.status <> 'open' THEN RAISE EXCEPTION 'Market is not open'; END IF;
  IF m.closes_at <= now() THEN RAISE EXCEPTION 'Market has closed'; END IF;

  price := CASE WHEN _side = 'yes' THEN m.yes_price ELSE (1 - m.yes_price) END;
  shares := ROUND(_cost / price, 4);

  SELECT balance INTO cur_balance FROM public.profiles WHERE id = uid FOR UPDATE;
  IF cur_balance < _cost THEN RAISE EXCEPTION 'Insufficient balance'; END IF;

  UPDATE public.profiles SET balance = balance - _cost, updated_at = now() WHERE id = uid;

  -- Update volumes and recompute price using simple volume-weighted ratio
  new_yes_vol := m.yes_volume + CASE WHEN _side = 'yes' THEN _cost ELSE 0 END;
  new_no_vol := m.no_volume + CASE WHEN _side = 'no' THEN _cost ELSE 0 END;
  new_total := new_yes_vol + new_no_vol;
  -- Anchor with a small liquidity constant so early trades don't slam to 0/1
  new_price := ROUND(((new_yes_vol + 50) / (new_total + 100))::numeric, 3);
  IF new_price <= 0.010 THEN new_price := 0.010; END IF;
  IF new_price >= 0.990 THEN new_price := 0.990; END IF;

  UPDATE public.markets
     SET yes_volume = new_yes_vol,
         no_volume = new_no_vol,
         total_volume = new_total,
         yes_price = new_price
   WHERE id = _market_id;

  INSERT INTO public.trades (user_id, market_id, side, shares, price, cost)
  VALUES (uid, _market_id, _side, shares, price, _cost);

  INSERT INTO public.positions (user_id, market_id, side, shares, avg_price, cost_basis)
  VALUES (uid, _market_id, _side, shares, price, _cost)
  ON CONFLICT (user_id, market_id, side) DO UPDATE
    SET shares = positions.shares + EXCLUDED.shares,
        cost_basis = positions.cost_basis + EXCLUDED.cost_basis,
        avg_price = ROUND(((positions.cost_basis + EXCLUDED.cost_basis) / NULLIF(positions.shares + EXCLUDED.shares, 0))::numeric, 3),
        updated_at = now();

  RETURN jsonb_build_object('shares', shares, 'price', price, 'new_yes_price', new_price);
END; $$;

GRANT EXECUTE ON FUNCTION public.place_trade(UUID, market_outcome, NUMERIC) TO authenticated;

-- RESOLVE MARKET FUNCTION (admin)
CREATE OR REPLACE FUNCTION public.resolve_market(_market_id UUID, _outcome market_outcome)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid UUID := auth.uid();
  p RECORD;
  payout NUMERIC(14,2);
  pnl NUMERIC(14,2);
BEGIN
  IF NOT public.has_role(uid, 'admin') THEN RAISE EXCEPTION 'Admin only'; END IF;

  UPDATE public.markets
     SET status = 'resolved', outcome = _outcome, resolved_at = now(),
         yes_price = CASE WHEN _outcome = 'yes' THEN 0.990 ELSE 0.010 END
   WHERE id = _market_id AND status <> 'resolved';

  -- Pay out winning positions: 1 unit per share
  FOR p IN SELECT * FROM public.positions WHERE market_id = _market_id LOOP
    IF p.side = _outcome THEN
      payout := ROUND(p.shares, 2);
      pnl := payout - p.cost_basis;
      UPDATE public.profiles SET balance = balance + payout, updated_at = now() WHERE id = p.user_id;
      UPDATE public.positions SET realized_pnl = realized_pnl + pnl, shares = 0, cost_basis = 0, updated_at = now() WHERE id = p.id;
    ELSE
      UPDATE public.positions SET realized_pnl = realized_pnl - p.cost_basis, shares = 0, cost_basis = 0, updated_at = now() WHERE id = p.id;
    END IF;
  END LOOP;
END; $$;

GRANT EXECUTE ON FUNCTION public.resolve_market(UUID, market_outcome) TO authenticated;

-- SEED MARKETS
INSERT INTO public.markets (slug, question, description, category, closes_at, yes_price, yes_volume, no_volume, total_volume) VALUES
('btc-200k-2026', 'Will Bitcoin reach $200,000 by end of 2026?', 'Resolves YES if BTC/USD trades at or above $200,000 on any major exchange before Jan 1 2027 UTC.', 'Crypto', '2026-12-31 23:59:59+00', 0.320, 1600, 3400, 5000),
('ai-agi-2027', 'Will a major lab declare AGI achieved by end of 2027?', 'Resolves YES if OpenAI, Anthropic, Google DeepMind, or xAI officially declares AGI.', 'Tech', '2027-12-31 23:59:59+00', 0.180, 900, 4100, 5000),
('us-recession-2026', 'Will the US enter a recession in 2026?', 'Resolves YES if NBER declares a recession with any month in 2026 as a peak.', 'Economics', '2026-12-31 23:59:59+00', 0.410, 2050, 2950, 5000),
('spacex-mars-2028', 'Will SpaceX land humans on Mars before 2029?', 'Resolves YES upon confirmed crewed Mars landing before Jan 1 2029.', 'Space', '2028-12-31 23:59:59+00', 0.080, 400, 4600, 5000),
('super-bowl-chiefs-2026', 'Will the Chiefs win Super Bowl LX?', 'Resolves based on official NFL result for the 2025 season championship game.', 'Sports', '2026-02-15 23:59:59+00', 0.220, 1100, 3900, 5000),
('taylor-swift-engaged-2026', 'Will Taylor Swift announce engagement in 2026?', 'Resolves YES on public announcement from Taylor Swift or verified representatives.', 'Culture', '2026-12-31 23:59:59+00', 0.640, 3200, 1800, 5000);
