-- =============================================================================
-- ForgeCircle Data Migration Rehearsal — public → forge (core identity)
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Isolated-environment rehearsal only. Do NOT run against production.
--
-- Scope:
--   1. public.tenants            → forge.tenants
--   2. public.profiles           → forge.profiles (authority columns removed)
--   3. public.tenant_memberships → forge.tenant_memberships (legacy role mapped)
--   4. Backfill default tenant membership for profiles with no membership row
--   5. Create platform_memberships for legacy super_admin / is_admin users
--
-- After running, compare the public vs forge row counts reported at the end.
-- =============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 0. Legacy → canonical role mapping (in-session temp table)
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE _role_map (
  legacy_role text PRIMARY KEY,
  tenant_role text,
  platform_role text
);

INSERT INTO _role_map (legacy_role, tenant_role, platform_role) VALUES
  ('alumni',            'alumni',            NULL),
  ('student',           'student',           NULL),
  ('employer',          'employer',          NULL),
  ('admin',             'admin',             NULL),
  ('placement_officer', 'placement_officer', NULL),
  ('super_admin',       'institute_admin',      'platform_admin'),
  ('_deprecated_mentor','mentor',            NULL),
  ('member',            'viewer',            NULL);

-- ---------------------------------------------------------------------------
-- 1. Tenants
-- ---------------------------------------------------------------------------
-- Preserve public tenants first, then recover any tenant_id referenced by
-- profiles or memberships that does not have a tenant row.
INSERT INTO forge.tenants (
  id, slug, legal_name, display_name, status, primary_domain,
  country_code, timezone, created_at, updated_at
)
SELECT
  id,
  slug,
  name,
  name,
  CASE WHEN is_active THEN 'active' ELSE 'suspended' END::forge.tenant_status_enum,
  domain,
  'IN',
  'Asia/Kolkata',
  created_at,
  updated_at
FROM public.tenants
ON CONFLICT (id) DO NOTHING;

-- Placeholder tenants for any orphaned tenant_id references.
INSERT INTO forge.tenants (
  id, slug, legal_name, display_name, status, country_code, timezone
)
SELECT DISTINCT
  p.tenant_id,
  'tenant-' || LEFT(REPLACE(p.tenant_id::text, '-', ''), 8),
  'Recovered Tenant ' || p.tenant_id::text,
  'Recovered Tenant',
  'active'::forge.tenant_status_enum,
  'IN',
  'Asia/Kolkata'
FROM public.profiles p
WHERE p.tenant_id NOT IN (SELECT id FROM public.tenants)
  AND p.tenant_id NOT IN (SELECT id FROM forge.tenants)
ON CONFLICT (id) DO NOTHING;

INSERT INTO forge.tenants (
  id, slug, legal_name, display_name, status, country_code, timezone
)
SELECT DISTINCT
  tm.tenant_id,
  'tenant-' || LEFT(REPLACE(tm.tenant_id::text, '-', ''), 8),
  'Recovered Tenant ' || tm.tenant_id::text,
  'Recovered Tenant',
  'active'::forge.tenant_status_enum,
  'IN',
  'Asia/Kolkata'
FROM public.tenant_memberships tm
WHERE tm.tenant_id NOT IN (SELECT id FROM public.tenants)
  AND tm.tenant_id NOT IN (SELECT id FROM forge.tenants)
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. Profiles
-- ---------------------------------------------------------------------------
-- default_tenant is the tenant_memberships row marked is_default, falling back
-- to profiles.tenant_id.  lifecycle_status absorbs legacy is_active/deleted and
-- approval state.  Authority columns (role, is_admin) are intentionally omitted.
WITH default_tenant AS (
  SELECT DISTINCT ON (user_id)
    user_id,
    tenant_id AS default_tenant_id
  FROM public.tenant_memberships
  WHERE is_default = true
  ORDER BY user_id, created_at
)
INSERT INTO forge.profiles (
  id,
  tenant_id,
  email,
  first_name,
  last_name,
  full_name,
  avatar_url,
  graduation_year,
  current_position,
  location,
  bio,
  linkedin_url,
  twitter_url,
  website_url,
  created_at,
  updated_at,
  phone,
  company_name,
  company_website,
  industry,
  phone_number,
  degree_program,
  current_job_title,
  about,
  headline,
  resume_url,
  wants_job_alerts,
  is_available_for_mentorship,
  mentorship_topics,
  show_in_directory,
  is_deleted,
  degree_code,
  company_size,
  department_id,
  expected_graduation_year,
  onboarding_completed_at,
  onboarding_skipped,
  lifecycle_status,
  default_tenant_id,
  onboarding_completed,
  is_profile_complete
)
SELECT
  p.id,
  COALESCE(dt.default_tenant_id, p.tenant_id),
  p.email,
  p.first_name,
  p.last_name,
  p.full_name,
  p.avatar_url,
  p.graduation_year,
  p.current_position,
  p.location,
  p.bio,
  p.linkedin_url,
  p.twitter_url,
  p.website_url,
  p.created_at,
  p.updated_at,
  p.phone,
  p.company_name,
  p.company_website,
  p.industry,
  p.phone_number,
  p.degree_program,
  p.current_job_title,
  p.about,
  p.headline,
  p.resume_url,
  p.wants_job_alerts,
  p.is_available_for_mentorship,
  p.mentorship_topics,
  p.show_in_directory,
  p.is_deleted,
  p.degree_code,
  p.company_size,
  p.department_id,
  p.expected_graduation_year,
  p.onboarding_completed_at,
  p.onboarding_skipped,
  CASE
    WHEN p.is_deleted THEN 'deleted'
    WHEN p.is_active = false THEN 'inactive'
    WHEN p.approval_status = 'pending' THEN 'pending'
    WHEN p.approval_status = 'rejected' THEN 'rejected'
    ELSE 'active'
  END,
  COALESCE(dt.default_tenant_id, p.tenant_id),
  (p.onboarding_completed_at IS NOT NULL),
  p.is_profile_complete
