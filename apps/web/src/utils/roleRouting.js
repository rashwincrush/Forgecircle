// roleRouting.js — Role-based UI routing functions
//
// Maps canonical backend roles to dashboard routes and effective UI roles.
// This is a view-routing adapter — it does NOT authorize server actions.
// The backend (RLS + protected RPCs) is the sole authority.
//
// For permission-based checks, use capabilityAdapter.js.
// For role identity checks, use roleIdentity.js.
// For role display labels, use roleLabels.js.
//
// Extracted from roles.js on 2026-07-28.

/**
 * Maps canonical backend roles to legacy UI role labels used by routes and components.
 * @param {string} role
 * @returns {string | null}
 */
const mapCanonicalToUiRole = (role) => {
  if (!role) return null;
  if (role === 'platform_owner' || role === 'platform_admin' || role === 'institute_owner') return 'super_admin';
  if (role === 'implementation_officer' || role === 'tenant_admin' || role === 'customer_success_manager' || role === 'account_manager') return 'admin';
  return role;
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
 * @param {string | { tenant_role?: string, platform_role?: string, active_tenant_id?: string, platform_roles?: Array<{role?: string, is_active?: boolean}>, tenant_roles?: Array<{tenant_id?: string, role?: string, is_default?: boolean, is_active?: boolean}> } | null | undefined} appContextOrRole
 * @returns {string|null}
 */
export const getEffectiveRole = (appContextOrRole, activeTenantId = null) => {
  let role = null;
  if (typeof appContextOrRole === 'string') {
    role = appContextOrRole;
  } else if (appContextOrRole && typeof appContextOrRole === 'object' && !Array.isArray(appContextOrRole)) {
    role = getEffectivePlatformRole(appContextOrRole) || getEffectiveTenantRole(appContextOrRole, activeTenantId || appContextOrRole?.active_tenant_id);
    // Fallback for legacy effective-role objects
    if (!role) {
      role = appContextOrRole.platform_role || appContextOrRole.tenant_role || null;
    }
  }
  return mapCanonicalToUiRole(role);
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
    const effective = getEffectiveRole(role) || role.tenant_role || role.persona || role.role;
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
    case 'customer_success_manager':
    case 'account_manager':
    case 'tenant_admin':
    case 'admin':
      return '/admin-dashboard';
    case 'placement_officer':
      return '/placement-dashboard';
    case 'employer':
      return '/employer-dashboard';
    case 'student':
      return '/student-dashboard';
    case 'alumni':
    default:
      return '/alumni-dashboard';
  }
};
