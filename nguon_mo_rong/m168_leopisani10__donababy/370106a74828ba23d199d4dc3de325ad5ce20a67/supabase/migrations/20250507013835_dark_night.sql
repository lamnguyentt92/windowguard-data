/*
  # Add email column to profiles table safely

  1. Changes
    - Add email column as nullable initially
    - Copy emails from auth.users
    - Make email column NOT NULL
    - Add unique constraint

  2. Security
    - Safe migration that handles existing data
    - Maintains data integrity
    - Prevents duplicate emails
*/

-- Step 1: Add email column as nullable
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 
    FROM information_schema.columns 
    WHERE table_name = 'profiles' 
    AND column_name = 'email'
  ) THEN
    ALTER TABLE profiles ADD COLUMN email TEXT;
  END IF;
END $$;

-- Step 2: Copy emails from auth.users
UPDATE profiles 
SET email = (
  SELECT email 
  FROM auth.users 
  WHERE auth.users.id = profiles.id
)
WHERE email IS NULL;

-- Step 3: Verify all emails are populated
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 
    FROM profiles 
    WHERE email IS NULL
  ) THEN
    RAISE EXCEPTION 'Some profiles still have NULL emails';
  END IF;
END $$;

-- Step 4: Make email NOT NULL
ALTER TABLE profiles 
ALTER COLUMN email SET NOT NULL;

-- Step 5: Add unique constraint
ALTER TABLE profiles 
ADD CONSTRAINT profiles_email_key UNIQUE (email);

-- Add comment
COMMENT ON COLUMN profiles.email IS 'User email address from auth.users';