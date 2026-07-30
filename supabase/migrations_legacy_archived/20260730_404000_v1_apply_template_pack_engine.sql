-- Migration: 20260730_404000_v1_apply_template_pack_engine
-- Date: 2026-07-30
-- Purpose: Epic 3 Phase 3 — replace the apply_template_pack stub with a real
--          engine that copies the selected discipline pack into the tenant.
-- Safety: Idempotent; deletes existing tenant overrides and re-copies.

BEGIN;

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
  -- Look for a published pack matching the requested discipline, fall back to generic.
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

  -- Record the applied pack against the tenant.
  INSERT INTO public.tenant_template_packs (tenant_id, pack_id, discipline)
  VALUES (p_tenant_id, v_pack.id, v_pack.discipline)
  ON CONFLICT (tenant_id) DO UPDATE SET
    pack_id = EXCLUDED.pack_id,
    discipline = EXCLUDED.discipline,
    applied_at = now(),
    updated_at = now();

  -- Clear previous per-tenant overrides so the pack can be re-applied cleanly.
  DELETE FROM public.tenant_module_overrides WHERE tenant_id = p_tenant_id;
  DELETE FROM public.tenant_profile_fields WHERE tenant_id = p_tenant_id;

  -- Copy module templates from the pack into tenant module overrides.
  INSERT INTO public.tenant_module_overrides (
    tenant_id, module_key, is_enabled, config, source_module_template_id
  )
  SELECT
    p_tenant_id,
    mt.module,
    true,
    COALESCE(mt.default_config, '{}'::jsonb),
    mt.id
  FROM public.template_pack_items tpi
  JOIN public.module_templates mt ON mt.id = tpi.module_template_id
  WHERE tpi.template_pack_id = v_pack.id
    AND tpi.item_type = 'module'
    AND tpi.is_active = true
    AND mt.is_active = true
  ON CONFLICT (tenant_id, module_key) DO UPDATE SET
    is_enabled = EXCLUDED.is_enabled,
    config = EXCLUDED.config,
    source_module_template_id = EXCLUDED.source_module_template_id,
    updated_at = now();

  -- Copy profile field templates from the pack into tenant profile fields.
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
    pft.options,
    COALESCE(pft.default_value, '{}'::jsonb),
    COALESCE(pft.validation_rule, '{}'::jsonb),
    pft.display_order,
    pft.is_active,
    pft.id
  FROM public.template_pack_items tpi
  JOIN public.profile_field_templates pft ON pft.id = tpi.profile_field_template_id
  WHERE tpi.template_pack_id = v_pack.id
    AND tpi.item_type = 'field'
    AND tpi.is_active = true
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

  -- Persist the discipline on the tenant and update the timestamp.
  UPDATE public.tenants
  SET
    settings = COALESCE(settings, '{}'::jsonb) || jsonb_build_object('discipline', p_discipline),
    updated_at = now()
  WHERE id = p_tenant_id
  RETURNING * INTO v_tenant;

  RETURN v_tenant;
END;
$$;

COMMIT;
