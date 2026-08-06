// roleRouting.js — Role-based UI routing functions
//
// Maps canonical backend roles to dashboard routes.
// This is a view-routing adapter — it does NOT authorize server actions.
// The backend (RLS + protected RPCs) is the sole authority.
//
// For permission-based checks, use capabilityAdapter.js.
// For role identity checks, use roleIdentity.js.
// For role display labels, use roleLabels.js.
//
// Extracted from roles.js on 2026-07-28.
// Updated 2026-08-02: Removed mapCanonicalToUiRole collapsing (12→5).
// Each canonical role now routes as itself — no more identity confusion.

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
 * Returns the single effective role for routing and UI display.
 * Platform roles take precedence over tenant roles.
 *
 * NOTE: As of 2026-08-02, this returns the CANONICAL role directly —
 * no more collapsing 12 roles into 5 UI aliases. Each role is its own identity.
 * `platform_owner` is no longer returned; `platform_owner`, `platform_admin`,
 * and `institute_owner` each route as themselves.
 *
 * @param {string | { tenant_role?: string, platform_role?: string, active_tenant_id?: string, platform_roles?: Array<{role?: string, is_active?: boolean}>, tenant_roles?: Array<{tenant_id?: string, role?: string, is_default?: boolean, is_active?: boolean}> } | null | undefined} appContextOrRole
 * @returns {string|null}
 */
export const getEffectiveRole = (appContextOrRole, activeTenantId = null) => {
  if (!appContextOrRole) return null;
  if (typeof appContextOrRole === 'string') {
    // Backward compat: old JWT tokens may still have 'tenant_admin'
    return appContextOrRole === 'tenant_admin' ? 'institute_admin' : appContextOrRole;
  }
  if (typeof appContextOrRole === 'object' && !Array.isArray(appContextOrRole)) {
    let role = getEffectivePlatformRole(appContextOrRole) || getEffectiveTenantRole(appContextOrRole, activeTenantId || appContextOrRole?.active_tenant_id);
    // Fallback for legacy effective-role objects
    if (!role) {
      role = appContextOrRole.platform_role || appContextOrRole.tenant_role || null;
    }
    // Backward compat: map old role name
    return role === 'tenant_admin' ? 'institute_admin' : role;
  }
  return null;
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

  // Canonical role → dashboard mapping
  // RC-3 fix (2026-08-02): Moved institute_owner from /super-admin-dashboard to
  // /admin-dashboard. institute_owner is a TENANT role (priority 70, layer 'tenant')
  // and should land on the tenant admin dashboard, not the platform owner dashboard.
  switch (role) {
    case 'platform_owner':
    case 'platform_admin':
      return '/platform';
    case 'implementation_officer':
      return '/implementation';
    case 'customer_success_manager':
      return '/customer-success';
    case 'account_manager':
      return '/account-management';
    case 'institute_owner':
    case 'institute_admin':
    case 'admin':
      return '/admin-dashboard';
    case 'platform_support':
      return '/support/tickets';
    case 'placement_officer':
      return '/placement-dashboard';
    case 'employer':
      return '/employer-dashboard';
    case 'student':
      return '/student-dashboard';
    case 'alumni':
      return '/alumni-dashboard';
    default:
      // F-T1-03 fix: Warn on unknown roles instead of silently routing to alumni dashboard.
      // This catches misconfiguration when a new role is added to the backend without updating this switch.
      if (typeof console !== 'undefined' && console.warn) {
        console.warn(`[roleRouting] Unknown role "${role}" — defaulting to /alumni-dashboard. Add this role to getRoleHomePath().`);
      }
      return '/alumni-dashboard';
  }
};
