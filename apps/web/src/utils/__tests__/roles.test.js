// roles.test.js — Canonical authz/RBAC split-module tests
//
// The legacy roles.js monolith was split into roleLabels.js, roleIdentity.js,
// roleRouting.js, and capabilityAdapter.js on 2026-07-28. This test file
// replaces the old role-string tests with tests of the split modules.
//
// Updated 2026-08-02: Tests reflect the new canonical role scheme.
// - 13 canonical roles (7 tenant + 6 platform including platform_support)
// - No more 12→5 collapsing (mapCanonicalToUiRole removed)
// - super_admin is NOT a canonical role — it's a legacy UI alias only
// - getEffectiveRole returns canonical roles directly
// - isAdmin/isSuperAdmin check canonical roles, not collapsed aliases

import {
  TENANT_ROLES,
  PLATFORM_ROLES,
  ALL_ROLES,
  ROLE_LABELS,
  ROLE_ABBREVIATIONS,
  ROLE_OPTIONS,
  TENANT_ROLE_OPTIONS,
  PLATFORM_ROLE_OPTIONS,
} from '../roleLabels';
import {
  isRole,
  isTenantRole,
  isPlatformRole,
  isEmployer,
  isStudent,
  isAlumni,
  isAdmin,
  isSuperAdmin,
  isPlatformSupport,
  isPlacementOfficer,
} from '../roleIdentity';
import { getRoleHomePath, getEffectiveRole } from '../roleRouting';
import {
  hasPermission,
  hasAnyPermission,
  canAccessAdminConsole,
  canPerformSuperAdminActions,
  isAdminLevelUser,
  canManagePlacement,
  canManageTenantMembers,
  canManageTenants,
  canInvitePlatformUsers,
  isPlatformLevelUser,
  isPlatformSupportUser,
  canStartTenantViewAs,
  canUploadData,
  canDownloadData,
  canExportData,
  canImportData,
  PERMISSIONS,
} from '../capabilityAdapter';

