import React from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { isEmployer } from '../../utils/roleIdentity';

/**
 * Wraps a route element. If the current user is an employer, renders
 * a restricted-notice with the given feature/redirect props.
 * Otherwise renders children unchanged.
 *
 * Replaces hardcoded `getUserRole() === 'employer'` checks in App.js
 * with a reusable, single-source-of-truth wrapper.
 */
const EmployerRestrictedRoute = ({ feature, redirectTo, redirectLabel, children }) => {
  const { getUserRole } = useAuth();
  const navigate = useNavigate();

  if (isEmployer(getUserRole())) {
    return (
      <div className="min-h-[60vh] flex flex-col items-center justify-center bg-[#F8FAFC] p-6">
        <div className="max-w-md w-full px-6 py-8 bg-white shadow-md rounded-lg text-center">
          <h2 className="text-2xl font-bold text-gray-900">{feature} Not Available</h2>
          <p className="mt-2 text-gray-600">
            This feature is not available for employer accounts. Explore the areas of the platform designed for your role.
          </p>
          <button
            onClick={() => navigate(redirectTo, { replace: true })}
            className="mt-6 inline-flex justify-center items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-[#0D9488] hover:bg-[#0F8B7F] focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-[#0D9488]"
          >
            {redirectLabel}
          </button>
        </div>
      </div>
    );
  }

  return children;
};

export default EmployerRestrictedRoute;
