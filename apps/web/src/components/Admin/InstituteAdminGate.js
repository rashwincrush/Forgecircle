import React from 'react';
import PropTypes from 'prop-types';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { isInstituteAdminOrOwner } from '../../utils/roleIdentity';

/**
 * InstituteAdminGate protects institute-level settings routes (e.g. /admin/settings,
 * /admin/email-templates). Only institute_admin and institute_owner roles pass.
 * Coordinators (admin role) are redirected — they do not see or access settings.
 *
 * This is a stricter gate than AdminGate. Use AdminGate for general admin console
 * routes that coordinators should access (users, moderation, analytics, etc.).
 * Use InstituteAdminGate for routes that only the institute admin/owner should access.
 */
export default function InstituteAdminGate({ children }) {
  const { loading, getUserRole } = useAuth();
  if (loading) return <div className="p-6" role="status" aria-live="polite">Loading…</div>;
  if (isInstituteAdminOrOwner(getUserRole())) return children;
  return <Navigate to="/" replace />;
}

InstituteAdminGate.propTypes = {
  children: PropTypes.node,
};
