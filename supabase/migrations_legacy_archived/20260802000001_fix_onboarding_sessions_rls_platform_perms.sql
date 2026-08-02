-- Fix: onboarding_sessions UPDATE/INSERT/DELETE RLS policies only allowed
-- tenant-level permission (tenant.members.manage), blocking platform-level
-- roles (implementation_officer, platform_admin) who have
-- platform.tenants.manage but no tenant membership.
-- The SELECT policy already allowed platform.tenants.manage — this aligns
-- the other policies to match.
--
-- Applied via Supabase MCP apply_migration on 2026-08-02.
-- Verified via execute_sql: all 4 policies now consistently allow platform.tenants.manage.

-- Drop the existing UPDATE policy
DROP POLICY IF EXISTS onboarding_sessions_default_update ON public.onboarding_sessions;

-- Recreate with platform permission OR tenant permission
CREATE POLICY onboarding_sessions_default_update ON public.onboarding_sessions
  FOR UPDATE TO authenticated
  USING (
    is_service_role()
    OR has_platform_permission('platform.tenants.manage')
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  )
  WITH CHECK (
    is_service_role()
    OR has_platform_permission('platform.tenants.manage')
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

-- Drop and recreate INSERT policy
DROP POLICY IF EXISTS onboarding_sessions_default_insert ON public.onboarding_sessions;

CREATE POLICY onboarding_sessions_default_insert ON public.onboarding_sessions
  FOR INSERT TO authenticated
  WITH CHECK (
    is_service_role()
    OR has_platform_permission('platform.tenants.manage')
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

-- Drop and recreate DELETE policy
DROP POLICY IF EXISTS onboarding_sessions_default_delete ON public.onboarding_sessions;

CREATE POLICY onboarding_sessions_default_delete ON public.onboarding_sessions
  FOR DELETE TO authenticated
  USING (
    is_service_role()
    OR has_platform_permission('platform.tenants.manage')
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  );
