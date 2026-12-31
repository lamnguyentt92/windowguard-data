-- Migration B: Create proposals table
CREATE TYPE IF NOT EXISTS public.proposal_status AS ENUM ('bozza', 'inviata', 'firmata', 'rifiutata', 'scaduta');

CREATE TABLE IF NOT EXISTS public.proposals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
  supplier_id UUID REFERENCES public.suppliers(id) ON DELETE SET NULL,
  client_name TEXT NOT NULL DEFAULT '',
  supplier_name TEXT NOT NULL DEFAULT '',
  status public.proposal_status NOT NULL DEFAULT 'bozza',
  delivery_date DATE,
  shipping_method TEXT DEFAULT '',
  payment_terms TEXT DEFAULT '',
  bank_name TEXT DEFAULT '',
  iban TEXT DEFAULT '',
  notes TEXT DEFAULT '',
  total_amount NUMERIC NOT NULL DEFAULT 0,
  total_bottles INTEGER NOT NULL DEFAULT 0,
  signed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.proposals ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own proposals"
  ON public.proposals FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own proposals"
  ON public.proposals FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own proposals"
  ON public.proposals FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own proposals"
  ON public.proposals FOR DELETE
  USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.update_proposals_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER proposals_updated_at
  BEFORE UPDATE ON public.proposals
  FOR EACH ROW EXECUTE FUNCTION public.update_proposals_updated_at();

-- Migration C: Create proposal_products table
CREATE TABLE IF NOT EXISTS public.proposal_products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_id UUID NOT NULL REFERENCES public.proposals(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  product_id UUID REFERENCES public.products(id) ON DELETE SET NULL,
  product_name TEXT NOT NULL DEFAULT '',
  product_code TEXT DEFAULT '',
  description TEXT DEFAULT '',
  quantity INTEGER NOT NULL DEFAULT 1,
  cartons INTEGER DEFAULT 0,
  bottles_per_carton INTEGER DEFAULT 6,
  unit_price NUMERIC NOT NULL DEFAULT 0,
  discount_pct NUMERIC(5,2) DEFAULT 0,
  total_price NUMERIC NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.proposal_products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own proposal_products"
  ON public.proposal_products FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own proposal_products"
  ON public.proposal_products FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own proposal_products"
  ON public.proposal_products FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own proposal_products"
  ON public.proposal_products FOR DELETE
  USING (auth.uid() = user_id);

-- Migration D: Create signatures table
CREATE TABLE IF NOT EXISTS public.signatures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_id UUID NOT NULL REFERENCES public.proposals(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  signature_data TEXT NOT NULL,
  signed_by TEXT DEFAULT '',
  signed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ip_address TEXT DEFAULT ''
);

ALTER TABLE public.signatures ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own signatures"
  ON public.signatures FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own signatures"
  ON public.signatures FOR INSERT
  WITH CHECK (auth.uid() = user_id);
