
CREATE TABLE public.training_datasets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  file_name text NOT NULL,
  file_type text NOT NULL,
  file_size bigint NOT NULL DEFAULT 0,
  file_url text,
  status text NOT NULL DEFAULT 'uploaded',
  processed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.training_datasets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own datasets" ON public.training_datasets FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own datasets" ON public.training_datasets FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own datasets" ON public.training_datasets FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can update own datasets" ON public.training_datasets FOR UPDATE TO authenticated USING (auth.uid() = user_id);

CREATE TABLE public.learning_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  event_type text NOT NULL DEFAULT 'interaction',
  score numeric NOT NULL DEFAULT 0,
  metadata jsonb DEFAULT '{}',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.learning_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own events" ON public.learning_events FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own events" ON public.learning_events FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);

INSERT INTO storage.buckets (id, name, public) VALUES ('training-datasets', 'training-datasets', false);

CREATE POLICY "Users can upload training files" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'training-datasets' AND (storage.foldername(name))[1] = auth.uid()::text);
CREATE POLICY "Users can view own training files" ON storage.objects FOR SELECT TO authenticated USING (bucket_id = 'training-datasets' AND (storage.foldername(name))[1] = auth.uid()::text);
CREATE POLICY "Users can delete own training files" ON storage.objects FOR DELETE TO authenticated USING (bucket_id = 'training-datasets' AND (storage.foldername(name))[1] = auth.uid()::text);
