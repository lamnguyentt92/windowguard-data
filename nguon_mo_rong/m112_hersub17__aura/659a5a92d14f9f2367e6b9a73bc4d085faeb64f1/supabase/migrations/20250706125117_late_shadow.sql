/*
  # Fix RLS Policy Infinite Recursion

  1. Policy Updates
    - Remove problematic recursive policies
    - Create a single, simple policy that avoids recursion
    - Allow users to read their own profile and their partner's profile
    - Use a direct approach without subqueries to prevent circular dependencies

  2. Security
    - Maintain proper access control
    - Prevent infinite recursion by avoiding self-referential queries
*/

-- Drop all existing SELECT policies on profiles to start fresh
DROP POLICY IF EXISTS "Users: Select own profile" ON profiles;
DROP POLICY IF EXISTS "Users: Select partner profile" ON profiles;
DROP POLICY IF EXISTS "Users: Select own or partner profile" ON profiles;

-- Create a single, simple SELECT policy that allows users to read:
-- 1. Their own profile (id = auth.uid())
-- 2. Any profile where they are listed as the partner_id
-- This avoids recursion by not querying the profiles table within the policy
CREATE POLICY "Users can read own and partner profiles"
ON profiles
FOR SELECT
TO authenticated
USING (
  id = auth.uid() OR 
  partner_id = auth.uid()
);