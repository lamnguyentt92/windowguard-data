/*
  # Initial Schema Setup

  1. New Tables
    - profiles (extends auth.users)
    - babysitters
    - specialties
    - babysitter_specialties
    - certifications
    - availability
    - appointments
    - reviews
    - favorites
    - messages

  2. Security
    - Enable RLS on all tables
    - Add appropriate policies for each table
    - Set up proper permissions for users

  3. Triggers
    - Add updated_at triggers for relevant tables
*/

-- Profiles (extends built-in auth.users)
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  full_name text NOT NULL,
  avatar_url text,
  phone text,
  address text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'Public profiles are viewable by everyone'
  ) THEN
    CREATE POLICY "Public profiles are viewable by everyone"
      ON profiles
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'Users can update own profile'
  ) THEN
    CREATE POLICY "Users can update own profile"
      ON profiles
      FOR UPDATE
      TO public
      USING (auth.uid() = id);
  END IF;
END $$;

-- Babysitters
CREATE TABLE IF NOT EXISTS babysitters (
  id uuid PRIMARY KEY REFERENCES profiles ON DELETE CASCADE,
  bio text,
  hourly_rate numeric(10,2) NOT NULL,
  experience_years integer,
  is_verified boolean DEFAULT false,
  languages text[],
  education text[],
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE babysitters ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitters' AND policyname = 'Babysitter profiles are viewable by everyone'
  ) THEN
    CREATE POLICY "Babysitter profiles are viewable by everyone"
      ON babysitters
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitters' AND policyname = 'Babysitters can update own profile'
  ) THEN
    CREATE POLICY "Babysitters can update own profile"
      ON babysitters
      FOR UPDATE
      TO public
      USING (auth.uid() = id);
  END IF;
END $$;

-- Specialties
CREATE TABLE IF NOT EXISTS specialties (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text UNIQUE NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE specialties ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'specialties' AND policyname = 'Specialties are viewable by everyone'
  ) THEN
    CREATE POLICY "Specialties are viewable by everyone"
      ON specialties
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

-- Babysitter Specialties
CREATE TABLE IF NOT EXISTS babysitter_specialties (
  babysitter_id uuid REFERENCES babysitters ON DELETE CASCADE,
  specialty_id uuid REFERENCES specialties ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  PRIMARY KEY (babysitter_id, specialty_id)
);

ALTER TABLE babysitter_specialties ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitter_specialties' AND policyname = 'Babysitter specialties are viewable by everyone'
  ) THEN
    CREATE POLICY "Babysitter specialties are viewable by everyone"
      ON babysitter_specialties
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'babysitter_specialties' AND policyname = 'Babysitters can manage their specialties'
  ) THEN
    CREATE POLICY "Babysitters can manage their specialties"
      ON babysitter_specialties
      FOR ALL
      TO public
      USING (auth.uid() = babysitter_id);
  END IF;
END $$;

-- Certifications
CREATE TABLE IF NOT EXISTS certifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters ON DELETE CASCADE,
  title text NOT NULL,
  institution text NOT NULL,
  year integer NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE certifications ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'certifications' AND policyname = 'Certifications are viewable by everyone'
  ) THEN
    CREATE POLICY "Certifications are viewable by everyone"
      ON certifications
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'certifications' AND policyname = 'Babysitters can manage their certifications'
  ) THEN
    CREATE POLICY "Babysitters can manage their certifications"
      ON certifications
      FOR ALL
      TO public
      USING (auth.uid() = babysitter_id);
  END IF;
END $$;

-- Availability
CREATE TABLE IF NOT EXISTS availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters ON DELETE CASCADE,
  day_of_week integer NOT NULL,
  start_time time NOT NULL,
  end_time time NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL,
  UNIQUE (babysitter_id, day_of_week, start_time, end_time)
);

ALTER TABLE availability ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'availability' AND policyname = 'Availability is viewable by everyone'
  ) THEN
    CREATE POLICY "Availability is viewable by everyone"
      ON availability
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'availability' AND policyname = 'Babysitters can manage their availability'
  ) THEN
    CREATE POLICY "Babysitters can manage their availability"
      ON availability
      FOR ALL
      TO public
      USING (auth.uid() = babysitter_id);
  END IF;
