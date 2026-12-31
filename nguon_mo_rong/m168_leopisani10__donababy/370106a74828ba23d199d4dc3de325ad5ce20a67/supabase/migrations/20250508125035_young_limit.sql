-- Enable RLS on core tables
ALTER TABLE public.babysitters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;

-- Profiles policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'Everyone can view profiles'
  ) THEN
    CREATE POLICY "Everyone can view profiles"
      ON profiles FOR SELECT
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'Users can update own profile'
  ) THEN
    CREATE POLICY "Users can update own profile"
      ON profiles FOR UPDATE
      USING (auth.uid() = id);
  END IF;
END $$;

-- Babysitters policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitters' AND policyname = 'Everyone can view babysitters'
  ) THEN
    CREATE POLICY "Everyone can view babysitters"
      ON babysitters FOR SELECT
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitters' AND policyname = 'Babysitters can update own profile'
  ) THEN
    CREATE POLICY "Babysitters can update own profile"
      ON babysitters FOR UPDATE
      USING (auth.uid() = id);
  END IF;
END $$;

-- Appointments policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Users can view their appointments'
  ) THEN
    CREATE POLICY "Users can view their appointments"
      ON appointments FOR SELECT
      USING (auth.uid() IN (parent_id, babysitter_id));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Parents can create appointments'
  ) THEN
    CREATE POLICY "Parents can create appointments"
      ON appointments FOR INSERT
      WITH CHECK (auth.uid() = parent_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Users can update their appointments'
  ) THEN
    CREATE POLICY "Users can update their appointments"
      ON appointments FOR UPDATE
      USING (auth.uid() IN (parent_id, babysitter_id));
  END IF;
END $$;

-- Favorites policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'favorites' AND policyname = 'Users can view their favorites'
  ) THEN
    CREATE POLICY "Users can view their favorites"
      ON favorites FOR SELECT
      USING (auth.uid() = parent_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'favorites' AND policyname = 'Users can manage their favorites'
  ) THEN
    CREATE POLICY "Users can manage their favorites"
      ON favorites FOR ALL
      USING (auth.uid() = parent_id);
  END IF;
END $$;

-- Messages policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'messages' AND policyname = 'Users can view their messages'
  ) THEN
    CREATE POLICY "Users can view their messages"
      ON messages FOR SELECT
      USING (auth.uid() IN (from_id, to_id));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'messages' AND policyname = 'Users can send messages'
  ) THEN
    CREATE POLICY "Users can send messages"
      ON messages FOR INSERT
      WITH CHECK (auth.uid() = from_id);
  END IF;
END $$;

-- Reviews policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'reviews' AND policyname = 'Everyone can view reviews'
  ) THEN
    CREATE POLICY "Everyone can view reviews"
      ON reviews FOR SELECT
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'reviews' AND policyname = 'Users can create reviews for completed appointments'
  ) THEN
    CREATE POLICY "Users can create reviews for completed appointments"
      ON reviews FOR INSERT
      WITH CHECK (EXISTS (
        SELECT 1 FROM appointments
        WHERE appointments.id = appointment_id
        AND appointments.status = 'completed'
        AND auth.uid() IN (parent_id, babysitter_id)
      ));
  END IF;
END $$;

-- Documents policies
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'documents' AND policyname = 'Users can view their own documents'
  ) THEN
    CREATE POLICY "Users can view their own documents"
      ON documents FOR SELECT
      USING (auth.uid() = profile_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'documents' AND policyname = 'Users can upload their own documents'
  ) THEN
    CREATE POLICY "Users can upload their own documents"
      ON documents FOR INSERT
      WITH CHECK (auth.uid() = profile_id);
  END IF;
END $$;