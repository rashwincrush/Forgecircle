-- ============================================================
-- Platform Role Gaps — Batch 4
-- Date: 2026-08-05
-- Eagle findings: G6 (lifecycle state machine), G8 (audit trail),
--                 W8 (IO→CSM handoff), G7 (platform notifications)
-- ============================================================

-- ─── G6: Tenant Lifecycle State Machine ───────────────────
-- Add lifecycle_stage to tenants table linking onboarding/health/renewal statuses
ALTER TYPE tenant_status_enum ADD VALUE IF NOT EXISTS 'onboarding';

ALTER TABLE tenants
  ADD COLUMN IF NOT EXISTS lifecycle_stage text DEFAULT 'pending_onboarding'
  CHECK (lifecycle_stage IN (
    'pending_onboarding',  -- tenant created, IO hasn't started
    'onboarding',          -- IO is running onboarding sessions
    'active',              -- onboarding complete, tenant is live
    'at_risk',             -- health score dropped below threshold
    'renewal_due',         -- renewal cycle is in_review or upcoming
    'churned',             -- tenant terminated or churned
    'suspended'            -- admin suspended
  ));

-- Update existing tenants: set lifecycle_stage based on current status
UPDATE tenants SET lifecycle_stage = CASE
  WHEN status = 'active' THEN 'active'
  WHEN status = 'suspended' THEN 'suspended'
  WHEN status = 'terminated' THEN 'churned'
  WHEN status = 'sandbox' THEN 'active'
  WHEN status = 'pending_onboarding' THEN 'pending_onboarding'
  ELSE 'active'
END WHERE lifecycle_stage IS NULL OR lifecycle_stage = 'pending_onboarding';

-- ─── G8: Platform Role Audit Log ──────────────────────────
-- Track all platform role actions on tenants for accountability
CREATE TABLE IF NOT EXISTS platform_role_audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  actor_platform_role text NOT NULL,
  tenant_id uuid REFERENCES tenants(id) ON DELETE SET NULL,
  action text NOT NULL,           -- e.g. 'tenant.status_changed', 'tenant.created', 'renewal.updated'
  old_value jsonb,
  new_value jsonb,
  metadata jsonb DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE platform_role_audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY platform_role_audit_log_insert
  ON platform_role_audit_log FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = actor_user_id);

CREATE POLICY platform_role_audit_log_read_platform
  ON platform_role_audit_log FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM platform_memberships pm
      WHERE pm.user_id = auth.uid()
        AND pm.is_active = true
        AND pm.platform_role IN ('platform_owner', 'platform_admin')
    )
  );

CREATE INDEX idx_platform_role_audit_log_tenant
  ON platform_role_audit_log(tenant_id, created_at DESC);
CREATE INDEX idx_platform_role_audit_log_actor
  ON platform_role_audit_log(actor_user_id, created_at DESC);

-- ─── W8: IO→CSM Handoff Trigger ───────────────────────────
-- When onboarding_sessions.status changes to 'completed',
-- create an initial tenant_health_scores entry so CSM can see the tenant
CREATE OR REPLACE FUNCTION trigger_onboarding_complete_to_csm()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  -- Only fire when status transitions TO 'completed'
  IF (TG_OP = 'UPDATE' AND OLD.status <> 'completed' AND NEW.status = 'completed')
     OR (TG_OP = 'INSERT' AND NEW.status = 'completed') THEN

    -- Create initial health score entry for CSM
    INSERT INTO tenant_health_scores (tenant_id, score, components, calculated_at)
    VALUES (
      NEW.tenant_id,
      75,  -- initial score after successful onboarding
      jsonb_build_object(
        'source', 'onboarding_handoff',
        'onboarding_session_id', NEW.id,
        'completed_at', NEW.completed_at,
        'initial', true
      ),
      now()
    )
    ON CONFLICT DO NOTHING;  -- don't overwrite if CSM already created one

    -- Update tenant lifecycle_stage
    UPDATE tenants
    SET lifecycle_stage = 'active',
        updated_at = now()
    WHERE id = NEW.tenant_id
      AND lifecycle_stage IN ('pending_onboarding', 'onboarding');

    -- Log the handoff in audit log
    INSERT INTO platform_role_audit_log (actor_user_id, actor_platform_role, tenant_id, action, new_value, metadata)
    VALUES (
      NEW.implementation_officer_id,
      'implementation_officer',
      NEW.tenant_id,
      'onboarding.completed_to_csm_handoff',
      jsonb_build_object('status', 'completed', 'session_id', NEW.id),
      jsonb_build_object('trigger', 'onboarding_complete', 'auto', true)
    );
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_onboarding_complete_to_csm ON onboarding_sessions;
CREATE TRIGGER trg_onboarding_complete_to_csm
  AFTER INSERT OR UPDATE ON onboarding_sessions
  FOR EACH ROW
  EXECUTE FUNCTION trigger_onboarding_complete_to_csm();

-- ─── G7: Platform Role Notification Types ─────────────────
-- Add notification types for platform roles (renewal_due, health_drop, onboarding_complete)
-- First add 'platform' to module enum and 'platform_ops' to category enum
ALTER TYPE notification_module ADD VALUE IF NOT EXISTS 'platform';
ALTER TYPE notification_category ADD VALUE IF NOT EXISTS 'platform_ops';

INSERT INTO notification_type_registry (type, display_name, module, category, audience, severity, is_bell_worthy, is_bell_visible, is_active)
VALUES
  ('platform_renewal_due', 'Renewal Due', 'platform', 'platform_ops', 'admin', 'P1_high', true, true, true),
  ('platform_health_drop', 'Health Score Dropped', 'platform', 'platform_ops', 'admin', 'P1_high', true, true, true),
  ('platform_onboarding_complete', 'Onboarding Completed', 'platform', 'platform_ops', 'admin', 'P2_medium', true, true, true),
  ('platform_tenant_created', 'New Tenant Created', 'platform', 'platform_ops', 'admin', 'P3_low', true, true, true),
  ('platform_tenant_suspended', 'Tenant Suspended', 'platform', 'platform_ops', 'admin', 'P0_critical', true, true, true)
ON CONFLICT (type) DO NOTHING;

-- ─── G6: Lifecycle update trigger ─────────────────────────
-- When tenant_health_scores gets a new entry with score < 50, update lifecycle_stage to at_risk
CREATE OR REPLACE FUNCTION trigger_health_score_lifecycle_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NEW.score < 50 THEN
    UPDATE tenants
    SET lifecycle_stage = 'at_risk', updated_at = now()
    WHERE id = NEW.tenant_id AND lifecycle_stage = 'active';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_health_score_lifecycle ON tenant_health_scores;
CREATE TRIGGER trg_health_score_lifecycle
  AFTER INSERT ON tenant_health_scores
  FOR EACH ROW
  EXECUTE FUNCTION trigger_health_score_lifecycle_update();