describe('authz/RBAC split modules', () => {
  describe('roleLabels', () => {
    it('TENANT_ROLES contains all 7 canonical tenant roles and no UI aliases', () => {
      expect(TENANT_ROLES).toContain('admin');
      expect(TENANT_ROLES).toContain('institute_admin');
      expect(TENANT_ROLES).toContain('institute_owner');
      expect(TENANT_ROLES).toContain('placement_officer');
      expect(TENANT_ROLES).not.toContain('super_admin');
      expect(TENANT_ROLES).toHaveLength(7);
    });

    it('PLATFORM_ROLES contains all 6 canonical platform roles including platform_support', () => {
      expect(PLATFORM_ROLES).toEqual(
        expect.arrayContaining([
          'platform_owner',
          'platform_admin',
          'customer_success_manager',
          'account_manager',
          'implementation_officer',
          'platform_support',
        ])
      );
      expect(PLATFORM_ROLES).toHaveLength(6);
    });

    it('ALL_ROLES is the union of tenant and platform roles (13 total)', () => {
      expect(ALL_ROLES).toEqual(expect.arrayContaining([...TENANT_ROLES, ...PLATFORM_ROLES]));
      expect(ALL_ROLES).toHaveLength(13);
    });

    it('ROLE_LABELS provides a distinct label for every canonical role', () => {
      ALL_ROLES.forEach((role) => {
        expect(ROLE_LABELS[role]).toEqual(expect.any(String));
        expect(ROLE_LABELS[role].length).toBeGreaterThan(0);
      });
    });

    it('ROLE_LABELS uses abbreviations for long platform role names', () => {
      expect(ROLE_LABELS.customer_success_manager).toBe('CSM');
      expect(ROLE_LABELS.implementation_officer).toBe('IO');
      expect(ROLE_LABELS.account_manager).toBe('AM');
      expect(ROLE_LABELS.platform_support).toBe('Platform Support');
    });

    it('ROLE_LABELS does not include removed legacy aliases super_admin and owner', () => {
      // super_admin was consolidated into institute_admin (tenant-layer super admin).
      // platform_owner remains the platform-layer super admin (separate).
      // owner was removed as a legacy alias.
      expect(ROLE_LABELS.super_admin).toBeUndefined();
      expect(ROLE_LABELS.owner).toBeUndefined();
      expect(ROLE_LABELS.institute_admin).toBe('Institute Admin');
      expect(ROLE_LABELS.platform_owner).toBe('Platform Owner');
    });

    it('ROLE_ABBREVIATIONS provides short forms for compact UI contexts', () => {
      ALL_ROLES.forEach((role) => {
        expect(ROLE_ABBREVIATIONS[role]).toEqual(expect.any(String));
      });
      expect(ROLE_ABBREVIATIONS.placement_officer).toBe('PO');
      expect(ROLE_ABBREVIATIONS.platform_support).toBe('PS');
      expect(ROLE_ABBREVIATIONS.customer_success_manager).toBe('CSM');
    });

    it('ROLE_OPTIONS uses canonical values and excludes platform roles + super_admin', () => {
      const values = ROLE_OPTIONS.map((o) => o.value);
      expect(values).toContain('admin');
      expect(values).toContain('institute_owner');
      expect(values).not.toContain('super_admin');
      expect(values).not.toContain('platform_owner');
      ROLE_OPTIONS.forEach((opt) => {
        expect(opt.label).toBe(ROLE_LABELS[opt.value]);
      });
    });

    it('TENANT_ROLE_OPTIONS excludes platform roles', () => {
      const values = TENANT_ROLE_OPTIONS.map((o) => o.value);
      expect(values).not.toContain('platform_owner');
      expect(values).not.toContain('platform_admin');
      expect(values).not.toContain('implementation_officer');
      expect(values).not.toContain('platform_support');
    });

    it('PLATFORM_ROLE_OPTIONS contains only platform roles including platform_support', () => {
      const values = PLATFORM_ROLE_OPTIONS.map((o) => o.value);
      expect(values).toEqual(expect.arrayContaining(PLATFORM_ROLES));
      expect(values).toContain('platform_support');
    });
  });

  describe('roleIdentity', () => {
    it('isRole recognizes all 13 canonical roles and rejects UI alias super_admin', () => {
      ALL_ROLES.forEach((r) => expect(isRole(r)).toBe(true));
      expect(isRole('super_admin')).toBe(false);
      expect(isRole('root')).toBe(false);
      expect(isRole(123)).toBe(false);
      expect(isRole(null)).toBe(false);
      expect(isRole(undefined)).toBe(false);
      expect(isRole({ role: 'admin' })).toBe(false);
    });

    it('isTenantRole recognizes only tenant roles', () => {
      expect(isTenantRole('admin')).toBe(true);
      expect(isTenantRole('institute_owner')).toBe(true);
      expect(isTenantRole('platform_owner')).toBe(false);
      expect(isTenantRole('platform_support')).toBe(false);
      expect(isTenantRole('super_admin')).toBe(false);
    });

    it('isPlatformRole recognizes only platform roles including platform_support', () => {
      expect(isPlatformRole('platform_owner')).toBe(true);
      expect(isPlatformRole('platform_admin')).toBe(true);
      expect(isPlatformRole('platform_support')).toBe(true);
      expect(isPlatformRole('admin')).toBe(false);
      expect(isPlatformRole('super_admin')).toBe(false);
    });

    it('isEmployer recognizes only employer', () => {
      expect(isEmployer('employer')).toBe(true);
      ['alumni', 'student', 'admin', 'super_admin', 'placement_officer', 'platform_support'].forEach((r) => {
        expect(isEmployer(r)).toBe(false);
      });
      expect(isEmployer(null)).toBe(false);
      expect(isEmployer(undefined)).toBe(false);
    });

    it('isEmployer accepts an object with tenant_role', () => {
      expect(isEmployer({ tenant_role: 'employer' })).toBe(true);
      expect(isEmployer({ tenant_role: 'alumni' })).toBe(false);
    });

    it('isStudent recognizes only student', () => {
      expect(isStudent('student')).toBe(true);
      expect(isStudent('alumni')).toBe(false);
      expect(isStudent('admin')).toBe(false);
    });

    it('isAlumni recognizes only alumni', () => {
      expect(isAlumni('alumni')).toBe(true);
      expect(isAlumni('student')).toBe(false);
      expect(isAlumni('admin')).toBe(false);
    });

    it('isPlatformSupport recognizes only platform_support', () => {
      expect(isPlatformSupport('platform_support')).toBe(true);
      expect(isPlatformSupport('platform_owner')).toBe(false);
      expect(isPlatformSupport('admin')).toBe(false);
    });

    it('isPlacementOfficer recognizes only placement_officer', () => {
      expect(isPlacementOfficer('placement_officer')).toBe(true);
      expect(isPlacementOfficer('admin')).toBe(false);
    });

    it('isAdmin recognizes all admin-level canonical roles (not super_admin alias)', () => {
      expect(isAdmin('admin')).toBe(true);
      expect(isAdmin('institute_admin')).toBe(true);
      expect(isAdmin('institute_owner')).toBe(true);
      expect(isAdmin('customer_success_manager')).toBe(true);
      expect(isAdmin('account_manager')).toBe(true);
      expect(isAdmin('implementation_officer')).toBe(true);
      // NOT admin-level:
      expect(isAdmin('student')).toBe(false);
      expect(isAdmin('alumni')).toBe(false);
      expect(isAdmin('employer')).toBe(false);
      expect(isAdmin('placement_officer')).toBe(false);
      expect(isAdmin('platform_support')).toBe(false);
      expect(isAdmin('super_admin')).toBe(false); // no longer a valid identity
    });

    it('isSuperAdmin recognizes super-admin-level canonical roles (not super_admin alias)', () => {
      expect(isSuperAdmin('platform_owner')).toBe(true);
      expect(isSuperAdmin('platform_admin')).toBe(true);
      // RC-2 fix: institute_owner is a TENANT role, not a platform super admin
      expect(isSuperAdmin('institute_owner')).toBe(false);
      // NOT super-admin-level:
      expect(isSuperAdmin('admin')).toBe(false);
      expect(isSuperAdmin('institute_admin')).toBe(false);
      expect(isSuperAdmin('platform_support')).toBe(false);
      expect(isSuperAdmin('super_admin')).toBe(false); // no longer a valid identity
    });
  });

  describe('roleRouting', () => {
    it('maps platform owner/admin to platform dashboard and institute owner to admin dashboard', () => {
      expect(getRoleHomePath('platform_owner')).toBe('/platform');
      expect(getRoleHomePath('platform_admin')).toBe('/platform');
      expect(getRoleHomePath('institute_owner')).toBe('/admin-dashboard');
    });

    it('maps tenant admin roles to admin dashboard, platform middle roles to their own dashboards', () => {
      expect(getRoleHomePath('admin')).toBe('/admin-dashboard');
      expect(getRoleHomePath('institute_admin')).toBe('/admin-dashboard');
      // Platform middle roles now have their own dashboards (FSRD fix, 2026-08-01)
      expect(getRoleHomePath('implementation_officer')).toBe('/implementation');
      expect(getRoleHomePath('customer_success_manager')).toBe('/customer-success');
      expect(getRoleHomePath('account_manager')).toBe('/account-management');
    });

    it('maps platform_support to support dashboard', () => {
      expect(getRoleHomePath('platform_support')).toBe('/support/tickets');
    });

    it('maps known non-admin roles to their dashboards', () => {
      expect(getRoleHomePath('placement_officer')).toBe('/placement-dashboard');
      expect(getRoleHomePath('employer')).toBe('/employer-dashboard');
      expect(getRoleHomePath('student')).toBe('/student-dashboard');
      expect(getRoleHomePath('alumni')).toBe('/alumni-dashboard');
    });

    it('falls back to alumni dashboard for unknown/null roles', () => {
      expect(getRoleHomePath(null)).toBe('/alumni-dashboard');
      expect(getRoleHomePath(undefined)).toBe('/alumni-dashboard');
      expect(getRoleHomePath('unknown')).toBe('/alumni-dashboard');
      expect(getRoleHomePath('')).toBe('/alumni-dashboard');
    });

    it('getEffectiveRole returns canonical roles directly (no more collapsing to super_admin)', () => {
      expect(getEffectiveRole({ platform_roles: [{ role: 'platform_owner', is_active: true }] })).toBe('platform_owner');
      expect(getEffectiveRole({ platform_roles: [{ role: 'platform_admin', is_active: true }] })).toBe('platform_admin');
      expect(getEffectiveRole({ platform_roles: [{ role: 'platform_support', is_active: true }] })).toBe('platform_support');
      expect(getEffectiveRole({ tenant_roles: [{ role: 'institute_owner', is_active: true, is_default: true }] })).toBe('institute_owner');
    });

    it('getEffectiveRole returns canonical roles for admin-level roles (no more collapsing to admin)', () => {
      expect(getEffectiveRole({ tenant_roles: [{ role: 'institute_admin', is_active: true, is_default: true }] })).toBe('institute_admin');
      expect(getEffectiveRole({ platform_roles: [{ role: 'implementation_officer', is_active: true }] })).toBe('implementation_officer');
      expect(getEffectiveRole({ platform_roles: [{ role: 'customer_success_manager', is_active: true }] })).toBe('customer_success_manager');
      expect(getEffectiveRole({ platform_roles: [{ role: 'account_manager', is_active: true }] })).toBe('account_manager');
    });

    it('getEffectiveRole returns canonical role for string input', () => {
      expect(getEffectiveRole('platform_owner')).toBe('platform_owner');
      expect(getEffectiveRole('admin')).toBe('admin');
      expect(getEffectiveRole('platform_support')).toBe('platform_support');
    });
  });

  describe('capabilityAdapter', () => {
    const superAdminCtx = { permissions: ['platform.roleplay.swap', 'platform.tenants.manage'] };
    const adminCtx = { permissions: ['admin.console.access'] };
    const placementCtx = { permissions: ['placement_drives.manage'] };
    const supportCtx = { permissions: ['platform.support.access', 'platform.impersonation.start'], platform_role: 'platform_support', platform_roles: [{ role: 'platform_support', is_active: true }] };
    const alumniCtx = { permissions: [] };

    it('hasPermission checks a single canonical permission', () => {
      expect(hasPermission(adminCtx, 'admin.console.access')).toBe(true);
      expect(hasPermission(alumniCtx, 'admin.console.access')).toBe(false);
    });

    it('hasAnyPermission returns true when any permission is present', () => {
      expect(hasAnyPermission(adminCtx, ['admin.console.access', 'platform.tenants.manage'])).toBe(true);
      expect(hasAnyPermission(alumniCtx, ['admin.console.access'])).toBe(false);
    });

    it('canAccessAdminConsole requires admin-console permissions', () => {
      expect(canAccessAdminConsole(adminCtx)).toBe(true);

      expect(canAccessAdminConsole(superAdminCtx)).toBe(false);
      expect(canAccessAdminConsole(alumniCtx)).toBe(false);
      // Platform support does NOT have admin console access
      expect(canAccessAdminConsole(supportCtx)).toBe(false);
    });

    it('canPerformSuperAdminActions requires platform.roleplay.swap', () => {
      expect(canPerformSuperAdminActions(superAdminCtx)).toBe(true);
      expect(canPerformSuperAdminActions(adminCtx)).toBe(false);
      expect(canPerformSuperAdminActions(alumniCtx)).toBe(false);
      expect(canPerformSuperAdminActions(supportCtx)).toBe(false);
    });

    it('isAdminLevelUser is true for admin-console permissions', () => {
      expect(isAdminLevelUser(adminCtx)).toBe(true);
      expect(isAdminLevelUser(superAdminCtx)).toBe(false);
      expect(isAdminLevelUser(placementCtx)).toBe(false);
      expect(isAdminLevelUser(alumniCtx)).toBe(false);
      expect(isAdminLevelUser(supportCtx)).toBe(false);
    });

    it('canManagePlacement requires placement permissions', () => {
      expect(canManagePlacement(placementCtx)).toBe(true);
      // adminCtx has admin.console.access only (not placement permissions), so it should NOT pass
      expect(canManagePlacement(adminCtx)).toBe(false);
      expect(canManagePlacement(alumniCtx)).toBe(false);
    });

    it('canManageTenantMembers requires tenant membership permissions', () => {
      expect(canManageTenantMembers({ permissions: ['tenant.members.manage'] })).toBe(true);
      expect(canManageTenantMembers(alumniCtx)).toBe(false);
    });

    it('canManageTenants requires platform.tenants.manage', () => {
      expect(canManageTenants(superAdminCtx)).toBe(true);
      expect(canManageTenants(adminCtx)).toBe(false);
    });

    it('canInvitePlatformUsers requires platform.users.invite', () => {
      expect(canInvitePlatformUsers({ permissions: ['platform.users.invite'] })).toBe(true);
      expect(canInvitePlatformUsers(adminCtx)).toBe(false);
    });

    it('isPlatformLevelUser detects platform owner/admin', () => {
      expect(isPlatformLevelUser(superAdminCtx)).toBe(true);
      expect(isPlatformLevelUser({ permissions: ['platform.users.invite'] })).toBe(true);
      expect(isPlatformLevelUser(adminCtx)).toBe(false);
      expect(isPlatformLevelUser(supportCtx)).toBe(false);
    });

    it('isPlatformSupportUser detects platform support role (identity, not permission)', () => {
      expect(isPlatformSupportUser(supportCtx)).toBe(true);
      expect(isPlatformSupportUser(superAdminCtx)).toBe(false);
      expect(isPlatformSupportUser(adminCtx)).toBe(false);
      expect(isPlatformSupportUser(alumniCtx)).toBe(false);
      // IO has platform.support.access permission but is NOT a support agent
      const ioCtx = { permissions: ['platform.support.access', 'platform.tenants.manage'], platform_role: 'implementation_officer', platform_roles: [{ role: 'implementation_officer', is_active: true }] };
      expect(isPlatformSupportUser(ioCtx)).toBe(false);
      // String form
      expect(isPlatformSupportUser('platform_support')).toBe(true);
      expect(isPlatformSupportUser('implementation_officer')).toBe(false);
    });

    it('canStartTenantViewAs allows support agents and super-admins', () => {
      expect(canStartTenantViewAs(supportCtx)).toBe(true);
      expect(canStartTenantViewAs(superAdminCtx)).toBe(true);
      expect(canStartTenantViewAs(adminCtx)).toBe(false);
      expect(canStartTenantViewAs(alumniCtx)).toBe(false);
    });

    // ─── Data action capabilities ─────────────────────────────────────

    it('canUploadData is blocked during preview mode for all roles', () => {
      expect(canUploadData(superAdminCtx, true)).toBe(false);
      expect(canUploadData(adminCtx, true)).toBe(false);
      expect(canUploadData(supportCtx, true)).toBe(false);
    });

    it('canUploadData is blocked for platform_support even outside preview', () => {
      expect(canUploadData(supportCtx, false)).toBe(false);
    });

    it('canDownloadData is blocked during preview mode', () => {
      expect(canDownloadData(superAdminCtx, true)).toBe(false);
      expect(canDownloadData(supportCtx, true)).toBe(false);
      expect(canDownloadData(supportCtx, false)).toBe(false);
    });

    it('canExportData is blocked during preview mode and for platform_support', () => {
      expect(canExportData(superAdminCtx, true)).toBe(false);
      expect(canExportData(supportCtx, false)).toBe(false);
      expect(canExportData(supportCtx, true)).toBe(false);
    });

    it('canImportData is blocked during preview mode and for platform_support', () => {
      expect(canImportData(superAdminCtx, true)).toBe(false);
      expect(canImportData(supportCtx, false)).toBe(false);
    });

    it('canUploadData allows roles with data.upload permission outside preview', () => {
      const uploadCtx = { permissions: ['data.upload'] };
      expect(canUploadData(uploadCtx, false)).toBe(true);
      expect(canUploadData(uploadCtx, true)).toBe(false);
    });

    it('access:all does NOT grant super-admin actions (wildcard removed from capabilityAdapter)', () => {
      // RC-1 fix: access:all wildcard was removed from hasPermission/hasAnyPermission
      // to prevent platform roles from bypassing the admin console gate.
      // access:all remains only in legacyPermissionAdapter for route checks.
      // RCA-Eagle fix: access:all IS in PLACEMENT_STAFF_PERMISSIONS so admins can
      // access placement pages (defense-in-depth alignment with isPlacementStaff).
      const allCtx = { permissions: ['access:all'] };
      expect(canPerformSuperAdminActions(allCtx)).toBe(false);
      expect(canAccessAdminConsole(allCtx)).toBe(false);
      expect(canManagePlacement(allCtx)).toBe(true);
      expect(canUploadData(allCtx, false)).toBe(false);
      expect(canDownloadData(allCtx, false)).toBe(false);
      // access:all is still blocked during preview
      expect(canUploadData(allCtx, true)).toBe(false);
      expect(canDownloadData(allCtx, true)).toBe(false);
    });

    it('PERMISSIONS export contains the expected permission arrays', () => {
      expect(PERMISSIONS.SUPER_ADMIN).toContain('platform.roleplay.swap');
      expect(PERMISSIONS.ADMIN_CONSOLE).toContain('admin.console.access');
      expect(PERMISSIONS.PLACEMENT_STAFF).toContain('placement_drives.manage');
      expect(PERMISSIONS.PLATFORM_SUPPORT).toContain('platform.support.access');
      expect(PERMISSIONS.DATA_UPLOAD).toContain('data.upload');
      expect(PERMISSIONS.DATA_DOWNLOAD).toContain('data.download');
      expect(PERMISSIONS.DATA_EXPORT).toContain('data.export');
      expect(PERMISSIONS.DATA_IMPORT).toContain('data.import');
    });
  });
});
