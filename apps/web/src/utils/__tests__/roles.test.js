// roles.test.js — Canonical authz/RBAC split-module tests
//
// The legacy roles.js monolith was split into roleLabels.js, roleIdentity.js,
// roleRouting.js, and capabilityAdapter.js on 2026-07-28. This test file
// replaces the old role-string tests with tests of the split modules.

import {
  TENANT_ROLES,
  PLATFORM_ROLES,
  ALL_ROLES,
  ROLE_LABELS,
  ROLE_OPTIONS,
  TENANT_ROLE_OPTIONS,
  PLATFORM_ROLE_OPTIONS,
} from '../roleLabels';
import { isRole, isTenantRole, isPlatformRole, isEmployer } from '../roleIdentity';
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
  PERMISSIONS,
} from '../capabilityAdapter';

describe('authz/RBAC split modules', () => {
  describe('roleLabels', () => {
    it('TENANT_ROLES contains all canonical tenant roles and no UI aliases', () => {
      expect(TENANT_ROLES).toContain('admin');
      expect(TENANT_ROLES).toContain('tenant_admin');
      expect(TENANT_ROLES).toContain('institute_owner');
      expect(TENANT_ROLES).toContain('placement_officer');
      expect(TENANT_ROLES).not.toContain('super_admin');
    });

    it('PLATFORM_ROLES contains all canonical platform roles', () => {
      expect(PLATFORM_ROLES).toEqual(
        expect.arrayContaining(['platform_owner', 'platform_admin', 'implementation_officer'])
      );
    });

    it('ALL_ROLES is the union of tenant and platform roles', () => {
      expect(ALL_ROLES).toEqual(expect.arrayContaining([...TENANT_ROLES, ...PLATFORM_ROLES]));
    });

    it('ROLE_LABELS provides a label for every canonical role', () => {
      ALL_ROLES.forEach((role) => {
        expect(ROLE_LABELS[role]).toEqual(expect.any(String));
        expect(ROLE_LABELS[role].length).toBeGreaterThan(0);
      });
    });

    it('ROLE_LABELS keeps super_admin as a display-only UI alias', () => {
      expect(ROLE_LABELS.super_admin).toBe('Super Admin');
    });

    it('ROLE_OPTIONS uses canonical values and excludes super_admin', () => {
      const values = ROLE_OPTIONS.map((o) => o.value);
      expect(values).toContain('admin');
      expect(values).toContain('institute_owner');
      expect(values).not.toContain('super_admin');
      ROLE_OPTIONS.forEach((opt) => {
        expect(opt.label).toBe(ROLE_LABELS[opt.value]);
      });
    });

    it('TENANT_ROLE_OPTIONS excludes platform roles', () => {
      const values = TENANT_ROLE_OPTIONS.map((o) => o.value);
      expect(values).not.toContain('platform_owner');
      expect(values).not.toContain('platform_admin');
      expect(values).not.toContain('implementation_officer');
    });

    it('PLATFORM_ROLE_OPTIONS contains only platform roles', () => {
      const values = PLATFORM_ROLE_OPTIONS.map((o) => o.value);
      expect(values).toEqual(expect.arrayContaining(PLATFORM_ROLES));
    });
  });

  describe('roleIdentity', () => {
    it('isRole recognizes all canonical roles and rejects UI alias super_admin', () => {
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
      expect(isTenantRole('super_admin')).toBe(false);
    });

    it('isPlatformRole recognizes only platform roles', () => {
      expect(isPlatformRole('platform_owner')).toBe(true);
      expect(isPlatformRole('platform_admin')).toBe(true);
      expect(isPlatformRole('admin')).toBe(false);
      expect(isPlatformRole('super_admin')).toBe(false);
    });

    it('isEmployer recognizes only employer', () => {
      expect(isEmployer('employer')).toBe(true);
      ['alumni', 'student', 'admin', 'super_admin', 'placement_officer'].forEach((r) => {
        expect(isEmployer(r)).toBe(false);
      });
      expect(isEmployer(null)).toBe(false);
      expect(isEmployer(undefined)).toBe(false);
    });

    it('isEmployer accepts an object with tenant_role', () => {
      expect(isEmployer({ tenant_role: 'employer' })).toBe(true);
      expect(isEmployer({ tenant_role: 'alumni' })).toBe(false);
    });
  });

  describe('roleRouting', () => {
    it('maps platform/institute owner roles to the super-admin dashboard', () => {
      expect(getRoleHomePath('platform_owner')).toBe('/super-admin-dashboard');
      expect(getRoleHomePath('platform_admin')).toBe('/super-admin-dashboard');
      expect(getRoleHomePath('institute_owner')).toBe('/super-admin-dashboard');
      expect(getRoleHomePath('super_admin')).toBe('/super-admin-dashboard');
    });

    it('maps tenant admin and implementation officer to admin dashboard', () => {
      expect(getRoleHomePath('admin')).toBe('/admin-dashboard');
      expect(getRoleHomePath('implementation_officer')).toBe('/admin-dashboard');
      expect(getRoleHomePath('tenant_admin')).toBe('/admin-dashboard');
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

    it('getEffectiveRole maps canonical platform roles to the super_admin UI label', () => {
      expect(getEffectiveRole({ platform_roles: [{ role: 'platform_owner', is_active: true }] })).toBe('super_admin');
      expect(getEffectiveRole({ platform_roles: [{ role: 'platform_admin', is_active: true }] })).toBe('super_admin');
      expect(getEffectiveRole({ tenant_roles: [{ role: 'institute_owner', is_active: true, is_default: true }] })).toBe('super_admin');
    });

    it('getEffectiveRole maps tenant_admin and implementation officer to admin UI label', () => {
      expect(getEffectiveRole({ tenant_roles: [{ role: 'tenant_admin', is_active: true, is_default: true }] })).toBe('admin');
      expect(getEffectiveRole({ platform_roles: [{ role: 'implementation_officer', is_active: true }] })).toBe('admin');
    });
  });

  describe('capabilityAdapter', () => {
    const superAdminCtx = { permissions: ['platform.tenants.manage'] };
    const adminCtx = { permissions: ['admin.console.access'] };
    const placementCtx = { permissions: ['placement.manage'] };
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
      expect(canAccessAdminConsole(superAdminCtx)).toBe(true);
      expect(canAccessAdminConsole(alumniCtx)).toBe(false);
    });

    it('canPerformSuperAdminActions requires platform-level permissions', () => {
      expect(canPerformSuperAdminActions(superAdminCtx)).toBe(true);
      expect(canPerformSuperAdminActions(adminCtx)).toBe(false);
      expect(canPerformSuperAdminActions(alumniCtx)).toBe(false);
    });

    it('isAdminLevelUser is true for admin or super-admin permissions', () => {
      expect(isAdminLevelUser(adminCtx)).toBe(true);
      expect(isAdminLevelUser(superAdminCtx)).toBe(true);
      expect(isAdminLevelUser(placementCtx)).toBe(false);
      expect(isAdminLevelUser(alumniCtx)).toBe(false);
    });

    it('canManagePlacement requires placement permissions', () => {
      expect(canManagePlacement(placementCtx)).toBe(true);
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

    it('access:all grants everything', () => {
      const allCtx = { permissions: ['access:all'] };
      expect(canPerformSuperAdminActions(allCtx)).toBe(true);
      expect(canAccessAdminConsole(allCtx)).toBe(true);
      expect(canManagePlacement(allCtx)).toBe(true);
    });

    it('PERMISSIONS export contains the expected permission arrays', () => {
      expect(PERMISSIONS.SUPER_ADMIN).toContain('platform.tenants.manage');
      expect(PERMISSIONS.ADMIN_CONSOLE).toContain('admin.console.access');
      expect(PERMISSIONS.PLACEMENT_STAFF).toContain('placement.manage');
    });
  });
});
