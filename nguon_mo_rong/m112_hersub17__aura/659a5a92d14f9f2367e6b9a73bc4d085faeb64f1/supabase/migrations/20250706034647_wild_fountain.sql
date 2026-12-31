/*
  # Initial Schema for Aura App

  1. New Tables
    - `profiles`
      - `id` (uuid, primary key, references auth.users)
      - `display_name` (text)
      - `role` (text, 'dominant' or 'submissive')
      - `partner_id` (uuid, references profiles)
      - `created_at` (timestamp)
      - `updated_at` (timestamp)
    
    - `pairing_codes`
      - `id` (uuid, primary key)
      - `code` (text, unique, 6-digit code)
      - `created_by` (uuid, references profiles)
      - `expires_at` (timestamp)
      - `used_at` (timestamp, nullable)
      - `used_by` (uuid, nullable, references profiles)
      - `created_at` (timestamp)
    
    - `couples`
      - `id` (uuid, primary key)
      - `user1_id` (uuid, references profiles)
      - `user2_id` (uuid, references profiles)
      - `status` (text, 'active' or 'paused')
      - `created_at` (timestamp)
    
    - `tasks`
      - `id` (uuid, primary key)
      - `title` (text)
      - `description` (text)
      - `points` (integer)
      - `status` (text, 'pending', 'in-progress', 'completed', 'overdue')
      - `due_date` (date)
      - `category` (text)
      - `assigned_by` (uuid, references profiles)
      - `assigned_to` (uuid, references profiles)
      - `consequence` (text, nullable)
      - `created_at` (timestamp)
      - `updated_at` (timestamp)
    
    - `rewards`
      - `id` (uuid, primary key)
      - `title` (text)
      - `description` (text)
      - `cost` (integer, points required)
      - `status` (text, 'available', 'redeemed', 'fulfilled')
      - `category` (text)
      - `created_by` (uuid, references profiles)
      - `redeemed_by` (uuid, nullable, references profiles)
      - `redeemed_at` (timestamp, nullable)
      - `fulfilled_at` (timestamp, nullable)
      - `created_at` (timestamp)
      - `updated_at` (timestamp)
    
    - `photos`
      - `id` (uuid, primary key)
      - `title` (text)
      - `url` (text)
      - `category` (text)
      - `is_private` (boolean)
      - `uploaded_by` (uuid, references profiles)
      - `created_at` (timestamp)
    
    - `chat_messages`
      - `id` (uuid, primary key)
      - `content` (text)
      - `sender_id` (uuid, references profiles)
      - `receiver_id` (uuid, references profiles)
      - `message_type` (text, 'text', 'image', 'file')
      - `created_at` (timestamp)

  2. Security
    - Enable RLS on all tables
    - Add policies for users to access only their own data and their partner's data
*/

-- Create profiles table
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL,
  role text CHECK (role IN ('dominant', 'submissive')),
  partner_id uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Create pairing_codes table
CREATE TABLE IF NOT EXISTS pairing_codes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text UNIQUE NOT NULL,
  created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  used_at timestamptz,
  used_by uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now()
);

-- Create couples table
CREATE TABLE IF NOT EXISTS couples (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user1_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  user2_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  status text DEFAULT 'active' CHECK (status IN ('active', 'paused')),
  created_at timestamptz DEFAULT now(),
  UNIQUE(user1_id, user2_id)
);

-- Create tasks table
CREATE TABLE IF NOT EXISTS tasks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  points integer DEFAULT 0,
  status text DEFAULT 'pending' CHECK (status IN ('pending', 'in-progress', 'completed', 'overdue')),
  due_date date,
  category text,
  assigned_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  assigned_to uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  consequence text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Create rewards table
CREATE TABLE IF NOT EXISTS rewards (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  cost integer DEFAULT 0,
  status text DEFAULT 'available' CHECK (status IN ('available', 'redeemed', 'fulfilled')),
  category text,
  created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  redeemed_by uuid REFERENCES profiles(id),
  redeemed_at timestamptz,
  fulfilled_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Create photos table
CREATE TABLE IF NOT EXISTS photos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  url text NOT NULL,
  category text,
  is_private boolean DEFAULT false,
  uploaded_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now()
);

-- Create chat_messages table
CREATE TABLE IF NOT EXISTS chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  sender_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  message_type text DEFAULT 'text' CHECK (message_type IN ('text', 'image', 'file')),
  created_at timestamptz DEFAULT now()
);

