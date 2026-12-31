/*
  # Fix table relationships

  1. Changes
    - Drop existing tables to ensure clean slate
    - Recreate tables with proper relationships
    - Add explicit foreign key names
    - Update RLS policies
*/

-- Drop existing tables in reverse order of dependencies
DROP TABLE IF EXISTS messages CASCADE;
DROP TABLE IF EXISTS favorites CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS appointments CASCADE;
DROP TABLE IF EXISTS availability CASCADE;
DROP TABLE IF EXISTS certifications CASCADE;
DROP TABLE IF EXISTS babysitter_specialties CASCADE;
DROP TABLE IF EXISTS specialties CASCADE;
DROP TABLE IF EXISTS babysitters CASCADE;
DROP TABLE IF EXISTS profiles CASCADE;

-- Create profiles table
CREATE TABLE profiles (
  id uuid PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  email text UNIQUE NOT NULL,
  full_name text NOT NULL,
  avatar_url text,
  phone text,
  address text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Create babysitters table with explicit FK name
CREATE TABLE babysitters (
  id uuid PRIMARY KEY,
  bio text,
  hourly_rate decimal(10,2) NOT NULL,
  experience_years integer,
  is_verified boolean DEFAULT false,
  languages text[],
  education text[],
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT babysitters_profile_fkey FOREIGN KEY (id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- Create specialties table
CREATE TABLE specialties (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Create babysitter_specialties table
CREATE TABLE babysitter_specialties (
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  specialty_id uuid REFERENCES specialties(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  PRIMARY KEY (babysitter_id, specialty_id)
);

-- Create certifications table
CREATE TABLE certifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  title text NOT NULL,
  institution text NOT NULL,
  year int NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Create availability table
CREATE TABLE availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  day_of_week int NOT NULL,
  start_time time NOT NULL,
  end_time time NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_day_of_week CHECK (day_of_week >= 0 AND day_of_week <= 6)
);

-- Create appointments table
CREATE TABLE appointments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  start_time timestamptz NOT NULL,
  end_time timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  total_price decimal(10,2) NOT NULL,
  notes text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_status CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled')),
  CONSTRAINT valid_time_range CHECK (end_time > start_time)
);

-- Create reviews table
CREATE TABLE reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  appointment_id uuid REFERENCES appointments(id) ON DELETE CASCADE,
  from_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  to_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  rating int NOT NULL,
  comment text,
  helpful_count int DEFAULT 0,
  created_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_rating CHECK (rating >= 1 AND rating <= 5)
);

-- Create favorites table
CREATE TABLE favorites (
  parent_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  PRIMARY KEY (parent_id, babysitter_id)
);

-- Create messages table
CREATE TABLE messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  to_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  content text NOT NULL,
  read boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Enable RLS
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE babysitters ENABLE ROW LEVEL SECURITY;
ALTER TABLE specialties ENABLE ROW LEVEL SECURITY;
ALTER TABLE babysitter_specialties ENABLE ROW LEVEL SECURITY;
ALTER TABLE certifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Everyone can view profiles"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Everyone can view babysitters"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can update own profile"
  ON babysitters FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Everyone can view specialties"
  ON specialties FOR SELECT
  USING (true);

CREATE POLICY "Everyone can view babysitter specialties"
  ON babysitter_specialties FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their specialties"
  ON babysitter_specialties FOR ALL
  USING (auth.uid() = babysitter_id);

CREATE POLICY "Everyone can view certifications"
  ON certifications FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their certifications"
  ON certifications FOR ALL
  USING (auth.uid() = babysitter_id);

CREATE POLICY "Everyone can view availability"
  ON availability FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their availability"
  ON availability FOR ALL
  USING (auth.uid() = babysitter_id);

CREATE POLICY "Users can view their appointments"
  ON appointments FOR SELECT
  USING (auth.uid() IN (parent_id, babysitter_id));

CREATE POLICY "Parents can create appointments"
  ON appointments FOR INSERT
  WITH CHECK (auth.uid() = parent_id);

CREATE POLICY "Users can update their appointments"
  ON appointments FOR UPDATE
  USING (auth.uid() IN (parent_id, babysitter_id));

CREATE POLICY "Everyone can view reviews"
  ON reviews FOR SELECT
  USING (true);

CREATE POLICY "Users can create reviews for completed appointments"
  ON reviews FOR INSERT
  WITH CHECK (EXISTS (
    SELECT 1 FROM appointments
    WHERE appointments.id = appointment_id
    AND appointments.status = 'completed'
    AND auth.uid() IN (parent_id, babysitter_id)
  ));

CREATE POLICY "Users can view their favorites"
  ON favorites FOR SELECT
  USING (auth.uid() = parent_id);

CREATE POLICY "Users can manage their favorites"
  ON favorites FOR ALL
  USING (auth.uid() = parent_id);

CREATE POLICY "Users can view their messages"
  ON messages FOR SELECT
  USING (auth.uid() IN (from_id, to_id));

CREATE POLICY "Users can send messages"
  ON messages FOR INSERT
  WITH CHECK (auth.uid() = from_id);

-- Create triggers
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_babysitters_updated_at
  BEFORE UPDATE ON babysitters
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_appointments_updated_at
  BEFORE UPDATE ON appointments
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();