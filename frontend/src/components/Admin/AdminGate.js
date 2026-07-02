import React from 'react';
import PropTypes from 'prop-types';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';

/**
 * AdminGate protects the general admin console routes (e.g. /admin/users, /admin/settings).
 * It intentionally does NOT include placement_officer. Placement-only surfaces are routed
 * via ProtectedRoute with specific permissions and FeatureGate, not this AdminGate.
 */
export default function AdminGate({ children }) {
  const { loading, getUserRole } = useAuth();
  if (loading) return <div className="p-6">Loading…</div>;
  const role = getUserRole?.() || 'alumni';
  if (role === 'admin' || role === 'super_admin') return children;
  return <Navigate to="/" replace />;
}

AdminGate.propTypes = {
  children: PropTypes.node,
};
