-- forge → public data migration template
-- Run this after creating the forge schema and before promotion.
-- Assumes source data is in public_legacy and target schema is forge.
-- This is a pre-promotion artifact for the SSOT cutover.

-- 1. Pre-migration: global catalogs and enums
-- (enums are created by forge_schema.sql; populate catalog tables)

-- 2. Tenants
INSERT INTO forge.tenants (id, name, slug, status, settings, created_at, updated_at)
SELECT id, name, slug, status, settings, created_at, updated_at
FROM public_legacy.tenants
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  slug = EXCLUDED.slug,
  status = EXCLUDED.status,
  settings = EXCLUDED.settings,
  updated_at = EXCLUDED.updated_at;

-- 3. Identity / profiles
INSERT INTO forge.profiles (
  id, email, first_name, last_name, phone, avatar_url, bio, status,
  lifecycle_status, approval_status, is_active, is_email_verified,
  onboarding_status, default_tenant_id, created_at, updated_at
)
SELECT
  id, email, first_name, last_name, phone, avatar_url, bio, status,
  lifecycle_status, approval_status, is_active, is_email_verified,
  onboarding_status, default_tenant_id, created_at, updated_at
FROM public_legacy.profiles
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  first_name = EXCLUDED.first_name,
  last_name = EXCLUDED.last_name,
  phone = EXCLUDED.phone,
  avatar_url = EXCLUDED.avatar_url,
  bio = EXCLUDED.bio,
  status = EXCLUDED.status,
  lifecycle_status = EXCLUDED.lifecycle_status,
  approval_status = EXCLUDED.approval_status,
  is_active = EXCLUDED.is_active,
  is_email_verified = EXCLUDED.is_email_verified,
  onboarding_status = EXCLUDED.onboarding_status,
  default_tenant_id = EXCLUDED.default_tenant_id,
  updated_at = EXCLUDED.updated_at;

-- 4. Platform memberships
INSERT INTO forge.platform_memberships (user_id, platform_role, is_active, granted_at, revoked_at)
SELECT user_id, platform_role, is_active, granted_at, revoked_at
FROM public_legacy.platform_memberships
ON CONFLICT (user_id, platform_role) DO UPDATE SET
  is_active = EXCLUDED.is_active,
  granted_at = EXCLUDED.granted_at,
  revoked_at = EXCLUDED.revoked_at;

-- 5. Tenant memberships
INSERT INTO forge.tenant_memberships (user_id, tenant_id, tenant_role, is_active, is_default, granted_at, revoked_at)
SELECT user_id, tenant_id, tenant_role, is_active, is_default, granted_at, revoked_at
FROM public_legacy.tenant_memberships
ON CONFLICT (user_id, tenant_id) DO UPDATE SET
  tenant_role = EXCLUDED.tenant_role,
  is_active = EXCLUDED.is_active,
  is_default = EXCLUDED.is_default,
  granted_at = EXCLUDED.granted_at,
  revoked_at = EXCLUDED.revoked_at;

-- 6. Permissions and entitlements
INSERT INTO forge.role_catalog (id, name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority)
SELECT id, name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority
FROM public_legacy.role_catalog
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  layer = EXCLUDED.layer,
  is_platform_role = EXCLUDED.is_platform_role,
  is_tenant_role = EXCLUDED.is_tenant_role,
  is_persona = EXCLUDED.is_persona,
  priority = EXCLUDED.priority;

INSERT INTO forge.permission_catalog (id, name, description, category, is_platform_level, is_tenant_level, is_feature_use, is_lifecycle)
SELECT id, name, description, category, is_platform_level, is_tenant_level, is_feature_use, is_lifecycle
FROM public_legacy.permission_catalog
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  category = EXCLUDED.category,
  is_platform_level = EXCLUDED.is_platform_level,
  is_tenant_level = EXCLUDED.is_tenant_level,
  is_feature_use = EXCLUDED.is_feature_use,
  is_lifecycle = EXCLUDED.is_lifecycle;

INSERT INTO forge.role_permissions (role_id, permission_id)
SELECT role_id, permission_id
FROM public_legacy.role_permissions
ON CONFLICT (role_id, permission_id) DO NOTHING;

INSERT INTO forge.feature_catalog (id, feature_key, feature_name, description, category, is_enabled, created_at, updated_at)
SELECT id, feature_key, feature_name, description, category, is_enabled, created_at, updated_at
FROM public_legacy.feature_catalog
ON CONFLICT (id) DO UPDATE SET
  feature_key = EXCLUDED.feature_key,
  feature_name = EXCLUDED.feature_name,
  description = EXCLUDED.description,
  category = EXCLUDED.category,
  is_enabled = EXCLUDED.is_enabled,
  updated_at = EXCLUDED.updated_at;

INSERT INTO forge.feature_permission_requirements (feature_key, permission_key, action, is_required, created_at)
SELECT feature_key, permission_key, action, is_required, created_at
FROM public_legacy.feature_permission_requirements
ON CONFLICT (feature_key, permission_key, action) DO UPDATE SET
  is_required = EXCLUDED.is_required;

INSERT INTO forge.packages (id, package_key, display_name, description, status, created_at, updated_at)
SELECT id, package_key, display_name, description, status, created_at, updated_at
FROM public_legacy.packages
ON CONFLICT (id) DO UPDATE SET
  package_key = EXCLUDED.package_key,
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  status = EXCLUDED.status,
  updated_at = EXCLUDED.updated_at;

INSERT INTO forge.package_features (package_id, feature_key, is_included, created_at)
SELECT package_id, feature_key, is_included, created_at
FROM public_legacy.package_features
ON CONFLICT (package_id, feature_key) DO UPDATE SET
  is_included = EXCLUDED.is_included;

INSERT INTO forge.tenant_entitlements (id, tenant_id, package_id, status, billing_cycle, started_at, ended_at, created_at, updated_at)
SELECT id, tenant_id, package_id, status, billing_cycle, started_at, ended_at, created_at, updated_at
FROM public_legacy.tenant_entitlements
ON CONFLICT (id) DO UPDATE SET
  tenant_id = EXCLUDED.tenant_id,
  package_id = EXCLUDED.package_id,
  status = EXCLUDED.status,
  billing_cycle = EXCLUDED.billing_cycle,
  started_at = EXCLUDED.started_at,
  ended_at = EXCLUDED.ended_at,
  updated_at = EXCLUDED.updated_at;

-- 7. Domain-root tables (tenant-scoped)
-- Repeat the pattern for each tenant-scoped table identified in the disposition inventory.
-- Example:
-- INSERT INTO forge.events (id, tenant_id, title, status, created_at, updated_at)
-- SELECT id, tenant_id, title, status, created_at, updated_at
-- FROM public_legacy.events
-- ON CONFLICT (id) DO UPDATE SET ...

-- 8. Child records, messages/files, audit/support/history
-- Populate in dependency order after domain roots.

-- 9. Post-migration reconciliation trigger
-- Run forge_validation.sql after this script.