END $$;

-- Appointments
CREATE TABLE IF NOT EXISTS appointments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id uuid REFERENCES profiles ON DELETE CASCADE,
  babysitter_id uuid REFERENCES babysitters ON DELETE CASCADE,
  start_time timestamptz NOT NULL,
  end_time timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  total_price numeric(10,2) NOT NULL,
  notes text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_status CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled'))
);

ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Users can view their own appointments'
  ) THEN
    CREATE POLICY "Users can view their own appointments"
      ON appointments
      FOR SELECT
      TO public
      USING (auth.uid() = parent_id OR auth.uid() = babysitter_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Parents can create appointments'
  ) THEN
    CREATE POLICY "Parents can create appointments"
      ON appointments
      FOR INSERT
      TO public
      WITH CHECK (auth.uid() = parent_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'appointments' AND policyname = 'Users can update their own appointments'
  ) THEN
    CREATE POLICY "Users can update their own appointments"
      ON appointments
      FOR UPDATE
      TO public
      USING (auth.uid() = parent_id OR auth.uid() = babysitter_id);
  END IF;
END $$;

-- Reviews
CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  appointment_id uuid REFERENCES appointments ON DELETE CASCADE,
  from_id uuid REFERENCES profiles ON DELETE CASCADE,
  to_id uuid REFERENCES profiles ON DELETE CASCADE,
  rating integer NOT NULL,
  comment text,
  helpful_count integer DEFAULT 0,
  created_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_rating CHECK (rating >= 1 AND rating <= 5)
);

ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'reviews' AND policyname = 'Reviews are viewable by everyone'
  ) THEN
    CREATE POLICY "Reviews are viewable by everyone"
      ON reviews
      FOR SELECT
      TO public
      USING (true);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'reviews' AND policyname = 'Users can create reviews for completed appointments'
  ) THEN
    CREATE POLICY "Users can create reviews for completed appointments"
      ON reviews
      FOR INSERT
      TO public
      WITH CHECK (
        EXISTS (
          SELECT 1 FROM appointments
          WHERE appointments.id = reviews.appointment_id
          AND appointments.status = 'completed'
          AND (auth.uid() = appointments.parent_id OR auth.uid() = appointments.babysitter_id)
        )
      );
  END IF;
END $$;

-- Favorites
CREATE TABLE IF NOT EXISTS favorites (
  parent_id uuid REFERENCES profiles ON DELETE CASCADE,
  babysitter_id uuid REFERENCES babysitters ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  PRIMARY KEY (parent_id, babysitter_id)
);

ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'favorites' AND policyname = 'Users can view their own favorites'
  ) THEN
    CREATE POLICY "Users can view their own favorites"
      ON favorites
      FOR SELECT
      TO public
      USING (auth.uid() = parent_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'favorites' AND policyname = 'Users can manage their own favorites'
  ) THEN
    CREATE POLICY "Users can manage their own favorites"
      ON favorites
      FOR ALL
      TO public
      USING (auth.uid() = parent_id);
  END IF;
END $$;

-- Messages
CREATE TABLE IF NOT EXISTS messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_id uuid REFERENCES profiles ON DELETE CASCADE,
  to_id uuid REFERENCES profiles ON DELETE CASCADE,
  content text NOT NULL,
  read boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'messages' AND policyname = 'Users can view their own messages'
  ) THEN
    CREATE POLICY "Users can view their own messages"
      ON messages
      FOR SELECT
      TO public
      USING (auth.uid() = from_id OR auth.uid() = to_id);
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'messages' AND policyname = 'Users can send messages'
  ) THEN
    CREATE POLICY "Users can send messages"
      ON messages
      FOR INSERT
      TO public
      WITH CHECK (auth.uid() = from_id);
  END IF;
END $$;

-- Triggers for updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS update_babysitters_updated_at ON babysitters;
CREATE TRIGGER update_babysitters_updated_at
  BEFORE UPDATE ON babysitters
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS update_appointments_updated_at ON appointments;
CREATE TRIGGER update_appointments_updated_at
  BEFORE UPDATE ON appointments
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();