-- Migration: 20260730_412600_v1_consolidate_rls_support_access_sessions
-- Purpose: Merge the multiple INSERT/SELECT/UPDATE permissive policies on
--          support_access_sessions into one per command.

BEGIN;

-- INSERT
DROP POLICY IF EXISTS support_access_sessions_insert_unified ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_insert_platform ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_insert_requester ON public.support_access_sessions;

CREATE POLICY support_access_sessions_insert_unified
  ON public.support_access_sessions
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (
      (tenant_id IS NOT NULL)
      AND (requested_by = (SELECT auth.uid() AS uid))
      AND has_platform_permission('platform.tenants.manage')
    )
    OR
    (
      (requested_by = (SELECT auth.uid() AS uid))
      AND fc_tenant_visible(tenant_id)
    )
    OR has_platform_permission('platform.support.access')
  );

-- SELECT
DROP POLICY IF EXISTS support_access_sessions_select_unified ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_select_requester_or_admin ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_select_visible ON public.support_access_sessions;

CREATE POLICY support_access_sessions_select_unified
  ON public.support_access_sessions
  FOR SELECT
  TO authenticated
  USING (
    (requested_by = (SELECT auth.uid() AS uid))
    OR (approved_by = (SELECT auth.uid() AS uid))
    OR has_tenant_permission(tenant_id, 'tenant.settings.manage')
    OR has_platform_permission('platform.support.access')
    OR (
      (tenant_id = current_tenant_id())
      AND has_tenant_permission(tenant_id, 'tenant.members.manage')
    )
    OR (
      (tenant_id IS NOT NULL)
      AND has_platform_permission('platform.tenants.manage')
    )
  );

-- UPDATE
DROP POLICY IF EXISTS support_access_sessions_update_unified ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_update_approval ON public.support_access_sessions;
DROP POLICY IF EXISTS support_access_sessions_update_platform ON public.support_access_sessions;

CREATE POLICY support_access_sessions_update_unified
  ON public.support_access_sessions
  FOR UPDATE
  TO authenticated
  USING (
    (
      (requested_by = (SELECT auth.uid() AS uid))
      AND (status = 'requested'::public.support_session_status_enum)
    )
    OR has_platform_permission('platform.support.access')
    OR (
      (sensitivity_level = 'metadata'::text)
      AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'approved'::public.support_session_status_enum]))
      AND has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
    OR (
      (tenant_id IS NOT NULL)
      AND has_platform_permission('platform.tenants.manage')
    )
  )
  WITH CHECK (
    (
      (requested_by = (SELECT auth.uid() AS uid))
      AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'revoked'::public.support_session_status_enum]))
    )
    OR has_platform_permission('platform.support.access')
    OR (
      (sensitivity_level = 'metadata'::text)
      AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'approved'::public.support_session_status_enum, 'denied'::public.support_session_status_enum]))
      AND has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
    OR (
      (tenant_id IS NOT NULL)
      AND has_platform_permission('platform.tenants.manage')
    )
  );

COMMIT;
