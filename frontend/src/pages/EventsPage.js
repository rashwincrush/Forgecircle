import React from 'react';
import { Routes, Route, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import EventsList from '../components/Events/EventsList';
import CreateEvent from '../components/Events/CreateEvent';
import EventDetail from '../components/Events/EventDetail';
import EditEvent from '../components/Events/EditEvent';
import EventFeedback from '../components/Events/EventFeedback';
import EventFeedbackDashboard from '../components/Events/EventFeedbackDashboard';
import { SentryErrorBoundary } from '../utils/sentry';

const EventsPage = () => {
  const { user, hasPermission } = useAuth();
  const canCreateEvents = hasPermission('events:create');

  return (
    <SentryErrorBoundary
      fallback={({ error }) => (
        <div className="p-8 text-center">
          <h2 className="text-xl font-bold text-red-700 mb-2">Something went wrong in Events</h2>
          <p className="text-gray-600 mb-4">{error?.message || 'An unexpected error occurred.'}</p>
          <button
            onClick={() => window.location.reload()}
            className="px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700"
          >
            Reload page
          </button>
        </div>
      )}
    >
      <Routes>
        <Route path="/" element={<EventsList isAdmin={canCreateEvents} />} />
        <Route
          path="new"
          element={
            canCreateEvents ? (
              <CreateEvent />
            ) : (
              <Navigate to="/events" replace state={{ error: 'You do not have permission to create events' }} />
            )
          }
        />
        <Route path=":id" element={<EventDetail isAdmin={canCreateEvents} />} />
        <Route
          path=":id/edit"
          element={
            canCreateEvents ? (
              <EditEvent />
            ) : (
              <Navigate to="/events" replace state={{ error: 'You do not have permission to edit events' }} />
            )
          }
        />
        <Route
          path=":id/feedback"
          element={
            user ? (
              <EventFeedback />
            ) : (
              <Navigate to="/login" replace state={{ from: window.location.pathname }} />
            )
          }
        />
        <Route
          path=":id/feedback-dashboard"
          element={
            user ? (
              <EventFeedbackDashboard />
            ) : (
              <Navigate to="/login" replace state={{ from: window.location.pathname }} />
            )
          }
        />
      </Routes>
    </SentryErrorBoundary>
  );
};

export default EventsPage;
