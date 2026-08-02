-- Migration: Fix role permission gaps identified by deep IA audit (RC-5, RC-8, RC-9)
-- Date: 2026-08-02
-- Audit: apps/reports/role_ia_audit_2026-08-02/
--
-- Root causes addressed:
--   RC-5: institute_owner (P70) has only 9 permissions while tenant_admin (P60) has 22.
--         Institute owner should have AT LEAST as many permissions as tenant_admin,
--         PLUS owner-specific permissions (tenant.owner.assign, tenant.owner.transfer).
--   RC-8: messaging.send is missing for institute_owner (needs DM capability).
--   RC-9: notifications.access is only granted to admin + tenant_admin.
--         All active roles should see the notifications bell.
--   Universal: profile.settings.access is missing for 7 roles (all should see own profile).
--
-- Safety:
--   - No DELETE statements
--   - No DROP statements
--   - Idempotent: uses ON CONFLICT DO NOTHING
--   - Only adds permissions, never removes

BEGIN;

-- ============================================================================
-- RC-5: Grant institute_owner all tenant_admin permissions + owner-specific
-- ============================================================================
-- institute_owner currently has 9 permissions. tenant_admin has 22.
-- Grant institute_owner everything tenant_admin has, keeping owner-specific perms.

INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name = 'institute_owner'
  AND pc.name IN (
    -- All permissions that tenant_admin has (22 total)
    'admin.console.access',
    'admin.console.manage_settings',
    'alumni_giving.access',
    'company.crm.manage',
    'directory.alumni.view',
    'events.access',
    'events.create',
    'groups.access',
    'jobs.post',
    'jobs.view',
    'mentorship.manage',
    'messaging.send',
    'news.access',
    'notifications.access',
    'placement_drives.manage',
    'placement_reports.view',
    'profile.settings.access',
    'tenant.content.moderate',
    'tenant.members.assign_admin',
    'tenant.members.manage',
    'tenant.placement.manage',
    'tenant.settings.manage'
  )
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- ============================================================================
-- RC-9: Grant notifications.access to all active roles
-- ============================================================================
-- Currently only admin + tenant_admin have it. All roles should see the bell.

INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name IN (
    'student', 'alumni', 'employer', 'placement_officer',
    'institute_owner', 'tenant_admin', 'admin',
    'platform_owner', 'platform_admin',
    'customer_success_manager', 'account_manager',
    'implementation_officer', 'platform_support'
  )
  AND pc.name = 'notifications.access'
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- ============================================================================
-- Universal: Grant profile.settings.access to all active roles
-- ============================================================================
-- Currently missing for 7 roles. All authenticated users should manage their own profile.

INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name IN (
    'student', 'alumni', 'employer', 'placement_officer',
    'institute_owner', 'tenant_admin', 'admin',
    'platform_owner', 'platform_admin',
    'customer_success_manager', 'account_manager',
    'implementation_officer', 'platform_support'
  )
  AND pc.name = 'profile.settings.access'
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- ============================================================================
-- Verification queries (run after migration to confirm)
-- ============================================================================

-- Verify institute_owner permission count (should be 24: 22 tenant_admin + 2 owner-specific)
-- SELECT rc.name, COUNT(*) as perm_count
-- FROM public.role_permissions rp
-- JOIN public.role_catalog rc ON rp.role_id = rc.id
-- WHERE rc.name IN ('institute_owner', 'tenant_admin')
-- GROUP BY rc.name;

-- Verify notifications.access is granted to all 13 active roles
-- SELECT rc.name, pc.name
-- FROM public.role_permissions rp
-- JOIN public.role_catalog rc ON rp.role_id = rc.id
-- JOIN public.permission_catalog pc ON rp.permission_id = pc.id
-- WHERE pc.name = 'notifications.access'
-- ORDER BY rc.name;

-- Verify profile.settings.access is granted to all 13 active roles
-- SELECT rc.name, pc.name
-- FROM public.role_permissions rp
-- JOIN public.role_catalog rc ON rp.role_id = rc.id
-- JOIN public.permission_catalog pc ON rp.permission_id = pc.id
-- WHERE pc.name = 'profile.settings.access'
-- ORDER BY rc.name;

COMMIT;
