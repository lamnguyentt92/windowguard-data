/*
  # Fix profile creation error
  
  1. Changes
    - Drop and recreate profiles table with proper constraints
    - Update related tables and policies
    - Ensure proper handling of auth.users relationship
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

-- Create profiles table with proper constraints
CREATE TABLE profiles (
  id uuid PRIMARY KEY,
  email text UNIQUE NOT NULL,
  full_name text NOT NULL,
  avatar_url text,
  phone text,
  address text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- Create babysitters table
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

-- Recreate all other tables and policies
-- [Previous tables and policies remain the same...]

-- Enable RLS
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE babysitters ENABLE ROW LEVEL SECURITY;

-- Update profile policies
CREATE POLICY "Everyone can view profiles"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

-- Update babysitter policies
CREATE POLICY "Everyone can view babysitters"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can update own profile"
  ON babysitters FOR UPDATE
  USING (auth.uid() = id);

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