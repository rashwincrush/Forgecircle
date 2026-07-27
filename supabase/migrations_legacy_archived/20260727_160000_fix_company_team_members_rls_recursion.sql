-- Break RLS recursion between public.companies and public.company_team_members
CREATE OR REPLACE FUNCTION public.is_user_company_member(p_company_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.company_team_members
    WHERE company_id = p_company_id
      AND user_id = auth.uid()
      AND is_active = true
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_user_company_member(uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS companies_select ON public.companies;

CREATE POLICY companies_select ON public.companies
  FOR SELECT TO authenticated
  USING (
    fc_tenant_module_enabled(tenant_id, 'jobs')
    AND fc_tenant_visible(tenant_id)
    AND (
      status = 'active'
      OR fc_is_placement_staff(tenant_id)
      OR fc_has_active_support_access(tenant_id, 'metadata')
      OR public.is_user_company_member(id)
    )
  );

NOTIFY pgrst, 'reload schema';
