// Single source of truth for canonical roles and permissions (JS runtime version)
// This file is the adapter between the backend permission model (role_catalog +
// permission_catalog exposed via get_app_context / get_my_permissions) and the
// frontend's legacy role-based helpers.

/**
 * @typedef {'viewer'|'student'|'alumni'|'employer'|'recruiter'|'mentor'|'faculty'|'staff'|'moderator'|'placement_officer'|'admin'|'super_admin'|'institute_owner'} TenantRole
 */

/**
 * @typedef {'platform_owner'|'platform_admin'|'implementation_officer'} PlatformRole
 */

/**
 * @typedef {TenantRole|PlatformRole|'alumni'|'student'|'employer'|'admin'|'super_admin'|'placement_officer'} AppRole
 */

/** Canonical tenant roles in ascending order of privilege (least → most). */
export const TENANT_ROLES = [
  'viewer',
  'student',
  'alumni',
  'employer',
  'recruiter',
  'mentor',
  'faculty',
  'staff',
  'moderator',
  'placement_officer',
  'admin',
  'super_admin',
  'institute_owner',
];

/** Canonical platform roles. */
export const PLATFORM_ROLES = ['platform_owner', 'platform_admin', 'implementation_officer'];

/** All roles accepted by the runtime validators. */
export const ALL_ROLES = [...PLATFORM_ROLES, ...TENANT_ROLES];

/** UI labels for canonical roles. */
export const ROLE_LABELS = {
  viewer: 'Viewer',
  student: 'Student',
  alumni: 'Alumni',
  employer: 'Employer',
  recruiter: 'Recruiter',
  mentor: 'Mentor',
  faculty: 'Faculty',
  staff: 'Staff',
  moderator: 'Moderator',
  placement_officer: 'Placement Officer',
  admin: 'Admin',
  super_admin: 'Super Admin',
  institute_owner: 'Institute Owner',
  platform_owner: 'Platform Owner',
  platform_admin: 'Platform Admin',
  implementation_officer: 'Implementation Officer',
};

/** Options used by tenant role selectors. Excludes platform roles. */
export const TENANT_ROLE_OPTIONS = TENANT_ROLES.map((value) => ({ label: ROLE_LABELS[value], value }));

/** Options used by platform role selectors. */
export const PLATFORM_ROLE_OPTIONS = PLATFORM_ROLES.map((value) => ({ label: ROLE_LABELS[value], value }));

/** Legacy-compatible options (registration dropdowns).  */
export const ROLE_OPTIONS = [
  { label: 'Alumni', value: 'alumni' },
  { label: 'Student', value: 'student' },
  { label: 'Employer', value: 'employer' },
  { label: 'Admin', value: 'admin' },
  { label: 'Super Admin', value: 'super_admin' },
  { label: 'Institute Owner', value: 'institute_owner' },
  // placement_officer is invite-only; explicitly excluded from public registration dropdowns
  { label: 'Placement Officer', value: 'placement_officer' },
];

/** Tenant roles that count as admin-like for legacy UI gating. */
export const ADMIN_LIKE_ROLES = ['admin', 'super_admin', 'institute_owner', 'placement_officer'];

/** Tenant roles with placement staff powers. */
export const PLACEMENT_STAFF_ROLES = ['admin', 'super_admin', 'institute_owner', 'placement_officer'];

/**
 * Accept either a role string or an appContext object and return the role string.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} input
 * @returns {string | null}
 */
const toRole = (input) => {
  if (!input) return null;
  if (typeof input === 'string') return input;
  if (typeof input === 'object' && !Array.isArray(input)) {
    return input.platform_role || input.tenant_role || null;
  }
  return null;
};

/**
 * Returns the effective tenant role from the canonical app context.
 * Prefers the default/active tenant membership for the current tenant.
 * @param {{ tenant_roles?: Array<{tenant_id?: string, role?: string, is_default?: boolean, is_active?: boolean}> } | null} appContext
 * @param {string|null} activeTenantId
 * @returns {string|null}
 */
export const getEffectiveTenantRole = (appContext, activeTenantId = null) => {
  const list = appContext?.tenant_roles;
  if (!Array.isArray(list) || list.length === 0) return null;
  const active = list.find((m) => m.is_active && activeTenantId && m.tenant_id === activeTenantId);
  const defaulted = list.find((m) => m.is_active && m.is_default);
  return active?.role || defaulted?.role || list[0]?.role || null;
};

/**
 * Returns the effective platform role from the canonical app context.
 * @param {{ platform_roles?: Array<{role?: string, is_active?: boolean}> } | null} appContext
 * @returns {string|null}
 */
export const getEffectivePlatformRole = (appContext) => {
  const list = appContext?.platform_roles;
  if (!Array.isArray(list) || list.length === 0) return null;
  return list.find((m) => m.is_active)?.role || list[0]?.role || null;
};

