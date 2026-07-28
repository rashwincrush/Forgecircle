-- ============================================================================
-- Phase 4: Unified Feature Access Function
--
-- Replaces the scattered TIER_GATES / useJobTierAccess / sidebar filtering
-- logic with a single, audited SQL function: can_access_feature(feature_key, action).
--
-- Resolution order:
--   1. User must be authenticated and have a profile role.
--   2. admin / super_admin bypass all checks (always true).
--   3. If feature_key exists in feature_catalog:
--      a. Global feature flag must be enabled.
--      b. Current tenant must have an active entitlement that includes the feature.
--      c. User's role must have the requested permission for that feature.
--   4. If feature_key is NOT in feature_catalog (backward compat):
--      a. Global feature flag must be enabled.
--      b. No role check is performed (legacy behavior preserved).
--
-- This function is SECURITY DEFINER so it can read auth context and cross
-- tenant boundaries without exposing row data.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.can_access_feature(
  p_feature_key text,
  p_action text DEFAULT 'view'
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_user_role text;
  v_tenant_id uuid;
  v_is_catalogued boolean;
  v_global_enabled boolean;
  v_is_entitled boolean;
  v_has_permission boolean;
BEGIN
  -- ── 1. Authenticated user with a profile role ──────────────────────────────
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT role INTO v_user_role
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_user_role IS NULL THEN
    RETURN false;
  END IF;

  -- ── 2. Admin bypass ────────────────────────────────────────────────────────
  IF v_user_role IN ('admin', 'super_admin') THEN
    RETURN true;
  END IF;

  -- ── 3. Global feature flag must be enabled ─────────────────────────────────
  SELECT enabled INTO v_global_enabled
  FROM public.feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    RETURN false;
  END IF;

  -- ── 4. Is this a catalogued feature? ───────────────────────────────────────
  SELECT EXISTS (
    SELECT 1 FROM public.feature_catalog WHERE feature_key = p_feature_key
  ) INTO v_is_catalogued;

  IF NOT v_is_catalogued THEN
    -- Legacy / non-catalogued flag: global flag is the only gate.
    RETURN true;
  END IF;

  -- ── 5. Tenant entitlement check ────────────────────────────────────────────
  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;

  IF NOT v_is_entitled THEN
    RETURN false;
  END IF;

  -- ── 6. Role permission check ───────────────────────────────────────────────
  SELECT EXISTS (
    SELECT 1
    FROM public.feature_role_permissions
    WHERE feature_key = p_feature_key
      AND role = v_user_role
      AND permission_key = p_action
  ) INTO v_has_permission;

  RETURN v_has_permission;
END;
$$;

COMMENT ON FUNCTION public.can_access_feature(text, text) IS
  'Unified feature access check. Admins bypass. For catalogued features, checks global flag + tenant entitlement + role permission. For legacy non-catalogued flags, checks global flag only.';

-- ============================================================================
-- Audit table for feature access denials (telemetry / security review)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.feature_access_audit (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  feature_key text NOT NULL,
  action text NOT NULL DEFAULT 'view',
  granted boolean NOT NULL,
  reason text,
  tenant_id uuid,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_feature_access_audit_user_id ON public.feature_access_audit (user_id);
CREATE INDEX IF NOT EXISTS idx_feature_access_audit_feature_key ON public.feature_access_audit (feature_key);
CREATE INDEX IF NOT EXISTS idx_feature_access_audit_created_at ON public.feature_access_audit (created_at DESC);

ALTER TABLE public.feature_access_audit ENABLE ROW LEVEL SECURITY;

-- Only admins can read audit logs; service role can write
DROP POLICY IF EXISTS "feature_access_audit_select_admin" ON public.feature_access_audit;
CREATE POLICY "feature_access_audit_select_admin"
  ON public.feature_access_audit FOR SELECT
  TO authenticated
  USING (public.is_tenant_admin());

DROP POLICY IF EXISTS "feature_access_audit_write_service" ON public.feature_access_audit;
CREATE POLICY "feature_access_audit_write_service"
  ON public.feature_access_audit FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

COMMENT ON TABLE public.feature_access_audit IS
  'Audit log for can_access_feature() decisions. Read by admins, written by service role / can_access_feature().';
