/*
  # Fix RLS Policy Recursion

  1. Policy Updates
    - Fix infinite recursion in profiles table policies
    - Split SELECT policy into two separate policies to avoid circular dependency
    - First policy: users can read their own profile
    - Second policy: users can read their partner's profile via subquery

  2. Security
    - Maintain proper access control
    - Prevent recursive policy evaluation
*/

-- Drop the problematic policy that causes recursion
DROP POLICY IF EXISTS "Users: Select own or partner profile" ON profiles;

-- Create two separate SELECT policies to avoid recursion

-- Policy 1: Users can always read their own profile
CREATE POLICY "Users: Select own profile"
ON profiles
FOR SELECT
TO authenticated
USING (id = auth.uid());

-- Policy 2: Users can read their partner's profile using a subquery
-- This avoids recursion by explicitly querying the partner_id from their own profile
CREATE POLICY "Users: Select partner profile"
ON profiles
FOR SELECT
TO authenticated
USING (
  id IN (
    SELECT partner_id 
    FROM profiles 
    WHERE id = auth.uid() 
    AND partner_id IS NOT NULL
  )
);