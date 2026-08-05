-- Migration: Tenant lifecycle state machine + platform role audit trail
-- Eagle findings G6, G8 fix
-- Created: 2026-08-05

-- G6: Add lifecycle_stage to tenants table for unified state tracking across IO/CSM/AM
-- Links onboarding_sessions.status, tenant_health_scores, and renewal_cycles.status
-- into a single lifecycle field that any role can query.
ALTER TABLE public.tenants
  ADD COLUMN IF NOT EXISTS lifecycle_stage text DEFAULT 'provisioning'
  CHECK (lifecycle_stage IN (
    'provisioning',   -- tenant created, onboarding not started
    'onboarding',     -- onboarding in progress
    'active',         -- onboarding complete, tenant operational
    'at_risk',        -- health score < 50
    'renewing',       -- renewal in review
    'churned',        -- tenant left
    'suspended'       -- admin suspended
  ));

-- G8: Platform role audit trail for actions on tenants
-- Logs who changed tenant status/lifecycle, when, and why
CREATE TABLE IF NOT EXISTS public.platform_role_audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES public.tenants(id) ON DELETE CASCADE,
  actor_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  actor_role text NOT NULL,
  action text NOT NULL,           -- 'status_change', 'lifecycle_change', 'package_change', 'feature_flag_change', 'member_change'
  old_value jsonb,
  new_value jsonb,
  reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- RLS for platform_role_audit_log
ALTER TABLE public.platform_role_audit_log ENABLE ROW LEVEL SECURITY;

-- Reverse-audit fix: get_app_context() returns jsonb (not a table), so we use
-- the jsonb ? operator to check permissions, not EXISTS (SELECT ... FROM).
CREATE POLICY platform_role_audit_log_select
  ON public.platform_role_audit_log
  FOR SELECT
  USING (
    (public.get_app_context()->'permissions') ? 'platform.tenants.manage'
    OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.io'
    OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.csm'
    OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.am'
  );

CREATE POLICY platform_role_audit_log_insert
  ON public.platform_role_audit_log
  FOR INSERT
  WITH CHECK (
    auth.uid() IS NOT NULL
    AND (
      (public.get_app_context()->'permissions') ? 'platform.tenants.manage'
      OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.io'
      OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.csm'
      OR (public.get_app_context()->'permissions') ? 'platform.tenants.manage.am'
    )
  );

-- Index for common queries
CREATE INDEX IF NOT EXISTS idx_platform_role_audit_log_tenant
  ON public.platform_role_audit_log(tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_platform_role_audit_log_actor
  ON public.platform_role_audit_log(actor_id, created_at DESC);

-- G7: Add platform role notification types to notifications table
-- Allows platform roles to receive notifications about tenant events
ALTER TABLE public.notifications
  ADD COLUMN IF NOT EXISTS platform_role_context text
  CHECK (platform_role_context IN (
    'implementation',    -- IO: onboarding status changes
    'customer_success',  -- CSM: health score alerts
    'account_management' -- AM: renewal reminders
  ));

-- Note: notification_type_catalog table does not exist in the current schema.
-- Platform role notification types are handled via the platform_role_context column
-- on the notifications table, not via a separate catalog table.
-- If a notification_type_catalog table is created in the future, the following
-- seed data can be inserted then:
--   ('platform_onboarding_completed', 'Onboarding Completed', 'platform', 'normal'),
--   ('platform_onboarding_failed', 'Onboarding Failed', 'platform', 'high'),
--   ('platform_health_at_risk', 'Health Score At Risk', 'platform', 'high'),
--   ('platform_health_recovered', 'Health Score Recovered', 'platform', 'normal'),
--   ('platform_renewal_due', 'Renewal Due Soon', 'platform', 'high'),
--   ('platform_renewal_churned', 'Tenant Churned', 'platform', 'urgent'),
--   ('platform_qbr_scheduled', 'QBR Session Scheduled', 'platform', 'normal')
