/*
  # Trova Database Schema

  ## Overview
  Core schema for Trova - a Next.js localization platform that helps developers go global.

  ## New Tables

  ### `profiles`
  - `id` (uuid, pk, references auth.users)
  - `email` (text)
  - `full_name` (text)
  - `company` (text, nullable)
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)
  
  ### `projects`
  - `id` (uuid, pk)
  - `user_id` (uuid, fk to profiles)
  - `name` (text) - Project name
  - `repo_url` (text, nullable) - GitHub repo URL
  - `domain` (text, nullable) - Custom domain
  - `default_locale` (text) - Default language (e.g., 'en')
  - `status` (text) - 'active', 'paused', 'processing'
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)

  ### `locales`
  - `id` (uuid, pk)
  - `project_id` (uuid, fk to projects)
  - `locale_code` (text) - Language code (e.g., 'es', 'fr', 'de')
  - `locale_name` (text) - Language name (e.g., 'Spanish', 'French')
  - `status` (text) - 'pending', 'processing', 'completed', 'failed'
  - `translation_count` (integer) - Number of translated strings
  - `progress_percentage` (integer) - Translation progress (0-100)
  - `deployed_at` (timestamptz, nullable)
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)

  ### `translations`
  - `id` (uuid, pk)
  - `project_id` (uuid, fk to projects)
  - `locale_id` (uuid, fk to locales)
  - `key` (text) - Translation key
  - `original_text` (text) - Original text in default locale
  - `translated_text` (text) - Translated text
  - `context` (text, nullable) - Additional context for translation
  - `status` (text) - 'pending', 'translated', 'reviewed'
  - `created_at` (timestamptz)
  - `updated_at` (timestamptz)

  ## Security
  - Enable RLS on all tables
  - Users can only access their own data
  - Proper policies for authenticated users
*/

-- Create profiles table
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NOT NULL,
  full_name text,
  company text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile"
  ON profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- Create projects table
CREATE TABLE IF NOT EXISTS projects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  name text NOT NULL,
  repo_url text,
  domain text,
  default_locale text NOT NULL DEFAULT 'en',
  status text NOT NULL DEFAULT 'active',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE projects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own projects"
  ON projects FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own projects"
  ON projects FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own projects"
  ON projects FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own projects"
  ON projects FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- Create locales table
CREATE TABLE IF NOT EXISTS locales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id uuid NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  locale_code text NOT NULL,
  locale_name text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  translation_count integer DEFAULT 0,
  progress_percentage integer DEFAULT 0,
  deployed_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(project_id, locale_code)
);

ALTER TABLE locales ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view locales of own projects"
  ON locales FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = locales.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert locales to own projects"
  ON locales FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = locales.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can update locales of own projects"
  ON locales FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = locales.project_id
      AND projects.user_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = locales.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can delete locales of own projects"
  ON locales FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = locales.project_id
      AND projects.user_id = auth.uid()
    )
  );

-- Create translations table
CREATE TABLE IF NOT EXISTS translations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id uuid NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  locale_id uuid NOT NULL REFERENCES locales(id) ON DELETE CASCADE,
  key text NOT NULL,
  original_text text NOT NULL,
  translated_text text,
  context text,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(project_id, locale_id, key)
);

ALTER TABLE translations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view translations of own projects"
  ON translations FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = translations.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert translations to own projects"
  ON translations FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = translations.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can update translations of own projects"
  ON translations FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = translations.project_id
      AND projects.user_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = translations.project_id
      AND projects.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can delete translations of own projects"
  ON translations FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM projects
      WHERE projects.id = translations.project_id
      AND projects.user_id = auth.uid()
    )
  );

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_projects_user_id ON projects(user_id);
CREATE INDEX IF NOT EXISTS idx_locales_project_id ON locales(project_id);
CREATE INDEX IF NOT EXISTS idx_translations_project_id ON translations(project_id);
CREATE INDEX IF NOT EXISTS idx_translations_locale_id ON translations(locale_id);
