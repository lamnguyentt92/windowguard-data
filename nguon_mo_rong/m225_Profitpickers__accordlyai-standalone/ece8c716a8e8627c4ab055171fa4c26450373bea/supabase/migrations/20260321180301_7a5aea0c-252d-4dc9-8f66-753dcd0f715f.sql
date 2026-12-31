CREATE TABLE public.clients_trash (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  company text NOT NULL DEFAULT '',
  email text DEFAULT '',
  phone text DEFAULT '',
  status text NOT NULL DEFAULT 'prospect',
  value numeric NOT NULL DEFAULT 0,
  deleted_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.clients_trash ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own trash" ON public.clients_trash FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own trash" ON public.clients_trash FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own trash" ON public.clients_trash FOR DELETE TO authenticated USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.archive_client_to_trash()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.clients_trash (user_id, name, company, email, phone, status, value)
  VALUES (OLD.user_id, OLD.name, OLD.company, COALESCE(OLD.email,''), COALESCE(OLD.phone,''), OLD.status, OLD.value);
  RETURN OLD;
END;
$$;

CREATE TRIGGER tr_archive_client_before_delete
  BEFORE DELETE ON public.clients
  FOR EACH ROW
  EXECUTE FUNCTION public.archive_client_to_trash();