FROM public.profiles p
LEFT JOIN default_tenant dt ON dt.user_id = p.id
WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 3. Tenant memberships from public.tenant_memberships
-- ---------------------------------------------------------------------------
INSERT INTO forge.tenant_memberships (
  tenant_id,
  user_id,
  tenant_role,
  is_active,
  is_default,
  granted_at
)
SELECT
  tm.tenant_id,
  tm.user_id,
  COALESCE(rm.tenant_role, 'viewer')::forge.tenant_role_enum,
  tm.is_active,
  tm.is_default,
  tm.created_at
FROM public.tenant_memberships tm
LEFT JOIN _role_map rm ON rm.legacy_role = tm.role
WHERE EXISTS (SELECT 1 FROM forge.profiles fp WHERE fp.id = tm.user_id)
  AND EXISTS (SELECT 1 FROM forge.tenants t WHERE t.id = tm.tenant_id)
ON CONFLICT (tenant_id, user_id, tenant_role) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 4. Backfill default tenant membership for profiles with no membership row
-- ---------------------------------------------------------------------------
INSERT INTO forge.tenant_memberships (
  tenant_id,
  user_id,
  tenant_role,
  is_active,
  is_default,
  granted_at
)
SELECT
  fp.tenant_id,
  fp.id,
  COALESCE(rm_tm.tenant_role, rm_p.tenant_role, 'viewer')::forge.tenant_role_enum,
  fp.lifecycle_status NOT IN ('deleted', 'inactive', 'rejected'),
  true,
  fp.created_at
FROM forge.profiles fp
LEFT JOIN public.tenant_memberships ptm ON ptm.user_id = fp.id
LEFT JOIN _role_map rm_tm ON rm_tm.legacy_role = ptm.role
LEFT JOIN public.profiles p ON p.id = fp.id
LEFT JOIN _role_map rm_p ON rm_p.legacy_role = p.role::text
WHERE NOT EXISTS (
  SELECT 1 FROM forge.tenant_memberships tm
  WHERE tm.user_id = fp.id
)
ON CONFLICT (tenant_id, user_id, tenant_role) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 5. Platform memberships for legacy super_admin / is_admin users
-- ---------------------------------------------------------------------------
INSERT INTO forge.platform_memberships (
  user_id,
  platform_role,
  is_active,
  granted_at
)
SELECT DISTINCT
  p.id,
  'platform_admin'::forge.platform_role_enum,
  true,
  now()
FROM public.profiles p
WHERE (p.role = 'super_admin' OR p.is_admin = true)
  AND EXISTS (SELECT 1 FROM forge.profiles fp WHERE fp.id = p.id)
ON CONFLICT (user_id, platform_role) DO NOTHING;

COMMIT;

-- ---------------------------------------------------------------------------
-- 6. Verification counts
-- ---------------------------------------------------------------------------
SELECT 'public.profiles' AS source, count(*) FROM public.profiles
UNION ALL
SELECT 'forge.profiles', count(*) FROM forge.profiles
UNION ALL
SELECT 'public.tenant_memberships', count(*) FROM public.tenant_memberships
UNION ALL
SELECT 'forge.tenant_memberships', count(*) FROM forge.tenant_memberships
UNION ALL
SELECT 'forge.platform_memberships', count(*) FROM forge.platform_memberships
UNION ALL
SELECT 'forge.tenants', count(*) FROM forge.tenants
ORDER BY 1;

-- ---------------------------------------------------------------------------
-- 7. Sample authority sanity check
-- ---------------------------------------------------------------------------
SELECT
  p.email,
  p.role AS legacy_role,
  p.is_admin AS legacy_is_admin,
  array_agg(DISTINCT tm.tenant_role) AS tenant_roles,
  array_agg(DISTINCT pm.platform_role) AS platform_roles
FROM public.profiles p
LEFT JOIN forge.tenant_memberships tm ON tm.user_id = p.id
LEFT JOIN forge.platform_memberships pm ON pm.user_id = p.id
GROUP BY p.id, p.email, p.role, p.is_admin
ORDER BY p.email;
