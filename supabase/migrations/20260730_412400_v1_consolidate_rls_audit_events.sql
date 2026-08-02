-- Migration: 20260730_412400_v1_consolidate_rls_audit_events
-- Purpose: Merge the two SELECT permissive policies on audit_events.

BEGIN;

DROP POLICY IF EXISTS audit_events_select_unified ON public.audit_events;
DROP POLICY IF EXISTS audit_events_select ON public.audit_events;
DROP POLICY IF EXISTS audit_events_select_own_actor ON public.audit_events;

CREATE POLICY audit_events_select_unified
  ON public.audit_events
  FOR SELECT
  TO authenticated
  USING (
    (
      (scope_type = 'tenant'::public.audit_scope_type_enum)
      AND has_tenant_permission(tenant_id, 'tenant.members.manage')
    )
    OR
    (
      (scope_type = 'platform'::public.audit_scope_type_enum)
      AND has_platform_permission('platform.security.alert')
    )
    OR has_platform_permission('platform.tenants.manage')
    OR
    (
      (actor_id = (SELECT auth.uid() AS uid))
      AND ((tenant_id IS NULL) OR fc_tenant_visible(tenant_id))
    )
  );

COMMIT;
