-- Remove FORCE RLS from lookup tables so SECURITY DEFINER functions can query them
-- These tables don't contain tenant-scoped data - they're global lookup tables.
-- FORCE RLS on these tables prevents SECURITY DEFINER functions from reading them
-- during RLS policy evaluation, which breaks platform admin detection.
ALTER TABLE public.user_roles NO FORCE ROW LEVEL SECURITY;
ALTER TABLE public.roles NO FORCE ROW LEVEL SECURITY;
