// legacyPermissionAdapter.js — Legacy capability string → canonical permission mapping
//
// This adapter keeps route-level `requiredPermission` props working with legacy
// frontend capability strings (e.g. 'view:feedback_reports') by mapping them to
// canonical permission catalog names (e.g. 'tenant.content.moderate').
//
// The production authorization path uses canonical permission names directly.
// New code should use canonical permission names, not legacy capability strings.
//
// Extracted from roles.js on 2026-07-28.

/**
 * Legacy frontend capability strings -> canonical permission catalog mapping.
 */
const LEGACY_PERMISSION_MAP = {
  'access:dashboard': (perms) => perms.length > 0,
  'access:profile_settings': ['profile.settings.access'],
  'access:all': ['admin.console.access', 'admin.console.manage_settings', 'platform.tenants.manage', 'platform.tenants.manage.io', 'platform.tenants.manage.csm', 'platform.tenants.manage.am', 'tenant.settings.manage', 'tenant.members.manage', 'tenant.placement.manage'],
  'manage_settings': ['admin.console.manage_settings', 'tenant.settings.manage', 'platform.tenants.manage', 'platform.tenants.manage.io', 'platform.tenants.manage.csm', 'platform.tenants.manage.am'],
  'view:feedback_reports': ['tenant.content.moderate', 'platform.tenants.manage', 'platform.tenants.manage.io', 'platform.tenants.manage.csm', 'platform.tenants.manage.am'],
  'request:mentorship': ['mentorship.request'],
  'view:alumni_directory': ['directory.alumni.view'],
  'access:events': ['events.access'],
  'events:create': ['events.create'],
  'access:groups': ['groups.access'],
  'apply:jobs': ['jobs.apply'],
  'post:jobs': ['jobs.post'],
  'view:job_applications': ['job_applications.view'],
  'view:jobs': ['jobs.view'],
  'message:users': ['messaging.send'],
  'manage:company_crm': ['company.crm.manage'],
  'manage:placement_drives': ['placement_drives.manage'],
  'view:placement_reports': ['placement_reports.view'],
  'manage:company_profile': ['company.profile.manage'],
  'access:news': ['news.access'],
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

  const mapping = LEGACY_PERMISSION_MAP[permission];
  if (mapping) {
    if (typeof mapping === 'function') return mapping(perms);
    return mapping.some((p) => perms.includes(p));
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
