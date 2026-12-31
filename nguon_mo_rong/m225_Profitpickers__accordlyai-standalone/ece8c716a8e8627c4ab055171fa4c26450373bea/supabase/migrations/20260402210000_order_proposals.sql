-- Proposals table
CREATE TABLE public.proposals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_number text NOT NULL,
  vendor_id uuid NOT NULL,
  customer_id uuid NOT NULL,
  supplier_id uuid,
  date date NOT NULL DEFAULT current_date,
  status text NOT NULL DEFAULT 'draft',
  customer_type text,
  delivery_date date,
  shipping_method text,
  closing_days text,
  payment_terms text,
  bank text,
  iban text,
  total_amount numeric NOT NULL DEFAULT 0,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.proposals ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own proposals" ON public.proposals FOR SELECT TO authenticated USING (auth.uid() = vendor_id);
CREATE POLICY "Users can insert own proposals" ON public.proposals FOR INSERT TO authenticated WITH CHECK (auth.uid() = vendor_id);
CREATE POLICY "Users can update own proposals" ON public.proposals FOR UPDATE TO authenticated USING (auth.uid() = vendor_id);
CREATE POLICY "Users can delete own proposals" ON public.proposals FOR DELETE TO authenticated USING (auth.uid() = vendor_id);

-- Proposal products table
CREATE TABLE public.proposal_products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_id uuid NOT NULL REFERENCES public.proposals(id) ON DELETE CASCADE,
  product_code text NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  cartons integer NOT NULL DEFAULT 0,
  bottles integer NOT NULL DEFAULT 0,
  price numeric NOT NULL DEFAULT 0,
  discount numeric NOT NULL DEFAULT 0,
  line_total numeric GENERATED ALWAYS AS (bottles * price * (1 - discount / 100)) STORED,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.proposal_products ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage proposal products" ON public.proposal_products FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.proposals p WHERE p.id = proposal_id AND p.vendor_id = auth.uid()))
  WITH CHECK (EXISTS (SELECT 1 FROM public.proposals p WHERE p.id = proposal_id AND p.vendor_id = auth.uid()));

-- Signatures table
CREATE TABLE public.signatures (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_id uuid NOT NULL REFERENCES public.proposals(id) ON DELETE CASCADE,
  signature_base64 text NOT NULL,
  signed_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.signatures ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own signatures" ON public.signatures FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.proposals p WHERE p.id = proposal_id AND p.vendor_id = auth.uid()))
  WITH CHECK (EXISTS (SELECT 1 FROM public.proposals p WHERE p.id = proposal_id AND p.vendor_id = auth.uid()));
