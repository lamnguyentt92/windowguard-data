/*
  # Schema inicial do DonaBaby

  1. New Tables
    - `profiles`
      - Armazena informações adicionais dos usuários
      - Vinculado à tabela auth.users do Supabase
    - `babysitters`
      - Perfis específicos das babás
      - Informações profissionais e verificações
    - `appointments`
      - Agendamentos entre pais e babás
    - `reviews`
      - Avaliações dos serviços
    - `favorites`
      - Babás favoritadas pelos usuários
    - `messages`
      - Sistema de mensagens entre usuários
    - `specialties`
      - Especialidades das babás
    - `babysitter_specialties`
      - Relacionamento entre babás e especialidades
    - `certifications`
      - Certificações das babás
    - `availability`
      - Disponibilidade das babás

  2. Security
    - RLS habilitado em todas as tabelas
    - Políticas específicas para cada tabela
    - Proteção de dados sensíveis
*/

-- Profiles table
CREATE TABLE profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  avatar_url text,
  phone text,
  address text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Babysitters table
CREATE TABLE babysitters (
  id uuid PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
  bio text,
  hourly_rate decimal(10,2) NOT NULL,
  experience_years int,
  is_verified boolean DEFAULT false,
  languages text[],
  education text[],
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Specialties table
CREATE TABLE specialties (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Babysitter Specialties table
CREATE TABLE babysitter_specialties (
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  specialty_id uuid REFERENCES specialties(id) ON DELETE CASCADE,
  PRIMARY KEY (babysitter_id, specialty_id),
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Certifications table
CREATE TABLE certifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  title text NOT NULL,
  institution text NOT NULL,
  year int NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Availability table
CREATE TABLE availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  day_of_week int NOT NULL, -- 0 = Sunday, 6 = Saturday
  start_time time NOT NULL,
  end_time time NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL,
  UNIQUE (babysitter_id, day_of_week, start_time, end_time)
);

-- Appointments table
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
  CONSTRAINT valid_status CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled'))
);

-- Reviews table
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

-- Favorites table
CREATE TABLE favorites (
  parent_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  babysitter_id uuid REFERENCES babysitters(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  PRIMARY KEY (parent_id, babysitter_id)
);

-- Messages table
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

-- Policies
-- Profiles
CREATE POLICY "Public profiles are viewable by everyone"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

-- Babysitters
CREATE POLICY "Babysitter profiles are viewable by everyone"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can update own profile"
  ON babysitters FOR UPDATE
  USING (auth.uid() = id);

-- Specialties
CREATE POLICY "Specialties are viewable by everyone"
  ON specialties FOR SELECT
  USING (true);

-- Babysitter Specialties
CREATE POLICY "Babysitter specialties are viewable by everyone"
  ON babysitter_specialties FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their specialties"
  ON babysitter_specialties FOR ALL
  USING (auth.uid() = babysitter_id);

-- Certifications
CREATE POLICY "Certifications are viewable by everyone"
  ON certifications FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their certifications"
  ON certifications FOR ALL
  USING (auth.uid() = babysitter_id);

-- Availability
CREATE POLICY "Availability is viewable by everyone"
  ON availability FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can manage their availability"
  ON availability FOR ALL
  USING (auth.uid() = babysitter_id);

-- Appointments
CREATE POLICY "Users can view their own appointments"
  ON appointments FOR SELECT
  USING (auth.uid() IN (parent_id, babysitter_id));

CREATE POLICY "Parents can create appointments"
  ON appointments FOR INSERT
  WITH CHECK (auth.uid() = parent_id);

CREATE POLICY "Users can update their own appointments"
  ON appointments FOR UPDATE
  USING (auth.uid() IN (parent_id, babysitter_id));

-- Reviews
CREATE POLICY "Reviews are viewable by everyone"
  ON reviews FOR SELECT
  USING (true);

CREATE POLICY "Users can create reviews for completed appointments"
  ON reviews FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM appointments
      WHERE id = appointment_id
      AND status = 'completed'
      AND auth.uid() IN (parent_id, babysitter_id)
    )
  );

-- Favorites
CREATE POLICY "Users can view their own favorites"
  ON favorites FOR SELECT
  USING (auth.uid() = parent_id);

CREATE POLICY "Users can manage their own favorites"
  ON favorites FOR ALL
  USING (auth.uid() = parent_id);

-- Messages
CREATE POLICY "Users can view their own messages"
  ON messages FOR SELECT
  USING (auth.uid() IN (from_id, to_id));

CREATE POLICY "Users can send messages"
  ON messages FOR INSERT
  WITH CHECK (auth.uid() = from_id);

-- Triggers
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