/*
  # Update RLS Policies

  1. Changes
    - Drop existing policies to avoid conflicts
    - Add new policies with proper checks
    - Ensure all tables have appropriate security rules
*/

-- Drop existing policies first to avoid conflicts
DO $$ 
BEGIN
  -- Profiles
  DROP POLICY IF EXISTS "Everyone can view profiles" ON profiles;
  DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
  
  -- Babysitters
  DROP POLICY IF EXISTS "Everyone can view babysitters" ON babysitters;
  DROP POLICY IF EXISTS "Babysitters can update own profile" ON babysitters;
  
  -- Appointments
  DROP POLICY IF EXISTS "Users can view their appointments" ON appointments;
  DROP POLICY IF EXISTS "Parents can create appointments" ON appointments;
  DROP POLICY IF EXISTS "Users can update their appointments" ON appointments;
  
  -- Messages
  DROP POLICY IF EXISTS "Users can view their messages" ON messages;
  DROP POLICY IF EXISTS "Users can send messages" ON messages;
  
  -- Reviews
  DROP POLICY IF EXISTS "Everyone can view reviews" ON reviews;
  DROP POLICY IF EXISTS "Users can create reviews for completed appointments" ON reviews;
  
  -- Favorites
  DROP POLICY IF EXISTS "Users can view their favorites" ON favorites;
  DROP POLICY IF EXISTS "Users can manage their favorites" ON favorites;
END $$;

-- Create new policies
-- Profiles
CREATE POLICY "Profiles viewable by everyone"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Profile updates by owner"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

-- Babysitters
CREATE POLICY "Babysitters viewable by everyone"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Babysitter updates by owner"
  ON babysitters FOR UPDATE
  USING (auth.uid() = id);

-- Appointments
CREATE POLICY "Appointment viewing restricted to participants"
  ON appointments FOR SELECT
  USING (auth.uid() IN (parent_id, babysitter_id));

CREATE POLICY "Appointments created by parents"
  ON appointments FOR INSERT
  WITH CHECK (auth.uid() = parent_id);

CREATE POLICY "Appointment updates by participants"
  ON appointments FOR UPDATE
  USING (auth.uid() IN (parent_id, babysitter_id));

-- Messages
CREATE POLICY "Message viewing restricted to participants"
  ON messages FOR SELECT
  USING (auth.uid() IN (from_id, to_id));

CREATE POLICY "Message sending by authenticated users"
  ON messages FOR INSERT
  WITH CHECK (auth.uid() = from_id);

-- Reviews
CREATE POLICY "Reviews viewable by everyone"
  ON reviews FOR SELECT
  USING (true);

CREATE POLICY "Review creation for completed appointments"
  ON reviews FOR INSERT
  WITH CHECK (EXISTS (
    SELECT 1 FROM appointments
    WHERE appointments.id = appointment_id
    AND appointments.status = 'completed'
    AND auth.uid() IN (parent_id, babysitter_id)
  ));

-- Favorites
CREATE POLICY "Favorites viewable by owner"
  ON favorites FOR SELECT
  USING (auth.uid() = parent_id);

CREATE POLICY "Favorites manageable by owner"
  ON favorites FOR ALL
  USING (auth.uid() = parent_id);