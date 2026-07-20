import React, { lazy } from 'react';
import { Route, Navigate, useParams } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// Events feature components
const EventsPage = lazy(() => import('../pages/EventsPage'));
const CreateEvent = lazy(() => import('../components/Events/CreateEvent'));
const MyRegistrationsList = lazy(() => import('../components/Events/MyRegistrationsList'));
const EmployerHostedEvents = lazy(() => import('../components/Events/EmployerHostedEvents'));
const EventModerationPanel = lazy(() => import('../components/Events/EventModerationPanel'));

// FC-UI-08: Redirect legacy event sub-routes to the tabbed event workspace
// Preserves direct URLs: /events/:id/feedback → /events/:id?tab=feedback
const EventTabRedirect = ({ tab }) => {
  const { id } = useParams();
  return <Navigate to={`/events/${id}?tab=${tab}`} replace />;
};

// FC-UI-08: Consolidate edit path — /events/edit/:id → /events/:id/edit
const EventEditRedirect = () => {
  const { id } = useParams();
  return <Navigate to={`/events/${id}/edit`} replace />;
};

/**
 * EventsRoutes — event browsing, creation, registration, and moderation routes.
 */
export default function EventsRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {isEnabled('events_enabled') && (
        <>
          <Route path="/events/my-registrations" element={<ProtectedRoute requiredPermission="access:events"><MyRegistrationsList /></ProtectedRoute>} />
          {/* Employer: hosted events management */}
          <Route path="/events/hosted" element={<ProtectedRoute allowRoles={['employer']} requiredPermission="access:events"><ErrorBoundary><EmployerHostedEvents /></ErrorBoundary></ProtectedRoute>} />
          {/* FC-UI-08: Consolidate edit path — /events/edit/:id → /events/:id/edit (handled by EventsPage) */}
          <Route path="/events/edit/:id" element={<EventEditRedirect />} />
          <Route path="/events/create" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="events:create"><CreateEvent /></ProtectedRoute>} />
          <Route path="/events/new" element={<Navigate to="/events/create" replace />} />
          {/* FC-UI-08: Legacy feedback routes redirect to event workspace ?tab=feedback */}
          <Route path="/events/:id/feedback" element={<EventTabRedirect tab="feedback" />} />
          <Route path="/admin/events/moderation" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><EventModerationPanel /></ProtectedRoute>} />
          {/* Catch-all: must come after specific /events sub-routes */}
          <Route path="/events/*" element={<ProtectedRoute requiredPermission="access:events"><EventsPage /></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('events_enabled') && (
        <Route path="/events/*" element={<FeatureUnavailable />} />
      )}
    </>
  );
}
