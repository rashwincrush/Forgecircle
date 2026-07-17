import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import EmployerRestrictedRoute from '../components/Auth/EmployerRestrictedRoute';
import RequireGroupAdmin from './RequireGroupAdmin';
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
              <ProtectedRoute allowRoles={['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer']} requiredPermission="access:groups">
                <GroupsPage />
              </ProtectedRoute>
            }
          />
          <Route
            path="/groups/:id/manage"
            element={
              <EmployerRestrictedRoute feature="Groups" redirectTo="/events" redirectLabel="Go to Events">
                <ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:groups">
                  <RequireGroupAdmin>
                    <GroupManage />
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
