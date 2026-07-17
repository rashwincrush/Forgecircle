import React, { lazy } from 'react';
import { Route } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { FeatureUnavailable } from '../components/shared';

// Messaging feature components
const Messages = lazy(() => import('../components/Messages/Messages'));

/**
 * MessagingRoutes — direct messaging route.
 */
export default function MessagingRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {isEnabled('messaging_enabled') && (
        <Route path="/messages" element={<ProtectedRoute allowRoles={['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer']} requiredPermission="message:users"><Messages /></ProtectedRoute>} />
      )}
      {!isEnabled('messaging_enabled') && (
        <Route path="/messages" element={<FeatureUnavailable />} />
      )}
    </>
  );
}