/**
 * Returns the single effective role for routing and legacy UI checks.
 * Platform roles take precedence over tenant roles.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} appContextOrRole
 * @returns {string|null}
 */
export const getEffectiveRole = (appContextOrRole, activeTenantId = null) => {
  const role = toRole(appContextOrRole);
  if (role) return role;
  const platformRole = getEffectivePlatformRole(appContextOrRole);
  if (platformRole) return platformRole;
  return getEffectiveTenantRole(appContextOrRole, activeTenantId);
};

/**
 * Check if a value is a recognized canonical role.
 * @param {any} v
 * @returns {v is AppRole}
 */
export const isRole = (v) => typeof v === 'string' && ALL_ROLES.includes(v);

/**
 * Check if a value is a recognized canonical tenant role.
 * @param {any} v
 * @returns {v is TenantRole}
 */
export const isTenantRole = (v) => typeof v === 'string' && TENANT_ROLES.includes(v);

/**
 * Check if a value is a recognized canonical platform role.
 * @param {any} v
 * @returns {v is PlatformRole}
 */
export const isPlatformRole = (v) => typeof v === 'string' && PLATFORM_ROLES.includes(v);

/**
 * Admin-like for legacy UI gating: admin, super_admin, institute_owner, and platform admins.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 */
export const isAdminLike = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role ? ADMIN_LIKE_ROLES.includes(role) || PLATFORM_ROLES.includes(role) : false;
};

/**
 * Explicit helpers to match consumer code expectations.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 */
export const isAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role ? ['admin', 'super_admin', 'institute_owner'].includes(role) || PLATFORM_ROLES.includes(role) : false;
};

export const isSuperAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role ? ['super_admin', 'institute_owner', 'platform_owner', 'platform_admin'].includes(role) : false;
};

export const isEmployer = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'employer';
};

/**
 * Check if a role is a placement staff role.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 */
export const isPlacementStaff = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role ? PLACEMENT_STAFF_ROLES.includes(role) || PLATFORM_ROLES.includes(role) : false;
};

/**
 * Canonical home path for each role.
 * Accepts a role string or an app context/effective-role object.
 *
 * Platform roles take precedence over tenant roles for routing.
 *
 * @param {string | { tenant_role?: string, persona?: string, platform_role?: string } | null | undefined} role
 * @returns {string}
 */
export const getRoleHomePath = (role) => {
  // Handle object form (effective role or app context)
  if (role && typeof role === 'object' && !Array.isArray(role)) {
    const platformRole = role.platform_role;
    if (platformRole === 'platform_owner' || platformRole === 'platform_admin') {
      return '/super-admin-dashboard';
    }
    if (platformRole === 'implementation_officer') {
      return '/admin-dashboard';
    }
    const effective = role.tenant_role || role.persona || role.role;
    return getRoleHomePath(effective);
  }

  // Legacy string form
  switch (role) {
    case 'platform_owner':
    case 'platform_admin':
    case 'super_admin':
    case 'institute_owner':
      return '/super-admin-dashboard';
    case 'implementation_officer':
    case 'admin':
      return '/admin-dashboard';
    case 'placement_officer':
      return '/placement-dashboard';
    case 'employer':
    case 'recruiter':
      return '/employer-dashboard';
    case 'student':
      return '/student-dashboard';
    case 'alumni':
    default:
      return '/alumni-dashboard';
  }
};

/**
 * Check whether the current user's canonical permission list includes a permission.
 * Accepts either a canonical permission name (e.g. 'mentorship.manage') or a
 * legacy frontend capability string (e.g. 'view:feedback_reports').
 *
 * @param {{ permissions?: string[] } | null} appContext
 * @param {string} permission
 * @returns {boolean}
 */
export const hasPermission = (appContext, permission) => {
  if (!permission) return true;
  const perms = appContext?.permissions || [];

  // Legacy frontend capability strings that do not exist in the canonical catalog
  if (permission === 'access:all') {
    return isAdminLike(appContext);
  }

  if (permission === 'view:feedback_reports') {
    return perms.includes('tenant.content.moderate') || perms.includes('platform.tenants.manage');
  }

  if (permission === 'manage_settings') {
    return perms.includes('tenant.settings.manage') || perms.includes('platform.tenants.manage');
  }

  // Direct canonical permission check
  if (perms.includes(permission)) return true;

  return false;
};

/**
 * @param {{ permissions?: string[] } | null} appContext
 * @param {string[]} permissions
 */
export const hasAnyPermission = (appContext, permissions) => {
  if (!Array.isArray(permissions)) return false;
  return permissions.some((p) => hasPermission(appContext, p));
};

/**
 * @param {{ permissions?: string[] } | null} appContext
 * @param {string[]} permissions
 */
export const hasAllPermissions = (appContext, permissions) => {
  if (!Array.isArray(permissions)) return false;
  return permissions.every((p) => hasPermission(appContext, p));
};
