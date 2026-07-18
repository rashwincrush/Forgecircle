-- Fix: Add row_security=off to all SECURITY DEFINER functions that query tenant-scoped tables
-- These functions are used in RLS policies and need to bypass RLS to avoid recursion.

-- app_is_admin_of queries profiles and user_roles (both have RLS)
CREATE OR REPLACE FUNCTION public.app_is_admin_of(p_user uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
declare
  v_prev text;
  result boolean;
  v_profile_role text;
begin
  v_prev := current_setting('row_security', true);

  -- Disable row security inside this function only (must be restored before returning)
  perform set_config('row_security', 'off', true);

  -- First check user_roles table
  select exists (
    select 1
    from public.user_roles ur
    join public.roles r on r.id = ur.role_id
    where ur.profile_id = p_user
      and lower(coalesce(r.name, '')) in ('admin','super_admin','super admin')
  )
  into result;

  -- Fallback: check profiles.role directly if user_roles is empty
  if not result then
    select p.role::text into v_profile_role
    from public.profiles p
    where p.id = p_user;
    
    result := coalesce(v_profile_role, '') IN ('admin', 'super_admin');
  end if;

  -- Restore caller's row_security setting so it doesn't leak to subsequent statements
  perform set_config('row_security', coalesce(v_prev, 'on'), true);

  return coalesce(result, false);
exception when others then
  perform set_config('row_security', coalesce(v_prev, 'on'), true);
  raise;
end
$function$;

-- is_platform_admin (SQL function, add row_security=off)
CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;

-- fc_tenant_visible (SQL function, add row_security=off)
CREATE OR REPLACE FUNCTION public.fc_tenant_visible(p_tenant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT
    COALESCE(p_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid) = public.current_tenant_id()
    OR public.is_platform_admin()
$function$;

-- is_tenant_admin (SQL function, add row_security=off - queries tenant_memberships)
CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
SET row_security TO off
AS $function$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.is_active = true
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$function$;
