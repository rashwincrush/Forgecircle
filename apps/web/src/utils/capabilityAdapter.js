import { getEffectiveRole } from './roleRouting';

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
// NOTE: platform.tenants.manage was removed from this list (RC-1 fix, 2026-08-02).
// It is a PLATFORM-level permission, not a tenant admin console permission.
// Platform roles (platform_owner, platform_admin, CSM, AM, IO) should NOT pass
// the admin console gate. They have their own /platform/*, /implementation/*,
// /customer-success/*, /account-management/* routes.
// Permission split (2026-08-05): platform.tenants.manage is now split into:
//   platform.tenants.manage (PO/PA), .io (IO), .csm (CSM), .am (AM)
const ADMIN_CONSOLE_PERMISSIONS = [
  'admin.console.access',
  'tenant.members.manage',
];

const SUPER_ADMIN_PERMISSIONS = [
  'platform.roleplay.swap',
];

const PLACEMENT_STAFF_PERMISSIONS = [
  'placement_drives.manage',
  'placement_reports.view',
  'company.crm.manage',
  'tenant.placement.manage',
  'access:all',
];

const TENANT_MANAGE_PERMISSIONS = [
  'tenant.members.manage',
  'tenant.members.assign_admin',
];

// F-T2-01 fix: Single SSOT for "admin-like" permissions used by AuthContext (isAdminLike flag)
// and ProtectedRoute (approval/onboarding bypass). Both must use the same list to avoid
// divergence. This is the BROAD list — includes placement permissions for UX bypass purposes.
// AdminGate uses the NARROW canAccessAdminConsole() instead (admin.console.access + tenant.members.manage only).
export const ADMIN_LIKE_PERMISSIONS = [
  'admin.console.access',
  'platform.tenants.manage',
  'platform.tenants.manage.io',
  'platform.tenants.manage.csm',
  'platform.tenants.manage.am',
  'tenant.members.assign_admin',
  'tenant.owner.assign',
  'tenant.content.moderate',
  'placement_drives.manage',
  'placement_reports.view',
];

// Platform support permissions — minimal scope: support queue + tenant view-as only
const PLATFORM_SUPPORT_PERMISSIONS = [
  'platform.support.access',
  'platform.impersonation.start',
];

// Data action permissions — platform_support is NEVER granted these
const DATA_UPLOAD_PERMISSIONS = ['data.upload'];
const DATA_DOWNLOAD_PERMISSIONS = ['data.download'];
const DATA_EXPORT_PERMISSIONS = ['data.export'];
const DATA_IMPORT_PERMISSIONS = ['data.import'];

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
  return perms.includes(permission);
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
 * UI capability: is the user an admin-level user (tenant admin console access)?
 * Replaces: isAdmin(role)
 *
 * NOTE: This was previously [...ADMIN_CONSOLE_PERMISSIONS, ...SUPER_ADMIN_PERMISSIONS]
 * which caused platform roles (platform_owner, platform_admin, CSM, AM, IO) to
 * incorrectly pass the admin gate (RC-1 fix, 2026-08-02). Platform super-admin
 * capabilities are checked separately via canPerformSuperAdminActions().
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const isAdminLevelUser = (appContext) =>
  hasAnyPermission(appContext, ADMIN_CONSOLE_PERMISSIONS);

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
  hasPermission(appContext, 'platform.tenants.manage') ||
  hasPermission(appContext, 'platform.tenants.manage.io') ||
  hasPermission(appContext, 'platform.tenants.manage.csm') ||
  hasPermission(appContext, 'platform.tenants.manage.am');

/**
 * UI capability: can the user invite platform users?
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canInvitePlatformUsers = (appContext) =>
  hasPermission(appContext, 'platform.users.invite');

/**
 * UI capability: is the user a platform-level operator (platform_owner / platform_admin)?
 * Platform-level users manage tenants, packages, and platform health — they do NOT
 * need tenant-scoped admin tools (content moderation, data tools, tenant settings)
 * or end-user features (jobs, mentorship, events).
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const isPlatformLevelUser = (appContext) =>
  hasAnyPermission(appContext, [
    'platform.tenants.manage',
    'platform.tenants.manage.io',
    'platform.tenants.manage.csm',
    'platform.tenants.manage.am',
    'platform.users.invite',
    'platform.packages.manage',
  ]);

/**
 * UI capability: is the user a platform support agent?
 * Checks role IDENTITY (platform_support), not just the platform.support.access
 * permission — because implementation_officer and customer_success_manager also
 * have platform.support.access but are NOT support agents.
 *
 * Accepts a role string, an appContext object with role info, or a permissions
 * array (fallback — less accurate, will check permission only).
 *
 * @param {string | { permissions?: string[], platform_role?: string, tenant_role?: string, platform_roles?: Array, tenant_roles?: Array } | string[] | null | undefined} appContextOrRole
 * @returns {boolean}
 */
