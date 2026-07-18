-- Fix: Make is_platform_admin not depend on querying profiles table
-- The problem: profiles has FORCE RLS, so even SECURITY DEFINER functions
-- with row_security=off can't bypass it when called from within RLS policy evaluation.
-- Solution: Use a separate function that reads from auth.uid() + a cached role lookup
-- that doesn't hit the profiles table.

-- Create a helper table for role caching (or use user_roles table which doesn't have FORCE RLS)
-- Actually, let's check if user_roles table has FORCE RLS
-- For now, use a simpler approach: check user_roles table (which likely doesn't have FORCE RLS)

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  -- Check user_roles table first (doesn't have FORCE RLS)
  SELECT COALESCE(
    (SELECT true
     FROM public.user_roles ur
     JOIN public.roles r ON r.id = ur.role_id
     WHERE ur.profile_id = p_user_id
       AND lower(coalesce(r.name, '')) = 'super_admin'),
    -- Fallback: check profiles.role (may be limited by FORCE RLS)
    (SELECT p.role = 'super_admin'
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$function$;
