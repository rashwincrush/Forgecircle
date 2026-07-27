import React, { useEffect, useRef } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import { useViewAsRole } from '../../contexts/ViewAsRoleContext';
import { DEV_MOCK_PERMISSIONS } from '../../utils/authUtils';

// SSOT: route access is controlled by canonical permissions from get_app_context().
// Legacy role-based props (allowRoles, requireAdmin, isSuperAdminOnly) are no longer used.
// Only requiredPermission (a canonical permission key or legacy capability string mapped by
// roles.js hasPermission) is a production access gate. Backend RLS + protected RPCs remain
// the sole security authority.
const ProtectedRoute = ({
  children,
  requiredPermission,
  isSuperAdminOnly,
  requireAdmin = false,
  requireVerifiedEmail = true,
  skipApprovalCheck = false,
  skipOnboardingCheck = false,
}) => {
  const { isAuthenticated, hasPermission, hasAnyPermission, loading, userRole, session, profile, isApproved, isRejected } = useAuth();
  const { isPreviewMode, effectiveRole: previewRole } = useViewAsRole();
  const location = useLocation();

  // In preview mode, override role and permissions for UI rendering decisions only.
  // Backend RLS still enforces the admin's real permissions.
  // DEV_MOCK_PERMISSIONS is used here only for the UI preview; it is never a
  // production access-control authority.
  const effectiveRole = isPreviewMode ? previewRole : userRole;
  const effectiveHasPermission = isPreviewMode
    ? (perm) => {
        if (!perm) return true;
        const previewPerms = DEV_MOCK_PERMISSIONS[previewRole] || [];
        return previewPerms.includes('access:all') || previewPerms.includes(perm);
      }
    : hasPermission;

  // P13: Show toast for role-mismatch redirects in a useEffect (not during render)
  // to avoid "Cannot update a component while rendering a different component" warning.
  const toastShownRef = useRef(false);
  useEffect(() => {
    toastShownRef.current = false;
  }, [location.pathname]);
  const permissionMismatchToast = (requiredPerm) => {
    if (toastShownRef.current) return;
    toastShownRef.current = true;
    toast.error(
      `This page requires permission: ${requiredPerm}.`,
      { duration: 5000, position: 'top-center' }
    );
  };

  if (loading) {
    return (
      <div className="min-h-screen bg-white flex items-center justify-center">
        <div className="text-center">
          <div className="w-16 h-16 bg-[var(--fc-primary)] rounded-lg flex items-center justify-center shadow-lg mb-4 mx-auto animate-pulse">
            <span className="text-white font-bold text-xl">A</span>
          </div>
          <div className="text-gray-600 text-lg mb-2">Loading...</div>
        </div>
      </div>
    );
  }

  if (!isAuthenticated) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }

  if (requireVerifiedEmail) {
    const verified = !!session?.user?.email_confirmed_at;
    if (!verified) {
      return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
    }
  }

  // SSOT: admin-like status is derived from canonical permissions in production.
  // In preview mode it is derived from DEV_MOCK_PERMISSIONS (dev-only UI preview;
  // backend RLS still enforces the admin's real permissions).
  const adminLikePermissions = [
    'admin.console.access',
    'platform.tenants.manage',
    'tenant.members.assign_admin',
    'tenant.owner.assign',
  ];
  const previewPerms = isPreviewMode ? (DEV_MOCK_PERMISSIONS[previewRole] || []) : [];
  const isAdminLikeUser = isPreviewMode
    ? adminLikePermissions.some((p) => previewPerms.includes(p) || previewPerms.includes('access:all'))
    : adminLikePermissions.some((p) => hasAnyPermission([p]));

  // SSOT: super-admin-only routes require a platform-level management permission.
  // In preview mode, check DEV_MOCK_PERMISSIONS for the same platform permissions.
  if (isSuperAdminOnly) {
    const superAdminPermissions = ['platform.tenants.manage', 'platform.users.invite'];
    const isSuperAdminUser = isPreviewMode
      ? superAdminPermissions.some((p) => previewPerms.includes(p)) || previewPerms.includes('access:all')
      : hasAnyPermission(superAdminPermissions);
    if (!isSuperAdminUser) {
      queueMicrotask(() => permissionMismatchToast('super-admin'));
      return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
    }
  }

  // Backward compatibility: requireAdmin is translated to a canonical admin-console permission.
  if (requireAdmin && !isAdminLikeUser) {
    return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
  }

  // Canonical permission gate.
  if (requiredPermission && !effectiveHasPermission(requiredPermission)) {
    queueMicrotask(() => permissionMismatchToast(requiredPermission));
    return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
  }

  // Approval check: redirect to approval-pending if not approved.
  // Admin-like users (by canonical permission) bypass approval checks.
  // In preview mode, skip approval/onboarding checks (admin is previewing, not actually unapproved).
  if (!isPreviewMode && !skipApprovalCheck && !isAdminLikeUser) {
    if (isRejected) {
      return <Navigate to="/rejection" state={{ from: location.pathname }} replace />;
    }
    if (!isApproved) {
      return <Navigate to="/approval-pending" state={{ from: location.pathname }} replace />;
    }
  }

  // Onboarding check: redirect to onboarding if profile not complete.
  // Admin-like users bypass onboarding checks.
  // In preview mode, skip onboarding checks.
  if (!isPreviewMode && !skipOnboardingCheck && !isAdminLikeUser) {
    const dbFlag = profile?.is_profile_complete;
    const skipped = profile?.onboarding_skipped;
    const completedAt = profile?.onboarding_completed_at; // durable completion marker

    // Role-aware client-side completion proxy
    const hasBasicProfile = profile?.first_name && profile?.last_name;
    const employerComplete = hasBasicProfile && profile?.company_name;
    const studentComplete = hasBasicProfile && profile?.expected_graduation_year;
    const alumniComplete = hasBasicProfile && profile?.graduation_year && profile?.degree_program;

    const roleAwareComplete =
      effectiveRole === 'employer' ? employerComplete :
      effectiveRole === 'student' ? studentComplete :
      alumniComplete;

    // User is considered onboarded if ANY of: durable marker, DB flag, role-aware check, or skip
    if (!completedAt && !dbFlag && !skipped && !roleAwareComplete) {
      return <Navigate to="/onboarding" state={{ from: location.pathname }} replace />;
    }
  }

  return children;
};

export default ProtectedRoute;
