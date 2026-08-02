import React from 'react';
import { Routes, Route, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { can } from '../lib/permissions';
import GroupsList from '../components/Groups/GroupsList';
import CreateGroup from '../components/Groups/CreateGroup';
import GroupDetail from '../components/Groups/GroupDetail';
import CampaignDetail from '../components/Campaigns/CampaignDetail';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';

const GroupsPage = () => {
  const { user, hasPermission, userRole } = useAuth();

  // Check if user has permission to access groups
  const hasGroupAccess = hasPermission('access:groups');

  // Gate create-permissions to alumni/admin/platform_owner as per new rules
  const canCreate = can('groups:create', userRole);

  return (
    <Routes>
      <Route
        path="/"
        element={hasGroupAccess ? <ErrorBoundary><GroupsList /></ErrorBoundary> : <Navigate to="/dashboard" replace />}
      />
      <Route
        path="new"
        element={
          user && hasGroupAccess && canCreate ? (
            <ErrorBoundary><CreateGroup /></ErrorBoundary>
          ) : (
            <Navigate
              to={user ? "/groups" : "/login"}
              replace
              state={{ from: window.location.pathname }}
            />
          )
        }
      />
      <Route
        path=":id"
        element={
          user ? (
            <ErrorBoundary><GroupDetail /></ErrorBoundary>
          ) : (
            <Navigate to="/login" replace state={{ from: window.location.pathname }} />
          )
        }
      />
      <Route
        path=":groupId/campaigns/:campaignId"
        element={
          user ? (
            <ErrorBoundary><CampaignDetail /></ErrorBoundary>
          ) : (
            <Navigate to="/login" replace state={{ from: window.location.pathname }} />
          )
        }
      />
    </Routes>
  );
};

export default GroupsPage;
