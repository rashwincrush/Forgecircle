-- ============================================================================
-- Phase 7: Auto-provision Starter entitlement for new tenants
-- When a new tenant is created, automatically assign the Starter package
-- so get_entitled_features() returns base features without manual admin action.
-- ============================================================================

-- Function: auto_provision_starter_entitlement()
-- Called by trigger AFTER INSERT on tenants table
CREATE OR REPLACE FUNCTION public.auto_provision_starter_entitlement()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_package_id uuid;
BEGIN
  -- Look up the Starter package
  SELECT id INTO v_package_id FROM public.packages WHERE package_key = 'starter';
  IF v_package_id IS NULL THEN
    -- Starter package not found, skip (don't block tenant creation)
    RETURN NEW;
  END IF;

  -- Insert Starter entitlement for the new tenant (idempotent)
  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start
  )
  VALUES (
    NEW.id, v_package_id, 'active', 'monthly', false, now()
  )
  ON CONFLICT DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.auto_provision_starter_entitlement() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.auto_provision_starter_entitlement() TO authenticated;

-- Trigger: trg_tenant_auto_provision_starter
-- Fires AFTER INSERT on tenants table
CREATE TRIGGER trg_tenant_auto_provision_starter
AFTER INSERT ON public.tenants
FOR EACH ROW
EXECUTE FUNCTION public.auto_provision_starter_entitlement();
