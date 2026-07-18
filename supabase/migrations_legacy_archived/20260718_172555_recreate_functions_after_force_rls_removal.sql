CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;

-- Also recreate current_role_text to pick up the FORCE RLS change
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
  select p.role::text into v_role
  from public.profiles p
  where p.id = p_user_id;
  return coalesce(v_role, 'alumni');
end
$function$;
