-- ============================================================================
-- SECURITY FIX: Add auth.uid() check to admin_count_profiles_for_approval
-- Description: Critical security fix - add authentication validation to 
--              admin_count_profiles_for_approval SECURITY DEFINER function
-- Risk: HIGH - Privilege escalation without auth checks
-- Date: 2026-06-03
-- ============================================================================

-- Drop and recreate admin_count_profiles_for_approval with auth check
DROP FUNCTION IF EXISTS public.admin_count_profiles_for_approval(text, text, text);

CREATE OR REPLACE FUNCTION public.admin_count_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text)
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  select count(*)
  from public.profiles p
  where
    -- Do NOT filter out deleted; keep in sync with admin_list_profiles_for_approval
    (
      p_status is null
      or p.approval_status::text = p_status
    )
    and (
      p_role is null
      or (
        p_role = 'admin'
        and p.role in ('admin'::app_role_enum, 'super_admin'::app_role_enum)
      )
      or (
        p_role <> 'admin'
        and p.role::text = p_role
      )
    )
    and (
      p_search is null
      or p.first_name ilike '%' || p_search || '%'
      or p.last_name  ilike '%' || p_search || '%'
      or (p.first_name || ' ' || p.last_name) ilike '%' || p_search || '%'
      or p.email      ilike '%' || p_search || '%'
    )
    -- SECURITY: Only allow admins to see counts
    and exists (
      select 1 from public.profiles 
      where id = auth.uid() 
      and role in ('admin', 'super_admin')
    );
$$;

-- Re-grant execute to authenticated
GRANT ALL ON FUNCTION public.admin_count_profiles_for_approval(text, text, text) TO authenticated;
