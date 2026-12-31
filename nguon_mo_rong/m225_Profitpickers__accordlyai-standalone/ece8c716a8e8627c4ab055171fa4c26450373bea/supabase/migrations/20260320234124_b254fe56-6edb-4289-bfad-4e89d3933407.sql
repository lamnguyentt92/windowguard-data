
-- Create storage bucket for avatars
INSERT INTO storage.buckets (id, name, public) VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

-- Allow authenticated users to upload their own avatar
CREATE POLICY "Users can upload own avatar" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::text);

-- Allow authenticated users to update their own avatar
CREATE POLICY "Users can update own avatar" ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::text);

-- Allow authenticated users to delete their own avatar
CREATE POLICY "Users can delete own avatar" ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::text);

-- Allow public read access to avatars
CREATE POLICY "Public read access for avatars" ON storage.objects
  FOR SELECT TO public
  USING (bucket_id = 'avatars');

-- Trigger: auto-update client status based on order confirmation
CREATE OR REPLACE FUNCTION public.update_client_status_on_order()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
BEGIN
  -- When order is confirmed, update client status to 'attivo'
  IF NEW.status = 'confermato' AND (OLD.status IS DISTINCT FROM 'confermato') AND NEW.client_id IS NOT NULL THEN
    UPDATE public.clients
    SET status = 'attivo', updated_at = now()
    WHERE id = NEW.client_id::uuid AND status = 'prospect';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER tr_update_client_status
  AFTER UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.update_client_status_on_order();
