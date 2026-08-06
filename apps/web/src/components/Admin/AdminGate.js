import React from 'react';
import PropTypes from 'prop-types';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { canAccessAdminConsole } from '../../utils/capabilityAdapter';

/**
 * AdminGate protects the general admin console routes (e.g. /admin/users, /admin/settings).
 * It intentionally does NOT include placement_officer. Placement-only surfaces are routed
 * via ProtectedRoute with specific permissions and FeatureGate, not this AdminGate.
 *
 * F-T2-02 fix: Uses canAccessAdminConsole() (narrow: admin.console.access + tenant.members.manage)
 * instead of the broad isAdminLike flag which includes placement_drives.manage and
 * placement_reports.view. The broad flag is still used by AuthContext for UX bypasses
 * (approval/onboarding), but AdminGate is an access-control gate and must be narrow.
 */
export default function AdminGate({ children }) {
  const { loading, permissions } = useAuth();
  if (loading) return <div className="p-6" role="status" aria-live="polite">Loading…</div>;
  if (canAccessAdminConsole(permissions)) return children;
  return <Navigate to="/" replace />;
}

AdminGate.propTypes = {
  children: PropTypes.node,
};
