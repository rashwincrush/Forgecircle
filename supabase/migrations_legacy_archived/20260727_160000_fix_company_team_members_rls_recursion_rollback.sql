-- Rollback for fix_company_team_members_rls_recursion
-- Restores the original companies_select policy that subqueries company_team_members.
-- Only use if the helper-function approach causes unexpected select visibility.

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
      OR EXISTS (
        SELECT 1
        FROM company_team_members ctm
        WHERE ctm.company_id = companies.id
          AND ctm.user_id = auth.uid()
          AND ctm.is_active = true
      )
    )
  );

-- Optionally drop the helper if no other policies/functions reference it.
-- DROP FUNCTION IF EXISTS public.is_user_company_member(uuid);

NOTIFY pgrst, 'reload schema';
