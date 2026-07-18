-- Fix: Add row_security=off to current_role_text to prevent RLS recursion
-- profiles table has FORCE ROW LEVEL SECURITY, which means even SECURITY DEFINER
-- functions running as postgres are subject to RLS. This causes recursion when
-- current_role_text queries profiles inside an RLS policy evaluation.
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
declare
  v_role text;
begin
  -- Direct query from profiles.role - this is the source of truth
  select p.role::text into v_role
  from public.profiles p
  where p.id = p_user_id;
  
  -- Fallback to alumni if no role set
  return coalesce(v_role, 'alumni');
end
$function$;
