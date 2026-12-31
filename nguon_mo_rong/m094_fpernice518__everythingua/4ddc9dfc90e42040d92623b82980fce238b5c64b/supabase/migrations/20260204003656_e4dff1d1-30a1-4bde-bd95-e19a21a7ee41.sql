-- Fix Meetings Table Security: Restrict public access to sensitive meeting data

-- Drop the existing overly permissive SELECT policy
DROP POLICY IF EXISTS "Anyone can view meetings" ON public.meetings;

-- Create policy: Only authenticated users can view meetings
-- This prevents unauthenticated access to access codes and meeting URLs
CREATE POLICY "Authenticated users can view meetings" 
ON public.meetings 
FOR SELECT 
USING (
  auth.uid() IS NOT NULL
);