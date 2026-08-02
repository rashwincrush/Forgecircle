import React from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { isEmployer } from '../../utils/roleIdentity';

/**
 * Wraps a route element. If the current user is an employer, auto-redirects
 * to the given redirectTo path. Otherwise renders children unchanged.
 *
 * Replaces hardcoded `getUserRole() === 'employer'` checks in App.js
 * with a reusable, single-source-of-truth wrapper.
 */
const EmployerRestrictedRoute = ({ feature, redirectTo, redirectLabel, children }) => {
  const { getUserRole } = useAuth();

  if (isEmployer(getUserRole())) {
    return <Navigate to={redirectTo} replace />;
  }

  return children;
};

export default EmployerRestrictedRoute;
