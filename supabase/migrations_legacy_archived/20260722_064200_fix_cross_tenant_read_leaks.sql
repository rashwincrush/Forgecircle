-- Fix cross-tenant read leaks in SECURITY DEFINER functions callable by authenticated.

BEGIN;

-- Scope phone uniqueness check to the current tenant.
CREATE OR REPLACE FUNCTION public.check_phone_taken(p_phone text, p_exclude_user_id uuid DEFAULT NULL::uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS(
    SELECT 1 FROM public.profiles p
    WHERE p.phone = p_phone
      AND (p_exclude_user_id IS NULL OR p.id != p_exclude_user_id)
      AND p.is_deleted = false
      AND p.tenant_id = public.current_tenant_id()
  );
$function$;

-- Scope admin pending counts to the current tenant.
CREATE OR REPLACE FUNCTION public.admin_pending_counts()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object(
    'jobs',    (select count(*) from public.jobs   where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'events',  (select count(*) from public.events where approval_status = 'pending' and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'groups',  (select count(*) from public.groups where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'content', (select count(*) from public.content_approvals where status = 'pending' and tenant_id = public.current_tenant_id() and fc_is_admin())
  );
$function$;

COMMIT;
