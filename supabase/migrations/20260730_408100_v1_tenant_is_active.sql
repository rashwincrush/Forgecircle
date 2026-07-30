-- Migration: 20260730_408100_v1_tenant_is_active
-- Purpose: Add is_active to tenants (the app/TenantManagementPanel expects it)
-- and fix update_tenant to map p_is_active to both is_active and status.

BEGIN;

ALTER TABLE public.tenants
  ADD COLUMN IF NOT EXISTS is_active boolean NOT NULL DEFAULT true;

UPDATE public.tenants
SET is_active = (status = 'active');

-- Fix update_tenant to use is_active and keep status in sync.
CREATE OR REPLACE FUNCTION public.update_tenant(
  p_tenant_id uuid,
  p_name text DEFAULT NULL,
  p_plan text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_settings jsonb DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_current_plan text;
BEGIN
  IF NOT public.is_super_admin() THEN
    RAISE EXCEPTION 'Only super_admin can update tenants';
  END IF;

  IF p_plan IS NOT NULL THEN
    SELECT plan INTO v_current_plan FROM public.tenants WHERE id = p_tenant_id;
    IF v_current_plan IS DISTINCT FROM p_plan THEN
      PERFORM public.change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false);
    END IF;
  END IF;

  UPDATE public.tenants
  SET
    name = COALESCE(p_name, name),
    legal_name = COALESCE(p_name, legal_name),
    display_name = COALESCE(p_name, display_name),
    plan = COALESCE(p_plan, plan),
    primary_color = COALESCE(p_primary_color, primary_color),
    logo_url = COALESCE(p_logo_url, logo_url),
    domain = COALESCE(p_domain, domain),
    primary_domain = COALESCE(p_domain, primary_domain),
    is_active = COALESCE(p_is_active, is_active),
    status = CASE
      WHEN p_is_active IS TRUE THEN 'active'::tenant_status_enum
      WHEN p_is_active IS FALSE THEN 'suspended'::tenant_status_enum
      ELSE status
    END,
    settings = COALESCE(p_settings, settings),
    updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;

COMMIT;
