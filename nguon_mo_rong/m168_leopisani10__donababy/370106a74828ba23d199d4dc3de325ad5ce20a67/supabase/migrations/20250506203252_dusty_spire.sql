/*
  # Add RLS policies for messages and favorites

  1. Changes
    - Add SELECT policy for messages table
    - Add SELECT policy for favorites table
    - Ensure authenticated users can view their own data
*/

-- Drop existing policies first to avoid conflicts
DROP POLICY IF EXISTS "Users can view their own messages" ON messages;
DROP POLICY IF EXISTS "Users can view their own favorites" ON favorites;

-- Create messages SELECT policy
CREATE POLICY "Users can view their own messages"
  ON messages FOR SELECT
  TO authenticated
  USING (auth.uid() = from_id OR auth.uid() = to_id);

-- Create favorites SELECT policy
CREATE POLICY "Users can view their own favorites"
  ON favorites FOR SELECT
  TO authenticated
  USING (auth.uid() = parent_id);