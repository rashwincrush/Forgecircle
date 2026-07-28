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
 * platform/tenant role string.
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
 * Return the effective UI role (legacy label) for a canonical role or appContext.
 * This lets identity checks treat 'platform_owner' / 'institute_owner' etc. as
 * 'super_admin', and 'tenant_admin' / 'implementation_officer' as 'admin'.
 * @param {string | { tenant_role?: string, platform_role?: string, active_tenant_id?: string, platform_roles?: Array, tenant_roles?: Array } | null | undefined} input
 * @returns {string | null}
 */
const toEffectiveRole = (input) => {
  if (!input) return null;
  if (typeof input === 'string') return getEffectiveRole(input);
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
  return role === 'employer' || role === 'recruiter';
};

/**
 * Identity check: is the role student?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isStudent = (roleOrContext) => {
  const role = toEffectiveRole(roleOrContext);
  return role === 'student';
};

/**
 * Identity check: is the role alumni?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isAlumni = (roleOrContext) => {
  const role = toEffectiveRole(roleOrContext);
  return role === 'alumni';
};

/**
 * Identity check: is the role admin (legacy UI admin or above)?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isAdmin = (roleOrContext) => {
  const role = toEffectiveRole(roleOrContext);
  return role === 'admin' || role === 'super_admin';
};

/**
 * Identity check: is the role super admin (legacy UI super admin or above)?
 * @param {string | { tenant_role?: string, platform_role?: string } | null | undefined} roleOrContext
 * @returns {boolean}
 */
export const isSuperAdmin = (roleOrContext) => {
  const role = toEffectiveRole(roleOrContext);
  return role === 'super_admin';
};
