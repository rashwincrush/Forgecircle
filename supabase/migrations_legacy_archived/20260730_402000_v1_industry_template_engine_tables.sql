-- Migration: 20260730_402000_v1_industry_template_engine_tables
-- Date: 2026-07-30
-- Purpose: Epic 3 Phase 1b — create tenant-scoped tables that the
--          apply_template_pack engine will populate and the app will read.
-- Safety: New tables only, no data migrations.

BEGIN;

-- =============================================================================
-- tenant_template_packs — which pack is currently applied to a tenant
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

-- =============================================================================
-- tenant_profile_fields — tenant-specific copies of profile field templates
-- =============================================================================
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

-- =============================================================================
-- tenant_module_overrides — per-tenant module enablement and config
-- =============================================================================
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
-- Simple RLS policies for tenant-scoped engine tables
-- =============================================================================
ALTER TABLE public.tenant_template_packs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenant_profile_fields ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenant_module_overrides ENABLE ROW LEVEL SECURITY;

-- tenant_template_packs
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

-- tenant_profile_fields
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

-- tenant_module_overrides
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

COMMIT;
