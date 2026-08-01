-- Fix: Allow platform roles with platform.tenants.manage to read onboarding_sessions
-- Previously only tenant_memberships were checked, blocking IO/CSM/AM from reading
-- sessions for tenants they manage but don't belong to.
-- FSRD Batch 2 RLS fix (2026-08-01)

DROP POLICY IF EXISTS onboarding_sessions_default_select ON public.onboarding_sessions;

CREATE POLICY onboarding_sessions_default_select ON public.onboarding_sessions
  FOR SELECT TO authenticated
  USING (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM tenant_memberships tm
      WHERE tm.tenant_id = onboarding_sessions.tenant_id
        AND tm.user_id = auth.uid()
        AND tm.is_active = true
    )
    OR has_platform_permission('platform.tenants.manage')
  );
