import React, { lazy } from 'react';
import { Route } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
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
        <Route path="/messages" element={<ProtectedRoute requiredPermission="messaging.send"><ErrorBoundary><Messages /></ErrorBoundary></ProtectedRoute>} />
      )}
      {!isEnabled('messaging_enabled') && (
        <Route path="/messages" element={<FeatureUnavailable />} />
      )}
    </>
  );
}
