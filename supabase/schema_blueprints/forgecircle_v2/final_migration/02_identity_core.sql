-- identity_core.sql
-- Final V2 migration for identity core: tenants, profiles, platform/tenant memberships, and tenant customizations.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 02 (run after 01_quarantine_and_helpers, before 03_global_catalogs)
-- Rollback note: To undo this file, delete from public.tenants, public.profiles,
--                public.platform_memberships, public.tenant_memberships, and
--                public.tenant_customizations for ids that came from live.*
--                (or restore the V2 public schema from the pre-migration snapshot).

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- tenants (source: live.tenants -> public.tenants)
-- ---------------------------------------------------------------------------
-- Decision: target onboarding/retirement/audit fields and dropped settings JSON
-- are intentionally omitted; they will use target defaults or NULL. Country and
-- timezone are defaulted to 'IN' / 'Asia/Kolkata' because the live schema does not
-- store them. tenant_status_enum is driven from is_active (true -> active,
-- false -> discovery); there is no richer live status to map.
SELECT public.migration_log_count('02_identity_core.sql','live','tenants','before');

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
  COALESCE(NULLIF(TRIM(s.slug),''), 'tenant-' || s.id::text),
  COALESCE(NULLIF(TRIM(s.name),''), NULLIF(TRIM(s.slug),''), 'Unnamed tenant')::text,
  COALESCE(NULLIF(TRIM(s.name),''), NULLIF(TRIM(s.slug),''), 'Unnamed tenant')::text,
  CASE WHEN COALESCE(s.is_active, true)
    THEN 'active'::public.tenant_status_enum
    ELSE 'discovery'::public.tenant_status_enum
  END,
  s.domain::text,
  'IN'::text,
  'Asia/Kolkata'::text,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, now())
FROM tenants s
WHERE s.id IS NOT NULL
ON CONFLICT (id) DO UPDATE SET
  legal_name = EXCLUDED.legal_name,
  display_name = EXCLUDED.display_name,
  status = EXCLUDED.status,
  updated_at = now();

SELECT public.migration_log_count('02_identity_core.sql','public','tenants','after');

-- ---------------------------------------------------------------------------
-- profiles (source: live.profiles -> public.profiles)
-- ---------------------------------------------------------------------------
-- Decision: source tenant_id maps to both tenant_id and default_tenant_id so the
-- default tenant matches the profile's owning tenant. lifecycle_status is derived
-- from is_deleted/is_active booleans. Full name falls back from first/last name
-- only when full_name is empty. Rows without a matching auth.users id are
-- quarantined because public.profiles.id is a foreign key to auth.users.
SELECT public.migration_log_count('02_identity_core.sql','live','profiles','before');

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
  COALESCE(
    NULLIF(TRIM(s.full_name),''),
    NULLIF(TRIM(CONCAT(s.first_name,' ',s.last_name)),'')
  )::text,
  s.avatar_url,
  CASE
    WHEN COALESCE(s.is_deleted, false) THEN 'deleted'
    WHEN COALESCE(s.is_active, true)   THEN 'active'
    ELSE 'inactive'
  END::text,
  COALESCE(s.is_deleted, false),
  s.tenant_id,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, now())
FROM profiles s
WHERE s.id IS NOT NULL
  AND s.email IS NOT NULL
  AND s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = s.id)
ON CONFLICT (id) DO UPDATE SET
  full_name = EXCLUDED.full_name,
  lifecycle_status = EXCLUDED.lifecycle_status,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '02_identity_core.sql',
  'profiles',
  s.id::text,
  'missing email, tenant_id not in public.tenants, or id not in auth.users',
  to_jsonb(s)
FROM profiles s
WHERE s.id IS NULL
   OR s.email IS NULL
   OR s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = s.id);

SELECT public.migration_log_count('02_identity_core.sql','public','profiles','after');

-- ---------------------------------------------------------------------------
-- platform_memberships (source: live.profiles -> public.platform_memberships)
-- ---------------------------------------------------------------------------
-- Decision: V2 splits platform and tenant authority. Live profiles with is_admin
-- true or role in ('super_admin','platform_admin','admin') become a single
-- platform_memberships row per user. Role mapping follows V2_FOUNDER_MAPPING_DECISIONS:
--   super_admin     -> platform_owner
--   admin/platform_admin -> platform_admin
--   anything else   -> platform_admin (fallback for is_admin = true)
-- The granted_by/revoked_by/revoked_at/reason audit fields use target defaults.
SELECT public.migration_log_count('02_identity_core.sql','live','profiles','before');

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
  CASE COALESCE(LOWER(TRIM(s.role::text)), '')
    WHEN 'super_admin'          THEN 'platform_owner'::public.platform_role_enum
    WHEN 'admin'                THEN 'platform_admin'::public.platform_role_enum
    WHEN 'platform_admin'       THEN 'platform_admin'::public.platform_role_enum
    WHEN 'implementation_admin' THEN 'implementation_admin'::public.platform_role_enum
    WHEN 'support_admin'        THEN 'support_admin'::public.platform_role_enum
    WHEN 'billing_admin'        THEN 'billing_admin'::public.platform_role_enum
    WHEN 'auditor'              THEN 'auditor'::public.platform_role_enum
    ELSE 'platform_admin'::public.platform_role_enum
  END,
  COALESCE(s.is_active, true),
  COALESCE(s.created_at, now())