-- Enable Row Level Security
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE pairing_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE couples ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can read own profile and partner's profile"
  ON profiles
  FOR SELECT
  TO authenticated
  USING (
    auth.uid() = id OR 
    auth.uid() = partner_id OR
    id IN (SELECT partner_id FROM profiles WHERE id = auth.uid())
  );

CREATE POLICY "Users can update own profile"
  ON profiles
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON profiles
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- Pairing codes policies
CREATE POLICY "Users can read own pairing codes"
  ON pairing_codes
  FOR SELECT
  TO authenticated
  USING (created_by = auth.uid() OR used_by = auth.uid());

CREATE POLICY "Users can create pairing codes"
  ON pairing_codes
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can update pairing codes they can use"
  ON pairing_codes
  FOR UPDATE
  TO authenticated
  USING (created_by != auth.uid() AND used_by IS NULL);

-- Couples policies
CREATE POLICY "Users can read couples they're part of"
  ON couples
  FOR SELECT
  TO authenticated
  USING (user1_id = auth.uid() OR user2_id = auth.uid());

CREATE POLICY "Users can create couples"
  ON couples
  FOR INSERT
  TO authenticated
  WITH CHECK (user1_id = auth.uid() OR user2_id = auth.uid());

-- Tasks policies
CREATE POLICY "Users can read tasks assigned to them or by them"
  ON tasks
  FOR SELECT
  TO authenticated
  USING (assigned_to = auth.uid() OR assigned_by = auth.uid());

CREATE POLICY "Users can create tasks for their partner"
  ON tasks
  FOR INSERT
  TO authenticated
  WITH CHECK (
    assigned_by = auth.uid() AND
    assigned_to IN (SELECT partner_id FROM profiles WHERE id = auth.uid())
  );

CREATE POLICY "Users can update tasks assigned to them"
  ON tasks
  FOR UPDATE
  TO authenticated
  USING (assigned_to = auth.uid() OR assigned_by = auth.uid());

-- Rewards policies
CREATE POLICY "Users can read rewards in their relationship"
  ON rewards
  FOR SELECT
  TO authenticated
  USING (
    created_by = auth.uid() OR
    created_by IN (SELECT partner_id FROM profiles WHERE id = auth.uid()) OR
    redeemed_by = auth.uid()
  );

CREATE POLICY "Users can create rewards"
  ON rewards
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can update rewards they created or redeemed"
  ON rewards
  FOR UPDATE
  TO authenticated
  USING (created_by = auth.uid() OR redeemed_by = auth.uid());

-- Photos policies
CREATE POLICY "Users can read photos in their relationship"
  ON photos
  FOR SELECT
  TO authenticated
  USING (
    uploaded_by = auth.uid() OR
    uploaded_by IN (SELECT partner_id FROM profiles WHERE id = auth.uid())
  );

CREATE POLICY "Users can upload photos"
  ON photos
  FOR INSERT
  TO authenticated
  WITH CHECK (uploaded_by = auth.uid());

CREATE POLICY "Users can update their own photos"
  ON photos
  FOR UPDATE
  TO authenticated
  USING (uploaded_by = auth.uid());

CREATE POLICY "Users can delete their own photos"
  ON photos
  FOR DELETE
  TO authenticated
  USING (uploaded_by = auth.uid());

-- Chat messages policies
CREATE POLICY "Users can read messages in their conversations"
  ON chat_messages
  FOR SELECT
  TO authenticated
  USING (sender_id = auth.uid() OR receiver_id = auth.uid());

CREATE POLICY "Users can send messages to their partner"
  ON chat_messages
  FOR INSERT
  TO authenticated
  WITH CHECK (
    sender_id = auth.uid() AND
    receiver_id IN (SELECT partner_id FROM profiles WHERE id = auth.uid())
  );

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_profiles_partner_id ON profiles(partner_id);
CREATE INDEX IF NOT EXISTS idx_pairing_codes_code ON pairing_codes(code);
CREATE INDEX IF NOT EXISTS idx_pairing_codes_expires_at ON pairing_codes(expires_at);
CREATE INDEX IF NOT EXISTS idx_tasks_assigned_to ON tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_tasks_assigned_by ON tasks(assigned_by);
CREATE INDEX IF NOT EXISTS idx_rewards_created_by ON rewards(created_by);
CREATE INDEX IF NOT EXISTS idx_photos_uploaded_by ON photos(uploaded_by);
CREATE INDEX IF NOT EXISTS idx_chat_messages_sender_receiver ON chat_messages(sender_id, receiver_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_created_at ON chat_messages(created_at);

-- Create function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON tasks
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_rewards_updated_at BEFORE UPDATE ON rewards
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();