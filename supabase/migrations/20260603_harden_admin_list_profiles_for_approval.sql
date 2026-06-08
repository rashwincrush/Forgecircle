-- ============================================================================
-- SECURITY FIX: Add auth check to admin_list_profiles_for_approval overload
-- Description: Critical security fix - add authentication validation to 
--              admin_list_profiles_for_approval SECURITY DEFINER function overload
-- Risk: HIGH - Privilege escalation without auth checks
-- Date: 2026-06-03
-- ============================================================================

-- Drop and recreate the vulnerable overload with auth check
DROP FUNCTION IF EXISTS public.admin_list_profiles_for_approval(text, text, text, integer, integer);

CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS SETOF profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  select p.*
  from public.profiles p
  where
    -- SECURITY: Only admins can call this
    exists (
      select 1 from public.profiles 
      where id = auth.uid() 
      and role in ('admin', 'super_admin')
    )
    -- Do NOT filter out deleted here; the admin UI derives account status
    -- (including "deleted") on the client side from flags like is_deleted
    -- and is_active, and needs to see deleted rows when the filter is set.
    and (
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
  order by p.created_at desc
  limit greatest(coalesce(p_limit, 50), 0)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

-- Re-grant execute to authenticated
GRANT ALL ON FUNCTION public.admin_list_profiles_for_approval(text, text, text, integer, integer) TO authenticated;
