import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import EmployerRestrictedRoute from '../components/Auth/EmployerRestrictedRoute';
import RequireGroupAdmin from './RequireGroupAdmin';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// Groups feature components
const GroupsPage = lazy(() => import('../pages/GroupsPage'));
const GroupManage = lazy(() => import('../pages/GroupManage'));

/**
 * GroupsRoutes — community groups browsing and management routes.
 */
export default function GroupsRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {isEnabled('groups_enabled') && (
        <>
          <Route path="/groups" element={<Navigate to="/groups/all" replace />} />
          <Route
            path="/groups/*"
            element={
              <ProtectedRoute requiredPermission="access:groups">
                <ErrorBoundary><GroupsPage /></ErrorBoundary>
              </ProtectedRoute>
            }
          />
          <Route
            path="/groups/:id/manage"
            element={
              <EmployerRestrictedRoute feature="Groups" redirectTo="/events" redirectLabel="Go to Events">
                <ProtectedRoute requiredPermission="access:groups">
                  <RequireGroupAdmin>
                    <ErrorBoundary><GroupManage /></ErrorBoundary>
                  </RequireGroupAdmin>
                </ProtectedRoute>
              </EmployerRestrictedRoute>
            }
          />
        </>
      )}
      {!isEnabled('groups_enabled') && (
        <Route path="/groups/*" element={<FeatureUnavailable />} />
      )}
    </>
  );
}
