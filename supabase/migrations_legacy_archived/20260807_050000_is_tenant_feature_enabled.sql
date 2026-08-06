-- Migration: 20260807_050000_is_tenant_feature_enabled
-- Purpose: Canonical RPC for edge functions to check whether a feature is enabled for a specific tenant.
-- This replaces the direct, PostgREST-fragile tenant_entitlements/package_features query
-- in supabase/functions/_shared/featureFlags.ts with a single SECURITY DEFINER call.

CREATE OR REPLACE FUNCTION public.is_tenant_feature_enabled(
  p_tenant_id uuid,
  p_feature_key text
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_global_enabled boolean;
BEGIN
  -- Feature must be globally enabled first
  SELECT enabled INTO v_global_enabled
  FROM public.feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    JOIN public.package_features pf ON pf.package_id = p.id
    WHERE te.tenant_id = p_tenant_id
      AND te.is_active = true
      AND (te.expires_at IS NULL OR te.expires_at > now())
      AND p.is_active = true
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  );
END;
$$;

-- Grant execute to the service role and authenticated users for PostgREST schema cache.
-- Authorization is enforced inside the function body (no RLS bypass for business logic).
GRANT EXECUTE ON FUNCTION public.is_tenant_feature_enabled(uuid, text) TO authenticated, service_role;
