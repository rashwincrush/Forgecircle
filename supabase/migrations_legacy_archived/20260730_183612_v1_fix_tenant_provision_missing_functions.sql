-- Migration: 20260730_183612_v1_fix_tenant_provision_missing_functions
-- Date: 2026-07-30
-- Purpose: Create missing template engine tables and tenant provisioning helpers
--          required by public.provision_tenant_with_package and InstitutionSetupPage.
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   - public.assign_tenant_package(uuid, text, text[], text, uuid) exists and works.
--   - public.apply_template_pack(uuid, text) exists and works.
--   - db_health_check.sql 24/24 PASS.

-- =============================================================================
-- 1. Template engine tables
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.tenant_template_packs (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  pack_id uuid REFERENCES public.template_packs(id) ON DELETE SET NULL,
  discipline text NOT NULL,
  applied_at timestamp with time zone DEFAULT now() NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  UNIQUE (tenant_id)
);

COMMENT ON TABLE public.tenant_template_packs IS 'Tracks the discipline/template pack currently applied to a tenant.';

CREATE TABLE IF NOT EXISTS public.tenant_profile_fields (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  field_key text NOT NULL,
  label text NOT NULL,
  field_type text NOT NULL DEFAULT 'text',
  help_text text,
  placeholder text,
  is_required boolean DEFAULT false NOT NULL,
  options jsonb DEFAULT '[]'::jsonb NOT NULL,
  default_value jsonb DEFAULT '{}'::jsonb,
  validation_rule jsonb DEFAULT '{}'::jsonb,
  display_order integer DEFAULT 0 NOT NULL,
  is_active boolean DEFAULT true NOT NULL,
  source_template_id uuid REFERENCES public.profile_field_templates(id) ON DELETE SET NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  UNIQUE (tenant_id, field_key)
);

COMMENT ON TABLE public.tenant_profile_fields IS 'Tenant-specific profile field definitions copied from a template pack.';

CREATE TABLE IF NOT EXISTS public.tenant_module_overrides (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  module_key text NOT NULL,
  is_enabled boolean DEFAULT true NOT NULL,
  config jsonb DEFAULT '{}'::jsonb NOT NULL,
  source_module_template_id uuid REFERENCES public.module_templates(id) ON DELETE SET NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  UNIQUE (tenant_id, module_key)
);

COMMENT ON TABLE public.tenant_module_overrides IS 'Per-tenant module enable/disable overrides and merged config.';

-- =============================================================================
-- 2. RLS for template engine tables
-- =============================================================================
ALTER TABLE IF EXISTS public.tenant_template_packs ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.tenant_profile_fields ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.tenant_module_overrides ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS tenant_template_packs_select_tenant ON public.tenant_template_packs;
CREATE POLICY tenant_template_packs_select_tenant
  ON public.tenant_template_packs FOR SELECT
  TO authenticated
  USING (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS tenant_template_packs_write_admin ON public.tenant_template_packs;
CREATE POLICY tenant_template_packs_write_admin
  ON public.tenant_template_packs FOR ALL
  TO authenticated
  USING (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))
  WITH CHECK (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text));

DROP POLICY IF EXISTS tenant_profile_fields_select_tenant ON public.tenant_profile_fields;
CREATE POLICY tenant_profile_fields_select_tenant
  ON public.tenant_profile_fields FOR SELECT
  TO authenticated
  USING (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS tenant_profile_fields_write_admin ON public.tenant_profile_fields;
CREATE POLICY tenant_profile_fields_write_admin
  ON public.tenant_profile_fields FOR ALL
  TO authenticated
  USING (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))
  WITH CHECK (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text));

DROP POLICY IF EXISTS tenant_module_overrides_select_tenant ON public.tenant_module_overrides;
CREATE POLICY tenant_module_overrides_select_tenant
  ON public.tenant_module_overrides FOR SELECT
  TO authenticated
  USING (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS tenant_module_overrides_write_admin ON public.tenant_module_overrides;
CREATE POLICY tenant_module_overrides_write_admin
  ON public.tenant_module_overrides FOR ALL
  TO authenticated
  USING (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))
  WITH CHECK (has_tenant_permission(tenant_id, 'tenant.settings.manage'::text));

