import React from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useApproval } from '../../hooks/useApproval';

// DEPRECATED: This component is deprecated in favor of ProtectedRoute
// ProtectedRoute now handles approval and onboarding checks directly
// using skipApprovalCheck and skipOnboardingCheck props
// This file is kept for backward compatibility but should not be used in new code

export default function RequireCompleteProfile({ children, enforceApproval = true }) {
  const { user, loading: authLoading } = useAuth();
  const location = useLocation();
  const { loading: approvalLoading, isPending, isRejected, isFullyApproved } = useApproval();

  // Log deprecation warning in development
  if (process.env.NODE_ENV === 'development') {
    console.warn('RequireCompleteProfile is deprecated. Use ProtectedRoute with skipApprovalCheck and skipOnboardingCheck props instead.');
  }

  const loading = authLoading || approvalLoading;

  if (loading) return null; // let app-level spinner render
  if (!user) return <Navigate to="/login" replace state={{ from: location }} />;

  // If approval enforcement is disabled, allow access
  if (!enforceApproval) return children;

  // Check rejection first - redirect to rejection page
  if (isRejected) {
    return <Navigate to="/rejection" replace />;
  }

  // Check pending approval - redirect to pending page
  if (isPending) {
    return <Navigate to="/approval-pending" replace />;
  }

  // Check if profile is fully approved and complete
  if (!isFullyApproved) {
    // Redirect to onboarding if not complete
    return (
      <Navigate
        to="/onboarding"
        replace
        state={{ from: location.pathname, message: 'Please complete your profile to continue.' }}
      />
    );
  }

  return children;
}
