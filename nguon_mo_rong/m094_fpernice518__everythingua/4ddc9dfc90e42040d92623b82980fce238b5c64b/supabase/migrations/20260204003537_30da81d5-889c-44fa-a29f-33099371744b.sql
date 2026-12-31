-- Fix Security Vulnerabilities: Groups, Profiles, and Sobriety Pauses RLS Policies

-- 1. Create helper function to check if two users share a group
CREATE OR REPLACE FUNCTION public.shares_group_with(target_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.group_members gm1
    JOIN public.group_members gm2 ON gm1.group_id = gm2.group_id
    WHERE gm1.user_id = auth.uid()
    AND gm2.user_id = target_user_id
  );
$$;

-- 2. Fix Groups Table RLS Policy
-- Drop the existing permissive SELECT policy
DROP POLICY IF EXISTS "Authenticated users can view groups" ON public.groups;

-- Create new restrictive policy: users can only see groups they created or are members of
CREATE POLICY "Users can view own groups" 
ON public.groups 
FOR SELECT 
USING (
  created_by = auth.uid() 
  OR is_group_member(auth.uid(), id)
);

-- 3. Fix Profiles Table RLS Policy
-- Drop the existing permissive SELECT policy
DROP POLICY IF EXISTS "Users can view all profiles" ON public.profiles;

-- Create new policy: users can view their own profile OR profiles of group members
CREATE POLICY "Users can view relevant profiles" 
ON public.profiles 
FOR SELECT 
USING (
  id = auth.uid()
  OR shares_group_with(id)
);

-- 4. Fix Sobriety Pauses RLS Policy
-- Drop the existing overly permissive SELECT policy
DROP POLICY IF EXISTS "Users can view own pause requests" ON public.sobriety_pauses;

-- Create new restrictive policy: only the requester and designated approver can see requests
CREATE POLICY "Users can view own pause requests" 
ON public.sobriety_pauses 
FOR SELECT 
USING (
  user_id = auth.uid()
  OR approved_by = auth.uid()
);