-- =============================================================================
-- 3. apply_template_pack
-- =============================================================================
CREATE OR REPLACE FUNCTION public.apply_template_pack(
  p_tenant_id uuid,
  p_discipline text DEFAULT 'generic'
) RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_pack public.template_packs%ROWTYPE;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  SELECT * INTO v_pack
  FROM public.template_packs
  WHERE discipline = p_discipline
    AND status = 'published'
    AND is_active = true
  ORDER BY version DESC, created_at DESC
  LIMIT 1;

  IF NOT FOUND THEN
    SELECT * INTO v_pack
    FROM public.template_packs
    WHERE discipline = 'generic'
      AND status = 'published'
      AND is_active = true
    ORDER BY version DESC, created_at DESC
    LIMIT 1;
  END IF;

  IF v_pack.id IS NULL THEN
    RAISE EXCEPTION 'No published template pack found for discipline %', p_discipline USING ERRCODE = '23503';
  END IF;

  INSERT INTO public.tenant_template_packs (tenant_id, pack_id, discipline)
  VALUES (p_tenant_id, v_pack.id, v_pack.discipline)
  ON CONFLICT (tenant_id) DO UPDATE SET
    pack_id = EXCLUDED.pack_id,
    discipline = EXCLUDED.discipline,
    applied_at = now(),
    updated_at = now();

  DELETE FROM public.tenant_module_overrides WHERE tenant_id = p_tenant_id;
  DELETE FROM public.tenant_profile_fields WHERE tenant_id = p_tenant_id;

  INSERT INTO public.tenant_module_overrides (
    tenant_id, module_key, is_enabled, config, source_module_template_id
  )
  SELECT
    p_tenant_id,
    mt.module,
    true,
    mt.config,
    mt.id
  FROM public.template_pack_items tpi
  JOIN public.module_templates mt ON mt.id = tpi.item_id
  WHERE tpi.pack_id = v_pack.id
    AND tpi.item_type = 'module_template'
    AND mt.is_active = true
  ON CONFLICT (tenant_id, module_key) DO UPDATE SET
    is_enabled = EXCLUDED.is_enabled,
    config = EXCLUDED.config,
    source_module_template_id = EXCLUDED.source_module_template_id,
    updated_at = now();

  INSERT INTO public.tenant_profile_fields (
    tenant_id, field_key, label, field_type, help_text, placeholder,
    is_required, options, default_value, validation_rule, display_order,
    is_active, source_template_id
  )
  SELECT
    p_tenant_id,
    pft.field_key,
    pft.label,
    pft.field_type,
    pft.help_text,
    pft.placeholder,
    pft.is_required,
    '[]'::jsonb,
    COALESCE(pft.default_value, '{}'::jsonb),
    COALESCE(pft.validation_rule, '{}'::jsonb),
    pft.display_order,
    pft.is_active,
    pft.id
  FROM public.template_pack_items tpi
  JOIN public.profile_field_templates pft ON pft.id = tpi.item_id
  WHERE tpi.pack_id = v_pack.id
    AND tpi.item_type = 'profile_field_template'
    AND pft.is_active = true
  ON CONFLICT (tenant_id, field_key) DO UPDATE SET
    label = EXCLUDED.label,
    field_type = EXCLUDED.field_type,
    help_text = EXCLUDED.help_text,
    placeholder = EXCLUDED.placeholder,
    is_required = EXCLUDED.is_required,
    options = EXCLUDED.options,
    default_value = EXCLUDED.default_value,
    validation_rule = EXCLUDED.validation_rule,
    display_order = EXCLUDED.display_order,
    is_active = EXCLUDED.is_active,
    source_template_id = EXCLUDED.source_template_id,
    updated_at = now();

  UPDATE public.tenants
  SET
    settings = COALESCE(settings, '{}'::jsonb) || jsonb_build_object('discipline', p_discipline),
    updated_at = now()
  WHERE id = p_tenant_id
  RETURNING * INTO v_tenant;

  RETURN v_tenant;
END;
$$;

-- =============================================================================
-- 4. assign_tenant_package
-- =============================================================================
CREATE OR REPLACE FUNCTION public.assign_tenant_package(
  p_tenant_id uuid,
  p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_configured_by uuid DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package record;
  v_addon_key text;
  v_addon record;
  v_period_end timestamptz;
  v_addon_period_end timestamptz;
  v_addon_keys text[] := p_addon_keys;
  v_forever timestamptz := '9999-12-31 23:59:59+00'::timestamptz;
BEGIN
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;

  SELECT * INTO v_package
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_package IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  IF p_package_key = 'complete_campus' THEN
    SELECT array_agg(package_key ORDER BY tier_order)
    INTO v_addon_keys
    FROM public.packages
    WHERE package_type = 'addon' AND is_active = true;

    IF v_addon_keys IS NULL THEN
      v_addon_keys := '{}'::text[];
    END IF;
  END IF;

  v_period_end := CASE
    WHEN p_billing_cycle = 'monthly' AND COALESCE(v_package.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
    WHEN p_billing_cycle = 'annual' AND COALESCE(v_package.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
    ELSE v_forever
  END;

  UPDATE public.tenant_entitlements
  SET status = 'cancelled',
      current_period_end = now(),
      updated_at = now()
  WHERE tenant_id = p_tenant_id
    AND is_addon = false
    AND status = 'active';

  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  ) VALUES (
    p_tenant_id, v_package.id, 'active', p_billing_cycle, false,
    now(), v_period_end
  );

  IF v_addon_keys IS NOT NULL AND array_length(v_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY v_addon_keys LOOP
      SELECT * INTO v_addon
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;

      IF v_addon IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;

      v_addon_period_end := CASE
        WHEN p_billing_cycle = 'monthly' AND COALESCE(v_addon.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
        WHEN p_billing_cycle = 'annual' AND COALESCE(v_addon.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
        ELSE v_forever
      END;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, status, billing_cycle, is_addon,
        current_period_start, current_period_end
      ) VALUES (
        p_tenant_id, v_addon.id, 'active', p_billing_cycle, true,
        now(), v_addon_period_end
      );
    END LOOP;
  END IF;

  PERFORM public.refresh_tenant_seat_pool(p_tenant_id);
END;
$$;
