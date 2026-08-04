import React from 'react';
import PropTypes from 'prop-types';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';

/**
 * AdminGate protects the general admin console routes (e.g. /admin/users, /admin/settings).
 * It intentionally does NOT include placement_officer. Placement-only surfaces are routed
 * via ProtectedRoute with specific permissions and FeatureGate, not this AdminGate.
 *
 * P1 fix: Uses canonical usePermissions() hook instead of legacy isAdmin from AuthContext.
 */
export default function AdminGate({ children }) {
  const { loading } = useAuth();
  const { isAdminLike } = usePermissions();
  if (loading) return <div className="p-6" role="status" aria-live="polite">Loading…</div>;
  if (isAdminLike) return children;
  return <Navigate to="/" replace />;
}

AdminGate.propTypes = {
  children: PropTypes.node,
};
