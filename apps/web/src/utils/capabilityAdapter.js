// capabilityAdapter.js — Permission-backed UI capability functions
//
// SSOT: These adapters replace legacy roles.js predicates (isAdmin, isAdminLike,
// isSuperAdmin, isPlacementStaff) with canonical permission checks. They are
// backed by get_app_context() / hasPermission() from AuthContext, NOT by role
// name string comparisons.
//
// IMPORTANT: These are UI routing/presentation helpers only. The backend (RLS +
// protected RPCs) remains the sole security authority. See AuthContext.hasPermission().
//
// Migration pattern (from matter-labs block-explorer #609):
//   OLD: import { isAdmin } from '../utils/roles'; if (isAdmin(userRole)) { ... }
//   NEW: import { isAdminLevelUser } from '../utils/capabilityAdapter';
//        if (isAdminLevelUser(permissions)) { ... }
//
// roles.js has been deleted and split into:
//   - roleLabels.js      (display constants: ROLE_LABELS, TENANT_ROLE_OPTIONS)
//   - roleIdentity.js    (identity checks: isRole, isEmployer)
//   - roleRouting.js     (routing: getRoleHomePath, getEffectiveRole)
//   - legacyPermissionAdapter.js (legacy capability string → canonical permission mapping)
//   NEW: import { canAccessAdminConsole } from '../utils/capabilityAdapter';
//        if (canAccessAdminConsole(appContext)) { ... }
//
// Where appContext is the result of get_app_context() RPC, available via
// AuthContext as `appContext` or via useAuth() hook.

// Canonical permission keys for admin-level capabilities
const ADMIN_CONSOLE_PERMISSIONS = [
  'admin.console.access',
  'platform.tenants.manage',
  'tenant.members.manage',
];

const SUPER_ADMIN_PERMISSIONS = [
  'platform.tenants.manage',
  'platform.users.invite',
];

const PLACEMENT_STAFF_PERMISSIONS = [
  'tenant.placement.manage',
  'placement.manage',
];

const TENANT_MANAGE_PERMISSIONS = [
  'tenant.members.manage',
  'tenant.members.assign_admin',
];

/**
 * Check if the app context grants a specific permission.
 * Works with both the full appContext object and a permissions array.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {string} permission
 * @returns {boolean}
 */
export const hasPermission = (appContext, permission) => {
  if (!appContext || !permission) return false;
  const perms = Array.isArray(appContext) ? appContext : appContext.permissions;
  if (!Array.isArray(perms)) return false;
  return perms.includes(permission) || perms.includes('access:all');
};

/**
 * Check if the app context grants any of the specified permissions.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {string[]} permissions
 * @returns {boolean}
 */
export const hasAnyPermission = (appContext, permissions) => {
  if (!appContext || !Array.isArray(permissions) || permissions.length === 0) return false;
  const perms = Array.isArray(appContext) ? appContext : appContext.permissions;
  if (!Array.isArray(perms)) return false;
  if (perms.includes('access:all')) return true;
  return permissions.some((p) => perms.includes(p));
};

/**
 * UI capability: can the user access the admin console?
 * Replaces: isAdminLike(role)
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canAccessAdminConsole = (appContext) =>
  hasAnyPermission(appContext, ADMIN_CONSOLE_PERMISSIONS);

/**
 * UI capability: can the user perform super-admin level actions?
 * Replaces: isSuperAdmin(role)
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canPerformSuperAdminActions = (appContext) =>
  hasAnyPermission(appContext, SUPER_ADMIN_PERMISSIONS);

/**
 * UI capability: is the user an admin-level user (broader than super-admin)?
 * Replaces: isAdmin(role)
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const isAdminLevelUser = (appContext) =>
  hasAnyPermission(appContext, [...ADMIN_CONSOLE_PERMISSIONS, ...SUPER_ADMIN_PERMISSIONS]);

/**
 * UI capability: can the user perform placement staff actions?
 * Replaces: isPlacementStaff(role)
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canManagePlacement = (appContext) =>
  hasAnyPermission(appContext, PLACEMENT_STAFF_PERMISSIONS);

/**
 * UI capability: can the user manage tenant members?
 * Replaces: isAdminLike(role) in tenant management contexts
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canManageTenantMembers = (appContext) =>
  hasAnyPermission(appContext, TENANT_MANAGE_PERMISSIONS);

/**
 * UI capability: can the user manage tenants (platform-level)?
 * Replaces: isSuperAdmin(role) in tenant management contexts
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canManageTenants = (appContext) =>
  hasPermission(appContext, 'platform.tenants.manage');

/**
 * UI capability: can the user invite platform users?
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canInvitePlatformUsers = (appContext) =>
  hasPermission(appContext, 'platform.users.invite');

// Export permission arrays for consumers that need to check against AuthContext directly
export const PERMISSIONS = {
  ADMIN_CONSOLE: ADMIN_CONSOLE_PERMISSIONS,
  SUPER_ADMIN: SUPER_ADMIN_PERMISSIONS,
  PLACEMENT_STAFF: PLACEMENT_STAFF_PERMISSIONS,
  TENANT_MANAGE: TENANT_MANAGE_PERMISSIONS,
};
