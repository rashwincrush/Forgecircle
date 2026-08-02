-- Migration: 20260730_412100_v1_index_unindexed_foreign_keys
-- Purpose: Add covering indexes for the seven unindexed foreign keys flagged by
--          db_health_check.sql. These are from the template pack and tenant
--          customization tables added during the industry-templates / canonical
--          package work. Indexes are partial-free and non-unique; they cover the
--          exact FK column ordering reported by the health check.

BEGIN;

-- template_pack_items.profile_field_template_id
CREATE INDEX IF NOT EXISTS idx_template_pack_items_profile_field_template_id
  ON public.template_pack_items (profile_field_template_id);

-- tenant_template_packs.pack_id
CREATE INDEX IF NOT EXISTS idx_tenant_template_packs_pack_id
  ON public.tenant_template_packs (pack_id);

-- tenant_profile_fields.tenant_id
CREATE INDEX IF NOT EXISTS idx_tenant_profile_fields_tenant_id
  ON public.tenant_profile_fields (tenant_id);

-- tenant_profile_fields.source_template_id
CREATE INDEX IF NOT EXISTS idx_tenant_profile_fields_source_template_id
  ON public.tenant_profile_fields (source_template_id);

-- tenant_module_overrides.tenant_id
CREATE INDEX IF NOT EXISTS idx_tenant_module_overrides_tenant_id
  ON public.tenant_module_overrides (tenant_id);

-- tenant_module_overrides.source_module_template_id
CREATE INDEX IF NOT EXISTS idx_tenant_module_overrides_source_module_template_id
  ON public.tenant_module_overrides (source_module_template_id);

-- profile_capabilities.approved_by
CREATE INDEX IF NOT EXISTS idx_profile_capabilities_approved_by
  ON public.profile_capabilities (approved_by);

COMMIT;
