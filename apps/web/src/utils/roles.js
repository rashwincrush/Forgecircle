// Single source of truth for app roles (JS runtime version)
// If you migrate the app to TypeScript fully, you can use roles.ts; this JS file exists for bundlers not configured for TS.

/** @typedef {'alumni'|'student'|'employer'|'admin'|'super_admin'|'placement_officer'} AppRole */

/** @type {Record<AppRole, string>} */
export const ROLE_LABELS = {
  alumni: 'Alumni',
  student: 'Student',
  employer: 'Employer',
  admin: 'Admin',
  super_admin: 'Super Admin',
  placement_officer: 'Placement Officer',
};

/** @type {Array<{label:string, value:AppRole}>} */
export const ROLE_OPTIONS = [
  { label: 'Alumni', value: 'alumni' },
  { label: 'Student', value: 'student' },
  { label: 'Employer', value: 'employer' },
  { label: 'Admin', value: 'admin' },
  { label: 'Super Admin', value: 'super_admin' },
  // placement_officer is invite-only; explicitly excluded from public registration dropdowns
  { label: 'Placement Officer', value: 'placement_officer' },
];

/**
 * @param {AppRole | null | undefined} r
 */
export const isAdminLike = (r) => r === 'admin' || r === 'super_admin' || r === 'placement_officer';

/**
 * Explicit helpers to match consumer code expectations
 */
export const isAdmin = (role) => role === 'admin' || role === 'super_admin';
export const isEmployer = (role) => role === 'employer';

/**
 * Runtime guard to validate role enum values before sending to RPC
 * @param {any} v
 * @returns {v is AppRole}
 */
export const isRole = (v) =>
  typeof v === 'string' &&
  ['alumni', 'student', 'employer', 'admin', 'super_admin', 'placement_officer'].includes(v);

/**
 * Check if a role is a placement staff role (admin, super_admin, or placement_officer).
 */
export const isPlacementStaff = (role) =>
  role === 'admin' || role === 'super_admin' || role === 'placement_officer';

/**
 * Canonical array of placement staff roles.
 * Use this for default props, allowLists, and tierBypassRoles.
 */
export const PLACEMENT_STAFF_ROLES = ['admin', 'super_admin', 'placement_officer'];

/**
 * Canonical home path for each role.
 * Used after login, for the sidebar Home link, and for /dashboard redirects.
 *
 * CIRCLE-688/689: Now persona-aware. Accepts either:
 *   - a tenant_role string (legacy)
 *   - an effective-role object { tenant_role, persona } from v_effective_role
 *   - an app_context object { tenant_role, platform_role } from get_app_context()
 *
 * Platform roles take precedence over tenant roles for routing.
 *
 * @param {string | { tenant_role?: string, persona?: string, platform_role?: string } | null | undefined} role
 * @returns {string}
 */
export const getRoleHomePath = (role) => {
  // Handle object form (effective role or app context)
  if (role && typeof role === 'object' && !Array.isArray(role)) {
    // Platform roles take precedence
    const platformRole = role.platform_role;
    if (platformRole === 'platform_owner' || platformRole === 'platform_admin') {
      return '/super-admin-dashboard';
    }
    if (platformRole === 'implementation_officer') {
      return '/admin-dashboard';
    }
    // Fall through to tenant_role or persona
    const effective = role.tenant_role || role.persona || role.role;
    return getRoleHomePath(effective);
  }

  // Legacy string form
  switch (role) {
    case 'platform_owner':
    case 'platform_admin':
    case 'super_admin':
      return '/super-admin-dashboard';
    case 'implementation_officer':
    case 'institute_owner':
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
