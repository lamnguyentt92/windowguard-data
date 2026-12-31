/*
  # Update Schema and RLS Policies

  1. Schema Updates
    - Update profiles table to match users table structure
    - Add sex and photo_url columns
    - Add couple_id column
    - Update couples table structure
    - Add shared_data table for demonstration

  2. RLS Policy Updates
    - Implement policies based on Firestore rules
    - Use JWT app_metadata for couple_id and partner_id claims
    - Proper access control for all tables

  3. Functions
    - Update profile creation function
    - Add function to update JWT claims
*/

-- First, add missing columns to profiles table
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS sex text;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS photo_url text;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id);

-- Update the handle_new_user function to include new fields
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name, role, partner_id, sex, photo_url, couple_id)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'display_name', NEW.email),
    NULL,
    NULL,
    NEW.raw_user_meta_data->>'sex',
    NEW.raw_user_meta_data->>'photo_url',
    NULL
  );
  RETURN NEW;
END;
$$;

-- Create shared_data table for demonstration
CREATE TABLE IF NOT EXISTS shared_data (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  couple_id uuid NOT NULL REFERENCES couples(id) ON DELETE CASCADE,
  created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  data_content text,
  data_type text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Enable RLS on shared_data
ALTER TABLE shared_data ENABLE ROW LEVEL SECURITY;

-- Function to update user JWT claims (app_metadata)
CREATE OR REPLACE FUNCTION public.update_user_claims(
  user_id uuid,
  couple_id_param uuid DEFAULT NULL,
  partner_id_param uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  current_metadata jsonb;
  new_metadata jsonb;
BEGIN
  -- Get current app_metadata
  SELECT COALESCE(raw_app_meta_data, '{}'::jsonb) INTO current_metadata
  FROM auth.users WHERE id = user_id;
  
  -- Update metadata with new values
  new_metadata := current_metadata;
  
  IF couple_id_param IS NOT NULL THEN
    new_metadata := new_metadata || jsonb_build_object('couple_id', couple_id_param::text);
  END IF;
  
  IF partner_id_param IS NOT NULL THEN
    new_metadata := new_metadata || jsonb_build_object('partner_id', partner_id_param::text);
  END IF;
  
  -- Update the user's app_metadata
  UPDATE auth.users 
  SET raw_app_meta_data = new_metadata
  WHERE id = user_id;
END;
$$;

-- Drop existing policies to recreate them properly
DROP POLICY IF EXISTS "Users can read own profile and partner's profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
DROP POLICY IF EXISTS "Users can read own pairing codes" ON pairing_codes;
DROP POLICY IF EXISTS "Users can create pairing codes" ON pairing_codes;
DROP POLICY IF EXISTS "Users can update pairing codes they can use" ON pairing_codes;
DROP POLICY IF EXISTS "Users can read couples they're part of" ON couples;
DROP POLICY IF EXISTS "Users can create couples" ON couples;

-- PROFILES TABLE POLICIES

-- SELECT Policy: Users can read their own profile OR their partner's profile
CREATE POLICY "Users: Select own or partner profile"
ON profiles
FOR SELECT
TO authenticated
USING (
  id = auth.uid() OR
  (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid = id
);

-- INSERT Policy: Users can create their own profile with couple_id and partner_id as null
CREATE POLICY "Users: Create own profile"
ON profiles
FOR INSERT
TO authenticated
WITH CHECK (
  id = auth.uid() AND
  couple_id IS NULL AND
  partner_id IS NULL
);

-- UPDATE Policy: Users can update their own profile but not couple_id or partner_id
CREATE POLICY "Users: Update own display name, sex, photo"
ON profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
  id = auth.uid() AND
  couple_id = COALESCE(OLD.couple_id, couple_id) AND
  partner_id = COALESCE(OLD.partner_id, partner_id)
);

-- DELETE Policy: Deny all deletions
CREATE POLICY "Users: Deny delete"
ON profiles
FOR DELETE
TO authenticated
USING (false);

-- PAIRING_CODES TABLE POLICIES

-- Deny all access to pairing_codes (server-side only)
CREATE POLICY "PairingCodes: Deny all access"
ON pairing_codes
FOR ALL
TO authenticated
USING (false);

-- COUPLES TABLE POLICIES

-- SELECT Policy: Users can read couple if their JWT contains the couple_id
CREATE POLICY "Couples: Read if member"
ON couples
FOR SELECT
TO authenticated
USING (
  id = (auth.jwt() -> 'app_metadata' ->> 'couple_id')::uuid
);

-- Deny all write operations (server-side only)
CREATE POLICY "Couples: Deny write"
ON couples
FOR INSERT, UPDATE, DELETE
TO authenticated
USING (false);

-- SHARED_DATA TABLE POLICIES

-- SELECT Policy: Users can read if they're a member of the couple
CREATE POLICY "SharedData: Read if couple member"
ON shared_data
FOR SELECT
TO authenticated
USING (
  couple_id = (auth.jwt() -> 'app_metadata' ->> 'couple_id')::uuid
);

-- INSERT Policy: Must be couple member and created_by must be their own auth.uid()
CREATE POLICY "SharedData: Create if couple member and created by self"
ON shared_data
FOR INSERT
TO authenticated
WITH CHECK (
  couple_id = (auth.jwt() -> 'app_metadata' ->> 'couple_id')::uuid AND
  created_by = auth.uid()
);

-- UPDATE Policy: Must be couple member
CREATE POLICY "SharedData: Update if couple member"
ON shared_data
FOR UPDATE
TO authenticated
USING (
  couple_id = (auth.jwt() -> 'app_metadata' ->> 'couple_id')::uuid
)
WITH CHECK (
  couple_id = OLD.couple_id AND
  created_by = OLD.created_by
);

-- DELETE Policy: Must be couple member AND original creator
CREATE POLICY "SharedData: Delete if couple member and created by self"
ON shared_data
FOR DELETE
TO authenticated
USING (
  couple_id = (auth.jwt() -> 'app_metadata' ->> 'couple_id')::uuid AND
  created_by = auth.uid()
);

-- TASKS TABLE POLICIES (Updated to use JWT claims)

-- Drop existing task policies
DROP POLICY IF EXISTS "Users can read tasks assigned to them or by them" ON tasks;
DROP POLICY IF EXISTS "Users can create tasks for their partner" ON tasks;
DROP POLICY IF EXISTS "Users can update tasks assigned to them" ON tasks;

-- SELECT Policy: Users can read tasks in their couple
CREATE POLICY "Tasks: Read if couple member"
ON tasks
FOR SELECT
TO authenticated
USING (
  assigned_to = auth.uid() OR 
  assigned_by = auth.uid() OR
  (assigned_to = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid AND assigned_by = auth.uid()) OR
  (assigned_by = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid AND assigned_to = auth.uid())
);

-- INSERT Policy: Users can create tasks for their partner
CREATE POLICY "Tasks: Create for partner"
ON tasks
FOR INSERT
TO authenticated
WITH CHECK (
  assigned_by = auth.uid() AND
  assigned_to = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid
);

-- UPDATE Policy: Users can update tasks assigned to them or created by them
CREATE POLICY "Tasks: Update own tasks"
ON tasks
FOR UPDATE
TO authenticated
USING (assigned_to = auth.uid() OR assigned_by = auth.uid());

-- REWARDS TABLE POLICIES (Updated to use JWT claims)

-- Drop existing reward policies
DROP POLICY IF EXISTS "Users can read rewards in their relationship" ON rewards;
DROP POLICY IF EXISTS "Users can create rewards" ON rewards;
DROP POLICY IF EXISTS "Users can update rewards they created or redeemed" ON rewards;

-- SELECT Policy: Users can read rewards in their relationship
CREATE POLICY "Rewards: Read if couple member"
ON rewards
FOR SELECT
TO authenticated
USING (
  created_by = auth.uid() OR
  created_by = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid OR
  redeemed_by = auth.uid()
);

-- INSERT Policy: Users can create rewards
CREATE POLICY "Rewards: Create own rewards"
ON rewards
FOR INSERT
TO authenticated
WITH CHECK (created_by = auth.uid());

-- UPDATE Policy: Users can update rewards they created or redeemed
CREATE POLICY "Rewards: Update own rewards"
ON rewards
FOR UPDATE
TO authenticated
USING (created_by = auth.uid() OR redeemed_by = auth.uid());

-- PHOTOS TABLE POLICIES (Updated to use JWT claims)

-- Drop existing photo policies
DROP POLICY IF EXISTS "Users can read photos in their relationship" ON photos;
DROP POLICY IF EXISTS "Users can upload photos" ON photos;
DROP POLICY IF EXISTS "Users can update their own photos" ON photos;
DROP POLICY IF EXISTS "Users can delete their own photos" ON photos;

-- SELECT Policy: Users can read photos in their relationship
CREATE POLICY "Photos: Read if couple member"
ON photos
FOR SELECT
TO authenticated
USING (
  uploaded_by = auth.uid() OR
  uploaded_by = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid
);

-- INSERT Policy: Users can upload photos
CREATE POLICY "Photos: Upload own photos"
ON photos
FOR INSERT
TO authenticated
WITH CHECK (uploaded_by = auth.uid());

-- UPDATE Policy: Users can update their own photos
CREATE POLICY "Photos: Update own photos"
ON photos
FOR UPDATE
TO authenticated
USING (uploaded_by = auth.uid());

-- DELETE Policy: Users can delete their own photos
CREATE POLICY "Photos: Delete own photos"
ON photos
FOR DELETE
TO authenticated
USING (uploaded_by = auth.uid());

-- CHAT_MESSAGES TABLE POLICIES (Updated to use JWT claims)

-- Drop existing chat policies
DROP POLICY IF EXISTS "Users can read messages in their conversations" ON chat_messages;
DROP POLICY IF EXISTS "Users can send messages to their partner" ON chat_messages;

-- SELECT Policy: Users can read messages in their conversations
CREATE POLICY "ChatMessages: Read own conversations"
ON chat_messages
FOR SELECT
TO authenticated
USING (
  sender_id = auth.uid() OR 
  receiver_id = auth.uid()
);

-- INSERT Policy: Users can send messages to their partner
CREATE POLICY "ChatMessages: Send to partner"
ON chat_messages
FOR INSERT
TO authenticated
WITH CHECK (
  sender_id = auth.uid() AND
  receiver_id = (auth.jwt() -> 'app_metadata' ->> 'partner_id')::uuid
);

-- Create indexes for better performance on new columns
CREATE INDEX IF NOT EXISTS idx_profiles_couple_id ON profiles(couple_id);
CREATE INDEX IF NOT EXISTS idx_profiles_sex ON profiles(sex);
CREATE INDEX IF NOT EXISTS idx_shared_data_couple_id ON shared_data(couple_id);
CREATE INDEX IF NOT EXISTS idx_shared_data_created_by ON shared_data(created_by);

-- Create trigger for shared_data updated_at
CREATE TRIGGER update_shared_data_updated_at BEFORE UPDATE ON shared_data
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to handle pairing process with JWT claims update
CREATE OR REPLACE FUNCTION public.handle_pairing(
  pairing_code_param text,
  user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  code_record pairing_codes%ROWTYPE;
  couple_uuid uuid;
BEGIN
  -- Find and validate pairing code
  SELECT * INTO code_record
  FROM pairing_codes
  WHERE code = pairing_code_param
    AND used_at IS NULL
    AND expires_at > now();
    
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid or expired pairing code';
  END IF;
  
  IF code_record.created_by = user_id THEN
    RAISE EXCEPTION 'Cannot use your own pairing code';
  END IF;
  
  -- Mark code as used
  UPDATE pairing_codes
  SET used_at = now(), used_by = user_id
  WHERE id = code_record.id;
  
  -- Create couple
  INSERT INTO couples (user1_id, user2_id, status)
  VALUES (code_record.created_by, user_id, 'active')
  RETURNING id INTO couple_uuid;
  
  -- Update both users' profiles
  UPDATE profiles
  SET partner_id = user_id, couple_id = couple_uuid
  WHERE id = code_record.created_by;
  
  UPDATE profiles
  SET partner_id = code_record.created_by, couple_id = couple_uuid
  WHERE id = user_id;
  
  -- Update JWT claims for both users
  PERFORM update_user_claims(code_record.created_by, couple_uuid, user_id);
  PERFORM update_user_claims(user_id, couple_uuid, code_record.created_by);
END;
$$;