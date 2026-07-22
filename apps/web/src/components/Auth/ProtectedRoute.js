import React, { useEffect, useRef } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import { useViewAsRole } from '../../contexts/ViewAsRoleContext';
import { isAdminLike, getRoleHomePath } from '../../utils/roles';
import { BASE_PERMISSIONS } from '../../contexts/AuthContext';

// Backward compatible props: supports requiredPermission, isSuperAdminOnly
// New props: requireAdmin (boolean), allowRoles (array of role strings)
const ProtectedRoute = ({ children, requiredPermission, isSuperAdminOnly, requireAdmin = false, allowRoles, requireVerifiedEmail = true, skipApprovalCheck = false, skipOnboardingCheck = false }) => {
  const { isAuthenticated, hasPermission, loading, userRole, session, profile } = useAuth();
  const { isPreviewMode, effectiveRole: previewRole } = useViewAsRole();
  const location = useLocation();

  // In preview mode, override role and permissions for rendering decisions
  // Backend RLS still enforces the admin's real permissions — this is UI-only
  const effectiveRole = isPreviewMode ? previewRole : userRole;
  const effectiveHasPermission = isPreviewMode
    ? (perm) => {
        if (!perm) return true;
        const basePerms = BASE_PERMISSIONS[previewRole] || [];
        return basePerms.includes('access:all') || basePerms.includes(perm);
      }
    : hasPermission;

  // P13: Show toast for role-mismatch redirects in a useEffect (not during render)
  // to avoid "Cannot update a component while rendering a different component" warning.
  const toastShownRef = useRef(false);
  useEffect(() => {
    toastShownRef.current = false;
  }, [location.pathname]);
  const roleMismatchToast = (allowedLabel, roleLabel) => {
    if (toastShownRef.current) return;
    toastShownRef.current = true;
    toast.error(
      `This page requires role: ${allowedLabel}. Your role (${roleLabel}) does not have access.`,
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

  // New gating: enum-based role checks
  if (requireAdmin && !isAdminLike(effectiveRole)) {
    return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
  }

  if (allowRoles && Array.isArray(allowRoles) && allowRoles.length > 0) {
    const normalizedRole = effectiveRole?.toLowerCase() || '';
    const allowed = allowRoles.some(r => r.toLowerCase() === normalizedRole);
    if (!allowed) {
      // P13: Show toast explaining why the user was redirected (deferred to useEffect)
      const roleLabel = normalizedRole || 'unknown';
      const allowedLabel = allowRoles.join(', ');
      // Schedule toast after render to avoid setState-during-render warning
      queueMicrotask(() => roleMismatchToast(allowedLabel, roleLabel));
      // Redirect to role-specific home instead of access-denied for better UX
      return <Navigate to={getRoleHomePath(effectiveRole)} state={{ from: location.pathname }} replace />;
    }
  }

  // Backward compatibility: permission and super admin flags
  // In preview mode, super_admin-only routes are blocked (can't preview as super_admin accessing super_admin tools)
  if ((requiredPermission && !effectiveHasPermission(requiredPermission)) ||
      (isSuperAdminOnly && effectiveRole !== 'super_admin')) {
    // Redirect to the dedicated 'access-denied' page
    return <Navigate to="/access-denied" state={{ from: location.pathname }} replace />;
  }

  // Approval check: redirect to approval-pending if not approved
  // Admin, super_admin, and placement_officer bypass approval checks
  // In preview mode, skip approval/onboarding checks (admin is previewing, not actually unapproved)
  const isAdminLikeUser = isAdminLike(effectiveRole);
  if (!isPreviewMode && !skipApprovalCheck && !isAdminLikeUser) {
    if (profile?.approval_status === 'pending') {
      return <Navigate to="/approval-pending" state={{ from: location.pathname }} replace />;
    }
    if (profile?.approval_status === 'rejected') {
      return <Navigate to="/rejection" state={{ from: location.pathname }} replace />;
    }
  }

  // 2FA enforcement: admin/super_admin must have 2FA enabled
  // Skip in preview mode (admin is previewing another role)
  // Skip for /security and /enable-2fa routes to avoid redirect loops
  if (!isPreviewMode && isAdminLikeUser && !location.pathname.startsWith('/security') && !location.pathname.startsWith('/enable-2fa')) {
    const has2FA = profile?.two_factor_enabled || profile?.user_2fa_settings?.is_enabled;
    if (!has2FA) {
      return <Navigate to="/security?required=2fa" state={{ from: location.pathname }} replace />;
    }
  }

  // Onboarding check: redirect to onboarding if profile not complete
  // Admin, super_admin, and placement_officer bypass onboarding checks
  // In preview mode, skip onboarding checks
  //
  // NOTE: is_profile_complete is a GENERATED DB column with a role-aware formula:
  //   alumni: email + first_name + last_name + graduation_year + degree_program
  //   student: email + first_name + last_name + expected_graduation_year + degree_program
  //   employer: email + first_name + last_name + company_name
  //   admin/super_admin/placement_officer: email + first_name + last_name
  // The client-side role-aware check below is a secondary safety net.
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
