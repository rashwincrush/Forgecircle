-- identity_core.sql
-- Generated: 2026-07-19T10:36:43.427617+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: tenants
-- Source: tenants (live)  ->  Target: tenants (V2)
--
-- Notes:
--   tenants.onboarding_owner_id omitted; uses target default or NULL
--   tenants.created_by omitted; uses target default or NULL
--   tenants.approved_by omitted; uses target default or NULL
--   tenants.retirement_requested_by omitted; uses target default or NULL
--   tenants.retirement_approved_by omitted; uses target default or NULL
--   tenants.activated_at omitted; uses target default or NULL
--   tenants.retired_at omitted; uses target default or NULL
--   settings JSON dropped; logo_url and primary_color have no V2 tenants columns

INSERT INTO public.tenants (
  id,
  slug,
  legal_name,
  display_name,
  status,
  primary_domain,
  country_code,
  timezone,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.slug,
  s.name::text,
  s.name::text,
  CASE WHEN s.is_active THEN 'active'::tenant_status_enum ELSE 'discovery'::tenant_status_enum END,
  s.domain::text,
  'IN'::text,
  'Asia/Kolkata'::text,
  s.created_at,
  s.updated_at
FROM tenants s
ON CONFLICT (id) DO UPDATE SET legal_name=EXCLUDED.legal_name, display_name=EXCLUDED.display_name, status=EXCLUDED.status, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.tenants' AS source, COUNT(*) AS source_rows FROM public.tenants;
SELECT 'v2.tenants' AS target, COUNT(*) AS target_rows FROM public.tenants;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: profiles
-- Source: profiles (live)  ->  Target: profiles (V2)
--
-- Notes:
--   profiles.tenant_id / default_tenant_id currently mapped from source tenant_id; if all rows share the platform default tenant, multi-tenant assignment must come from tenant_memberships or a manual mapping

INSERT INTO public.profiles (
  id,
  tenant_id,
  email,
  full_name,
  avatar_url,
  lifecycle_status,
  is_deleted,
  default_tenant_id,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  s.email,
  COALESCE(NULLIF(TRIM(s.full_name),''), NULLIF(TRIM(CONCAT(s.first_name,' ',s.last_name)),''))::text,
  s.avatar_url,
  CASE WHEN s.is_deleted THEN 'deleted' WHEN s.is_active THEN 'active' ELSE 'inactive' END::text,
  s.is_deleted,
  s.tenant_id,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, now())
FROM profiles s
ON CONFLICT (id) DO UPDATE SET full_name=EXCLUDED.full_name, lifecycle_status=EXCLUDED.lifecycle_status, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.profiles' AS source, COUNT(*) AS source_rows FROM public.profiles;
SELECT 'v2.profiles' AS target, COUNT(*) AS target_rows FROM public.profiles;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: platform_memberships
-- Source: profiles (live)  ->  Target: platform_memberships (V2)
--
-- Notes:
--   platform_memberships.granted_by omitted; uses target default or NULL
--   platform_memberships.revoked_by omitted; uses target default or NULL
--   platform_memberships.revoked_at omitted; uses target default or NULL
--   platform_memberships.reason omitted; uses target default or NULL
--   platform_memberships has no direct source; deriving platform role from profiles.is_admin/role is a guess. True platform role must come from a platform-role audit.

INSERT INTO public.platform_memberships (
  id,
  user_id,
  role,
  is_active,
  granted_at
)
SELECT
  gen_random_uuid(),
  s.id,
  CASE WHEN s.is_admin THEN 'platform_admin'::platform_role_enum ELSE 'platform_admin'::platform_role_enum END,
  COALESCE(s.is_active, true),
  COALESCE(s.created_at, now())
FROM profiles s WHERE s.is_admin = true OR s.role IN ('super_admin','platform_admin','admin')
ON CONFLICT (user_id, role) DO UPDATE SET is_active=EXCLUDED.is_active, granted_at=EXCLUDED.granted_at, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.profiles' AS source, COUNT(*) AS source_rows FROM public.profiles;
SELECT 'v2.platform_memberships' AS target, COUNT(*) AS target_rows FROM public.platform_memberships;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: tenant_memberships
-- Source: tenant_memberships (live)  ->  Target: tenant_memberships (V2)
--
-- Notes:
--   tenant_memberships.granted_by omitted; uses target default or NULL
--   tenant_memberships.revoked_by omitted; uses target default or NULL
--   tenant_memberships.role text values may not match tenant_role_enum labels exactly; verify before cast.

INSERT INTO public.tenant_memberships (
  id,
  tenant_id,
  user_id,
  role,
  is_active,
  is_default,
  granted_at,
  revoked_at
)
SELECT
  s.id,
  s.tenant_id,
  s.user_id,
  COALESCE(s.role::tenant_role_enum, 'member'::tenant_role_enum),
  s.is_active,
  s.is_default,
  COALESCE(s.created_at, now()),
  CASE WHEN s.is_active = false THEN COALESCE(s.updated_at, now()) END
FROM tenant_memberships s
ON CONFLICT (id) DO UPDATE SET role=EXCLUDED.role, is_active=EXCLUDED.is_active, revoked_at=EXCLUDED.revoked_at, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.tenant_memberships' AS source, COUNT(*) AS source_rows FROM public.tenant_memberships;
SELECT 'v2.tenant_memberships' AS target, COUNT(*) AS target_rows FROM public.tenant_memberships;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: tenant_customizations
-- Source: tenant_customizations (live)  ->  Target: tenant_customizations (V2)
--
-- Notes:
--   tenant_customizations shape differs: live is key/value per tenant; V2 is catalog_record override. catalog_record_id is synthetic and must be reconciled with the real catalog tables.

INSERT INTO public.tenant_customizations (
  id,
  tenant_id,
  catalog_table,
  catalog_record_id,
  override_data,
  is_active,
  created_by,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  s.customization_type::text,
  gen_random_uuid(),
  jsonb_build_object('key', s.key, 'value', s.value, 'metadata', s.metadata),
  COALESCE(s.is_active, true),
  NULL::uuid,
  s.created_at,
  s.updated_at
FROM tenant_customizations s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.tenant_customizations' AS source, COUNT(*) AS source_rows FROM public.tenant_customizations;
SELECT 'v2.tenant_customizations' AS target, COUNT(*) AS target_rows FROM public.tenant_customizations;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
