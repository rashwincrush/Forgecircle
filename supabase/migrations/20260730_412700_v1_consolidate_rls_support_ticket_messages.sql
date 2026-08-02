-- Migration: 20260730_412700_v1_consolidate_rls_support_ticket_messages
-- Purpose: Merge the two INSERT permissive policies on support_ticket_messages.

BEGIN;

DROP POLICY IF EXISTS support_ticket_messages_insert_unified ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_ticket_messages_insert_internal_note ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_ticket_messages_insert_public_reply ON public.support_ticket_messages;

CREATE POLICY support_ticket_messages_insert_unified
  ON public.support_ticket_messages
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (author_id = (SELECT auth.uid() AS uid))
    AND
    (
      (
        (is_internal = false)
        AND (EXISTS (
          SELECT 1 FROM public.support_tickets t
          WHERE t.id = support_ticket_messages.support_ticket_id
            AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text)
            AND (
              (t.requester_id = (SELECT auth.uid() AS uid))
              OR (t.assignee_id = (SELECT auth.uid() AS uid))
              OR ((t.tenant_id = current_tenant_id()) AND has_tenant_permission(t.tenant_id, 'tenant.members.manage'))
              OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text))
            )
        ))
      )
      OR
      (
        (is_internal = true)
        AND (EXISTS (
          SELECT 1 FROM public.support_tickets t
          WHERE t.id = support_ticket_messages.support_ticket_id
            AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text)
            AND (
              (t.assignee_id = (SELECT auth.uid() AS uid))
              OR ((t.tenant_id = current_tenant_id()) AND has_tenant_permission(t.tenant_id, 'tenant.members.manage'))
              OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text))
            )
        ))
      )
    )
  );

COMMIT;
