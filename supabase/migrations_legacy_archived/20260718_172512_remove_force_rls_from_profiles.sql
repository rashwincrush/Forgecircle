-- Remove FORCE RLS from profiles so SECURITY DEFINER functions can query it
-- RLS is still enabled (relrowsecurity=true), so policies still apply to authenticated users.
-- But SECURITY DEFINER functions (running as postgres) can now bypass RLS to read role info.
ALTER TABLE public.profiles NO FORCE ROW LEVEL SECURITY;
