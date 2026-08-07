// roleIdentity.js — Role identity and type validation checks
//
// These functions check whether a value IS a specific role (identity), not
// whether a user HAS a permission (authorization). Identity checks are used
// for UI rendering decisions (e.g., "show employer-specific UI"), NOT for
// access control. The backend (RLS + protected RPCs) is the sole authority.
//
// For permission-based checks, use capabilityAdapter.js.
//
// Extracted from roles.js on 2026-07-28.
// Updated 2026-08-02: Removed toEffectiveRole() collapsing. Identity checks
// now use the canonical role directly — no more 12→5 alias mapping.
// Updated 2026-08-07: `platform_owner` IS a valid canonical identity — it is
// the highest-priority platform role. All 13 canonical roles are valid identities.

import { ALL_ROLES, TENANT_ROLES, PLATFORM_ROLES } from './roleLabels';
import { getEffectiveRole } from './roleRouting';

/**
 * Check if a value is a recognized canonical role (tenant or platform).
 * @param {any} v
 * @returns {v is string}
 */
export const isRole = (v) => typeof v === 'string' && ALL_ROLES.includes(v);

/**
 * Check if a value is a recognized canonical tenant role.
 * @param {any} v
 * @returns {v is string}
 */
export const isTenantRole = (v) => typeof v === 'string' && TENANT_ROLES.includes(v);

/**
 * Check if a value is a recognized canonical platform role.
 * @param {any} v
 * @returns {v is string}
 */
export const isPlatformRole = (v) => typeof v === 'string' && PLATFORM_ROLES.includes(v);

/**
 * Accept either a role string or an appContext object and return the canonical
 * role string. Uses getEffectiveRole which returns the canonical role directly
 * (no more collapsing to UI aliases).
 * @param {string | { tenant_role?: string, platform_role?: string, active_tenant_id?: string, platform_roles?: Array, tenant_roles?: Array } | null | undefined} input
 * @returns {string | null}
 */
const toRole = (input) => {
  if (!input) return null;
  if (typeof input === 'string') {
    // Backward compat: old JWT tokens may still have 'tenant_admin'
    return input === 'tenant_admin' ? 'institute_admin' : input;
  }
  if (typeof input === 'object' && !Array.isArray(input)) {
    return getEffectiveRole(input, input?.active_tenant_id);
  }
  return null;
};

/**
 * Identity check: is the role employer-like?
 * This is a role identity check for UI rendering, NOT an authorization check.
 * For permission-based checks, use capabilityAdapter.js.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isEmployer = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'employer';
};

/**
 * Identity check: is the role student?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isStudent = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'student';
};

/**
 * Identity check: is the role alumni?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isAlumni = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'alumni';
};

/**
 * Identity check: is the role an admin-level role?
 * Checks canonical admin roles directly (no more platform_owner alias).
 * Admin-level: admin, institute_admin, institute_owner,
 *              customer_success_manager, account_manager, implementation_officer
 * For authorization, use capabilityAdapter.canAccessAdminConsole() instead.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'admin' || role === 'institute_admin' || role === 'tenant_admin' || role === 'institute_owner' ||
    role === 'customer_success_manager' || role === 'account_manager' ||
    role === 'implementation_officer';
};

/**
 * Identity check: is the role a platform-super-admin-level role?
 * Platform super-admin: platform_owner, platform_admin only.
 * NOTE: institute_admin is the TENANT-layer super admin (highest tenant role),
 * but is NOT a platform super admin. These are separate layers.
 * For authorization, use capabilityAdapter.canPerformSuperAdminActions() instead.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isSuperAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'platform_owner' || role === 'platform_admin';
};

/**
 * Identity check: is the role the tenant-layer super admin?
 * institute_admin is the highest-privilege TENANT role (the former super_admin
 * within the tenant layer). platform_owner is a separate platform-layer role.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isInstituteAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'institute_admin';
};

/**
 * Identity check: is the role institute_admin or institute_owner?
 * Used for gating settings pages that coordinators (admin role) should not see.
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isInstituteAdminOrOwner = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'institute_admin' || role === 'institute_owner';
};

/**
 * Identity check: is the role platform_support?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isPlatformSupport = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'platform_support';
};

/**
 * Identity check: is the role placement_officer?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isPlacementOfficer = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'placement_officer';
};
