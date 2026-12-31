
-- Market/Sector enum
CREATE TYPE public.product_market AS ENUM ('alimentare', 'beverage', 'tech', 'servizi', 'retail', 'altro');
CREATE TYPE public.product_category AS ENUM ('horeca', 'gdo', 'ecommerce', 'ingrosso', 'altro');

-- Producers table
CREATE TABLE public.producers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  website TEXT,
  logo_url TEXT,
  region TEXT,
  country TEXT DEFAULT 'Italia',
  market product_market DEFAULT 'beverage',
  category product_category DEFAULT 'horeca',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.producers ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own producers" ON public.producers FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own producers" ON public.producers FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own producers" ON public.producers FOR UPDATE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own producers" ON public.producers FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Products table
CREATE TABLE public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  producer_id UUID REFERENCES public.producers(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  varietal TEXT,
  type TEXT DEFAULT 'rosso',
  description TEXT,
  image_url TEXT,
  bottle_type TEXT,
  alcohol_pct NUMERIC(4,1),
  volume_ml INTEGER DEFAULT 750,
  awards TEXT,
  rating_score NUMERIC(3,1),
  rating_source TEXT,
  vintage INTEGER,
  is_bio BOOLEAN DEFAULT false,
  market product_market DEFAULT 'beverage',
  category product_category DEFAULT 'horeca',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own products" ON public.products FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own products" ON public.products FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own products" ON public.products FOR UPDATE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own products" ON public.products FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Price lists table
CREATE TABLE public.price_lists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  product_id UUID REFERENCES public.products(id) ON DELETE CASCADE NOT NULL,
  list_name TEXT NOT NULL DEFAULT 'Export 2026',
  price NUMERIC(10,2) NOT NULL,
  currency TEXT DEFAULT 'EUR',
  btl_per_pallet INTEGER,
  pallet_config TEXT,
  min_order INTEGER DEFAULT 1,
  valid_from DATE DEFAULT CURRENT_DATE,
  valid_to DATE,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.price_lists ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own prices" ON public.price_lists FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own prices" ON public.price_lists FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own prices" ON public.price_lists FOR UPDATE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own prices" ON public.price_lists FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Triggers for updated_at
CREATE TRIGGER update_producers_updated_at BEFORE UPDATE ON public.producers FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
