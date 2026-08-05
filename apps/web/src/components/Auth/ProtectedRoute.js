import React, { useEffect, useRef, useState } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import { useViewAsRole } from '../../contexts/ViewAsRoleContext';
import { PREVIEW_MOCK_PERMISSIONS } from '../../utils/authUtils';
import { supabase } from '../../utils/supabase';

// SSOT: route access is controlled by canonical permissions from get_app_context().
// Only requiredPermission (a canonical permission key or legacy capability string mapped by
// roles.js hasPermission) is a production access gate. Backend RLS + protected RPCs remain
// the sole security authority.
const ProtectedRoute = ({
  children,
  requiredPermission,
  requiredAnyPermission,
  requireVerifiedEmail = true,
  skipApprovalCheck = false,
  skipOnboardingCheck = false,
}) => {
  const { isAuthenticated, hasPermission, hasAnyPermission, loading, userRole, session, profile, isApproved, isRejected } = useAuth();
  const { isPreviewMode, effectiveRole: previewRole } = useViewAsRole();
  const location = useLocation();

  // In preview mode, override role and permissions for UI rendering decisions only.
  // Backend RLS still enforces the admin's real permissions.
  // PREVIEW_MOCK_PERMISSIONS is used here only for the UI preview; it is never a
  // production access-control authority.
  const effectiveRole = isPreviewMode ? previewRole : userRole;
  const effectiveHasPermission = isPreviewMode
    ? (perm) => {
        if (!perm) return true;
        const previewPerms = PREVIEW_MOCK_PERMISSIONS[previewRole] || [];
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

  // G17 fix: MFA enforcement for privileged platform roles.
  // Platform-level users (PO, PA, IO, CSM, AM) must have MFA enrolled (aal2).
  // In preview mode, skip MFA check (admin is previewing, not actually unauthenticated).
  // Reverse-audit fix: AAL must be checked via supabase.auth.mfa.getAuthenticatorAssuranceLevel()
  // (async API), NOT from session.user.aal (unreliable — not always present on session object).
  // Hooks must be called unconditionally (before any early returns) to satisfy rules-of-hooks.
  const privilegedPlatformPermissions = [
    'platform.tenants.manage',
    'platform.tenants.manage.io',
    'platform.tenants.manage.csm',
    'platform.tenants.manage.am',
    'platform.roleplay.swap',
  ];
  const previewPermsForMfa = isPreviewMode ? (PREVIEW_MOCK_PERMISSIONS[previewRole] || []) : [];
  const isPrivilegedPlatformUser = isPreviewMode
    ? privilegedPlatformPermissions.some((p) => previewPermsForMfa.includes(p) || previewPermsForMfa.includes('access:all'))
    : privilegedPlatformPermissions.some((p) => hasAnyPermission([p]));

  const [mfaChecked, setMfaChecked] = useState(false);
  const [mfaEnrolled, setMfaEnrolled] = useState(false);

  useEffect(() => {
    if (!isPrivilegedPlatformUser || isPreviewMode || loading || !isAuthenticated) {
      setMfaChecked(true);
      setMfaEnrolled(true);
      return;
    }
    let cancelled = false;
    async function checkMfa() {
      try {
        const { data, error: mfaError } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
        if (cancelled) return;
        if (mfaError) {
          setMfaEnrolled(false); // Fail closed
        } else {
          setMfaEnrolled(data?.currentLevel === 'aal2');
        }
        setMfaChecked(true);
      } catch {
        if (cancelled) return;
        setMfaEnrolled(false); // Fail closed
        setMfaChecked(true);
      }
    }
    checkMfa();
    return () => { cancelled = true; };
  }, [isPrivilegedPlatformUser, isPreviewMode, loading, isAuthenticated]);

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
  // In preview mode it is derived from PREVIEW_MOCK_PERMISSIONS (dev-only UI preview;
  // backend RLS still enforces the admin's real permissions).
  const adminLikePermissions = [
    'admin.console.access',
    'platform.tenants.manage',
    'platform.tenants.manage.io',
    'platform.tenants.manage.csm',
    'platform.tenants.manage.am',
    'tenant.members.assign_admin',
    'tenant.owner.assign',
  ];
  const previewPerms = isPreviewMode ? (PREVIEW_MOCK_PERMISSIONS[previewRole] || []) : [];
  const isAdminLikeUser = isPreviewMode
    ? adminLikePermissions.some((p) => previewPerms.includes(p) || previewPerms.includes('access:all'))
    : adminLikePermissions.some((p) => hasAnyPermission([p]));

  // MFA enforcement redirect (hooks are above; this is just the render-time check).
  // Only for privileged platform users outside preview mode, after the async MFA check completes.
  if (!isPreviewMode && isPrivilegedPlatformUser && mfaChecked && !mfaEnrolled) {
    return <Navigate to="/security/mfa-required" state={{ from: location.pathname }} replace />;
  }

  // While MFA check is in progress for privileged users, show loading state.
  if (!isPreviewMode && isPrivilegedPlatformUser && !mfaChecked) {
    return (
      <div className="min-h-screen bg-white flex items-center justify-center">
        <div className="text-center">
          <div className="w-16 h-16 bg-[var(--fc-primary)] rounded-lg flex items-center justify-center shadow-lg mb-4 mx-auto animate-pulse">
            <span className="text-white font-bold text-xl">A</span>
          </div>
          <div className="text-gray-600 text-lg mb-2">Verifying security...</div>
        </div>
      </div>
    );
  }

  // Canonical permission gate.
  if (requiredPermission && !effectiveHasPermission(requiredPermission)) {
    queueMicrotask(() => permissionMismatchToast(requiredPermission));
    return <Navigate to="/access-denied" state={{ from: location.pathname, requiredPermission }} replace />;
  }

  // Any-of permission gate (user must have at least one of the listed permissions).
  if (requiredAnyPermission && Array.isArray(requiredAnyPermission) && requiredAnyPermission.length > 0) {
    const effectiveHasAny = isPreviewMode
      ? (perm) => {
          const previewPerms = PREVIEW_MOCK_PERMISSIONS[previewRole] || [];
          return previewPerms.includes('access:all') || requiredAnyPermission.some((p) => previewPerms.includes(p));
        }
      : () => hasAnyPermission(requiredAnyPermission);
    if (!effectiveHasAny()) {
      queueMicrotask(() => permissionMismatchToast(requiredAnyPermission.join(' OR ')));
      return <Navigate to="/access-denied" state={{ from: location.pathname, requiredPermission: requiredAnyPermission.join(' OR ') }} replace />;
    }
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
      effectiveRole === 'placement_officer' ? hasBasicProfile :
      alumniComplete;

    // User is considered onboarded if ANY of: durable marker, DB flag, role-aware check, or skip
    if (!completedAt && !dbFlag && !skipped && !roleAwareComplete) {
      return <Navigate to="/onboarding" state={{ from: location.pathname }} replace />;
    }
  }

  return children;
};

export default ProtectedRoute;