FROM profiles s
WHERE (s.is_admin = true OR COALESCE(s.role::text,'') IN ('super_admin','platform_admin','admin'))
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.id)
ON CONFLICT (user_id, role) DO UPDATE SET
  is_active = EXCLUDED.is_active,
  granted_at = EXCLUDED.granted_at;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '02_identity_core.sql',
  'profiles',
  s.id::text,
  'admin-like source profile excluded because no matching public.profiles row',
  to_jsonb(s)
FROM profiles s
WHERE (s.is_admin = true OR COALESCE(s.role::text,'') IN ('super_admin','platform_admin','admin'))
  AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.id);

SELECT public.migration_log_count('02_identity_core.sql','public','platform_memberships','after');

-- ---------------------------------------------------------------------------
-- tenant_memberships (source: live.tenant_memberships -> public.tenant_memberships)
-- ---------------------------------------------------------------------------
-- Decision: live tenant_memberships.role is text and may not match V2 labels.
-- Use an explicit CASE map to tenant_role_enum and default unknown values to
-- 'member'. is_default is coalesced to false. revoked_at is set to created_at
-- only when is_active is false, preserving the existing audit semantics.
SELECT public.migration_log_count('02_identity_core.sql','live','tenant_memberships','before');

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
  CASE COALESCE(LOWER(TRIM(s.role::text)), '')
    WHEN 'tenant_owner'      THEN 'tenant_owner'::public.tenant_role_enum
    WHEN 'super_admin'       THEN 'tenant_owner'::public.tenant_role_enum
    WHEN 'admin'             THEN 'tenant_admin'::public.tenant_role_enum
    WHEN 'tenant_admin'      THEN 'tenant_admin'::public.tenant_role_enum
    WHEN 'placement_admin'   THEN 'placement_admin'::public.tenant_role_enum
    WHEN 'placement_officer' THEN 'placement_officer'::public.tenant_role_enum
    WHEN 'alumni_admin'      THEN 'alumni_admin'::public.tenant_role_enum
    WHEN 'content_moderator'  THEN 'content_moderator'::public.tenant_role_enum
    WHEN 'employer'          THEN 'employer'::public.tenant_role_enum
    WHEN 'mentor'             THEN 'mentor'::public.tenant_role_enum
    WHEN 'alumni'             THEN 'alumni'::public.tenant_role_enum
    WHEN 'student'            THEN 'student'::public.tenant_role_enum
    WHEN 'member'             THEN 'member'::public.tenant_role_enum
    ELSE 'member'::public.tenant_role_enum
  END,
  COALESCE(s.is_active, true),
  COALESCE(s.is_default, false),
  COALESCE(s.created_at, now()),
  CASE WHEN COALESCE(s.is_active, true) = false THEN COALESCE(s.created_at, now()) END
FROM tenant_memberships s
WHERE s.tenant_id IS NOT NULL
  AND s.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
ON CONFLICT (id) DO UPDATE SET
  role = EXCLUDED.role,
  is_active = EXCLUDED.is_active,
  revoked_at = EXCLUDED.revoked_at;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '02_identity_core.sql',
  'tenant_memberships',
  s.id::text,
  'missing tenant_id in public.tenants or user_id in public.profiles',
  to_jsonb(s)
FROM tenant_memberships s
WHERE s.tenant_id IS NULL
   OR s.user_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id);

SELECT public.migration_log_count('02_identity_core.sql','public','tenant_memberships','after');

-- ---------------------------------------------------------------------------
-- tenant_customizations (source: live.tenant_customizations -> public.tenant_customizations)
-- ---------------------------------------------------------------------------
-- Decision: live tenant_customizations stores per-tenant key/value records while
-- V2 expects a (tenant_id, catalog_table, catalog_record_id, override_data)
-- override row. catalog_table is mapped from customization_type; catalog_record_id
-- is a deterministic v5 UUID synthesized from the source id because live does not
-- have the actual global-catalog record id. The original key/value/metadata are
-- preserved inside override_data. created_by is omitted and left NULL. Real
-- catalog reconciliation is deferred to Stage 12 (Ashwin sign-off).
SELECT public.migration_log_count('02_identity_core.sql','live','tenant_customizations','before');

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
  COALESCE(s.customization_type, 'unknown')::text,
  extensions.uuid_generate_v5(
    extensions.uuid_nil(),
    'forgecircle:tenant_customization:' || s.id::text
  ),
  jsonb_build_object(
    'key', s.key,
    'value', s.value,
    'metadata', COALESCE(to_jsonb(s.metadata), '{}'::jsonb)
  ),
  COALESCE(s.is_active, true),
  NULL::uuid,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, now())
FROM tenant_customizations s
WHERE s.id IS NOT NULL
  AND s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '02_identity_core.sql',
  'tenant_customizations',
  s.id::text,
  'missing id or tenant_id in public.tenants',
  to_jsonb(s)
FROM tenant_customizations s
WHERE s.id IS NULL
   OR s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id);

SELECT public.migration_log_count('02_identity_core.sql','public','tenant_customizations','after');
