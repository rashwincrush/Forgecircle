-- Migration: 20260730_412500_v1_consolidate_rls_notifications
-- Purpose: Merge the two UPDATE permissive policies on notifications.

BEGIN;

DROP POLICY IF EXISTS notifications_update_unified ON public.notifications;
DROP POLICY IF EXISTS notifications_update_own_read ON public.notifications;
DROP POLICY IF EXISTS notifications_update_tenant_admin ON public.notifications;

CREATE POLICY notifications_update_unified
  ON public.notifications
  FOR UPDATE
  TO authenticated
  USING (
    fc_tenant_module_enabled(tenant_id, 'notifications')
    AND (
      (user_id = (SELECT auth.uid() AS uid))
      OR
      (
        (tenant_id = current_tenant_id())
        AND has_tenant_permission(tenant_id, 'tenant.content.moderate')
      )
    )
  )
  WITH CHECK (
    fc_tenant_module_enabled(tenant_id, 'notifications')
    AND (
      (
        (user_id = (SELECT auth.uid() AS uid))
        AND (tenant_id = current_tenant_id())
      )
      OR
      (
        (tenant_id = current_tenant_id())
        AND has_tenant_permission(tenant_id, 'tenant.content.moderate')
      )
    )
  );

COMMIT;
