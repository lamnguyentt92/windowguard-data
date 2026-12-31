-- Force RLS on tables that were missing it (defense-in-depth)
-- Even service_role / superuser connections are subject to RLS when FORCE is enabled.
-- See: https://www.postgresql.org/docs/current/sql-altertable.html

ALTER TABLE public.dashboard_configurations FORCE ROW LEVEL SECURITY;
ALTER TABLE public.stripe_events FORCE ROW LEVEL SECURITY;