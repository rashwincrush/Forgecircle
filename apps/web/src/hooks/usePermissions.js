import { useAuth } from '../contexts/AuthContext';

/**
 * usePermissions — focused selector hook for authorization/permission checks.
 *
 * This is the preferred hook for any component that only needs permission
 * information (rather than the full auth context). It is a thin wrapper over
 * `useAuth()` that picks just the permission-related fields, so consumers can
 * migrate gradually without depending on the oversized AuthContext surface.
 *
 * Returned shape:
 *   permissions        — string[] of canonical permissions (from get_my_permissions())
 *   hasPermission      — (perm: string) => boolean
 *   hasAnyPermission   — (perms: string[]) => boolean
 *   hasAllPermissions  — (perms: string[]) => boolean
 *   isAdmin            — boolean (true if user holds an admin-level permission)
 *   isSuperAdmin       — boolean (true if user holds platform super-admin permissions)
 *   isPlacementStaff   — boolean (true if user holds placement-staff permissions)
 *   isAdminLike        — boolean (UX convenience flag for admin-like bypasses)
 *
 * Note: `isSuperAdmin` and `isPlacementStaff` are exposed as functions on the
 * underlying AuthContext; this hook invokes them so consumers receive stable
 * boolean values. Backend RLS remains the authoritative access control.
 *
 * @returns {{
 *   permissions: string[],
 *   hasPermission: (perm: string) => boolean,
 *   hasAnyPermission: (perms: string[]) => boolean,
 *   hasAllPermissions: (perms: string[]) => boolean,
 *   isAdmin: boolean,
 *   isSuperAdmin: boolean,
 *   isPlacementStaff: boolean,
 *   isAdminLike: boolean,
 * }}
 */
export function usePermissions() {
  const {
    permissions,
    hasPermission,
    hasAnyPermission,
    hasAllPermissions,
    isAdmin,
    isSuperAdmin,
    isPlacementStaff,
    isAdminLike,
  } = useAuth();

  // AuthContext exposes isSuperAdmin/isPlacementStaff as callable functions
  // (isSuperAdminFn / isPlacementStaffFn). Invoke them here so consumers of
  // usePermissions receive plain booleans as documented.
  return {
    permissions,
    hasPermission,
    hasAnyPermission,
    hasAllPermissions,
    isAdmin,
    isSuperAdmin: typeof isSuperAdmin === 'function' ? isSuperAdmin() : !!isSuperAdmin,
    isPlacementStaff:
      typeof isPlacementStaff === 'function' ? isPlacementStaff() : !!isPlacementStaff,
    isAdminLike,
  };
}

export default usePermissions;
