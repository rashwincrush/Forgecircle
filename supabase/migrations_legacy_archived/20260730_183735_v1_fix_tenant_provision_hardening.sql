-- Migration: 20260730_183735_v1_fix_tenant_provision_hardening
-- Date: 2026-07-30
-- Purpose: Revoke anon/PUBLIC execute on the new provisioning functions and
--          add missing FK indexes on the new template engine tables.
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   - db_health_check.sql anon_executable_sd=0
--   - db_health_check.sql unindexed_fk=0
--   - db_health_check.sql 24/24 PASS

-- =============================================================================
-- 1. Function privileges
-- =============================================================================
REVOKE ALL ON FUNCTION public.apply_template_pack(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.apply_template_pack(uuid, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.assign_tenant_package(uuid, text, text[], text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assign_tenant_package(uuid, text, text[], text, uuid) TO authenticated, service_role;

-- =============================================================================
-- 2. Indexes for foreign keys
-- =============================================================================
CREATE INDEX IF NOT EXISTS tenant_template_packs_pack_id_idx ON public.tenant_template_packs(pack_id);
CREATE INDEX IF NOT EXISTS tenant_profile_fields_tenant_id_idx ON public.tenant_profile_fields(tenant_id);
CREATE INDEX IF NOT EXISTS tenant_profile_fields_source_template_id_idx ON public.tenant_profile_fields(source_template_id);
CREATE INDEX IF NOT EXISTS tenant_module_overrides_tenant_id_idx ON public.tenant_module_overrides(tenant_id);
CREATE INDEX IF NOT EXISTS tenant_module_overrides_source_module_template_id_idx ON public.tenant_module_overrides(source_module_template_id);
