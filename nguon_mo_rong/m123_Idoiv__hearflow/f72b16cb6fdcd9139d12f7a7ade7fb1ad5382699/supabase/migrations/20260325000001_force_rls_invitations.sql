-- Force RLS on invitations table for consistency with newer tables.
-- Without FORCE, the table owner (postgres) can bypass RLS policies.
-- While the application never runs as table owner, this is defense-in-depth.
ALTER TABLE invitations FORCE ROW LEVEL SECURITY;