export const isPlatformSupportUser = (appContextOrRole) => {
  // If it's a string, check role identity directly
  if (typeof appContextOrRole === 'string') {
    return appContextOrRole === 'platform_support';
  }
  // If it's an object with role info, use getEffectiveRole for identity check
  if (appContextOrRole && typeof appContextOrRole === 'object' && !Array.isArray(appContextOrRole)) {
    const effectiveRole = getEffectiveRole(appContextOrRole);
    if (effectiveRole) {
      return effectiveRole === 'platform_support';
    }
    // Fallback: if no role info but has permissions, check permission (less accurate)
    // This maintains backward compatibility for callers passing permission-only objects
    return hasPermission(appContextOrRole, 'platform.support.access');
  }
  // If it's a permissions array (legacy call pattern), we can't check identity
  // Fall back to permission check — caller should be updated to pass role/appContext
  return hasPermission(appContextOrRole, 'platform.support.access');
};

/**
 * UI capability: can the user start a tenant view-as (impersonation) session?
 * Platform support agents and super-admin-level users can start view-as.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @returns {boolean}
 */
export const canStartTenantViewAs = (appContext) =>
  hasAnyPermission(appContext, [
    'platform.impersonation.start',
    'platform.tenants.manage',
    'platform.tenants.manage.io',
    'platform.tenants.manage.csm',
    'platform.tenants.manage.am',
  ]);

// ─── Data Action Capabilities ─────────────────────────────────────────────
// These are blocked for platform_support AND during any view-as/preview mode.
// The isPreviewMode parameter is passed from ViewAsRoleContext to ensure
// data actions are blocked regardless of role when in preview mode.

/**
 * UI capability: can the user upload data/files to the system?
 * Blocked for platform_support and during view-as preview mode.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {boolean} isPreviewMode — true when in view-as/impersonation mode
 * @returns {boolean}
 */
export const canUploadData = (appContext, isPreviewMode = false) => {
  if (isPreviewMode) return false;
  return hasAnyPermission(appContext, DATA_UPLOAD_PERMISSIONS);
};

/**
 * UI capability: can the user download data/files from the system?
 * Blocked for platform_support and during view-as preview mode.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {boolean} isPreviewMode — true when in view-as/impersonation mode
 * @returns {boolean}
 */
export const canDownloadData = (appContext, isPreviewMode = false) => {
  if (isPreviewMode) return false;
  return hasAnyPermission(appContext, DATA_DOWNLOAD_PERMISSIONS);
};

/**
 * UI capability: can the user export data (CSV, reports, etc.)?
 * Blocked for platform_support and during view-as preview mode.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {boolean} isPreviewMode — true when in view-as/impersonation mode
 * @returns {boolean}
 */
export const canExportData = (appContext, isPreviewMode = false) => {
  if (isPreviewMode) return false;
  return hasAnyPermission(appContext, DATA_EXPORT_PERMISSIONS);
};

/**
 * UI capability: can the user import data (CSV, files, etc.)?
 * Blocked for platform_support and during view-as preview mode.
 *
 * @param {{ permissions?: string[] } | string[] | null | undefined} appContext
 * @param {boolean} isPreviewMode — true when in view-as/impersonation mode
 * @returns {boolean}
 */
export const canImportData = (appContext, isPreviewMode = false) => {
  if (isPreviewMode) return false;
  return hasAnyPermission(appContext, DATA_IMPORT_PERMISSIONS);
};

// Export permission arrays for consumers that need to check against AuthContext directly
export const PERMISSIONS = {
  ADMIN_CONSOLE: ADMIN_CONSOLE_PERMISSIONS,
  SUPER_ADMIN: SUPER_ADMIN_PERMISSIONS,
  PLACEMENT_STAFF: PLACEMENT_STAFF_PERMISSIONS,
  TENANT_MANAGE: TENANT_MANAGE_PERMISSIONS,
  PLATFORM_SUPPORT: PLATFORM_SUPPORT_PERMISSIONS,
  DATA_UPLOAD: DATA_UPLOAD_PERMISSIONS,
  DATA_DOWNLOAD: DATA_DOWNLOAD_PERMISSIONS,
  DATA_EXPORT: DATA_EXPORT_PERMISSIONS,
  DATA_IMPORT: DATA_IMPORT_PERMISSIONS,
};
