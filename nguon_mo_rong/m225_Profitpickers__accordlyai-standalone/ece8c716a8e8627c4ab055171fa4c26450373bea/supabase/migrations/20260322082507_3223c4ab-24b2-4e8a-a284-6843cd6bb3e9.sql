-- Suppliers table
CREATE TABLE public.suppliers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  company text NOT NULL DEFAULT '',
  email text DEFAULT '',
  phone text DEFAULT '',
  status text NOT NULL DEFAULT 'attivo',
  value numeric NOT NULL DEFAULT 0,
  address text DEFAULT '',
  vat_number text DEFAULT '',
  category text DEFAULT 'altro',
  payment_terms text DEFAULT '',
  contestation_days integer DEFAULT 14,
  website text DEFAULT '',
  notes jsonb DEFAULT '[]'::jsonb,
  follow_up_notes jsonb DEFAULT '[]'::jsonb,
  appointments jsonb DEFAULT '[]'::jsonb,
  last_contact date DEFAULT CURRENT_DATE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own suppliers" ON public.suppliers FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own suppliers" ON public.suppliers FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own suppliers" ON public.suppliers FOR UPDATE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own suppliers" ON public.suppliers FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Suppliers trash table
CREATE TABLE public.suppliers_trash (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  company text NOT NULL DEFAULT '',
  email text DEFAULT '',
  phone text DEFAULT '',
  status text NOT NULL DEFAULT 'attivo',
  value numeric NOT NULL DEFAULT 0,
  vat_number text DEFAULT '',
  category text DEFAULT '',
  deleted_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.suppliers_trash ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own supplier trash" ON public.suppliers_trash FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own supplier trash" ON public.suppliers_trash FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own supplier trash" ON public.suppliers_trash FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Trigger to archive supplier to trash on delete
CREATE OR REPLACE FUNCTION public.archive_supplier_to_trash()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  INSERT INTO public.suppliers_trash (user_id, name, company, email, phone, status, value, vat_number, category)
  VALUES (OLD.user_id, OLD.name, OLD.company, COALESCE(OLD.email,''), COALESCE(OLD.phone,''), OLD.status, OLD.value, COALESCE(OLD.vat_number,''), COALESCE(OLD.category,''));
  RETURN OLD;
END;
$$;

CREATE TRIGGER archive_supplier_before_delete
  BEFORE DELETE ON public.suppliers
  FOR EACH ROW EXECUTE FUNCTION public.archive_supplier_to_trash();

-- Updated_at trigger
CREATE TRIGGER update_suppliers_updated_at
  BEFORE UPDATE ON public.suppliers
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- Enable realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.suppliers;