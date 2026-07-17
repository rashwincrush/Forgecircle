import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import EmployerRestrictedRoute from '../components/Auth/EmployerRestrictedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// Alumni feature components
const DirectoryPage = lazy(() => import('../components/Directory/DirectoryPage'));
const AlumniProfile = lazy(() => import('../components/Directory/AlumniProfile'));
const MentorshipLayout = lazy(() => import('../components/Mentorship/MentorshipLayout'));
const MentorProfile = lazy(() => import('../components/Mentorship/MentorProfile'));
const MentorshipInfo = lazy(() => import('../pages/MentorshipInfo'));

// P0B: Alumni Giving Hub pages
const AlumniGivingPage = lazy(() => import('../pages/AlumniGivingPage'));
const AlumniGivingItemDetailPage = lazy(() => import('../pages/AlumniGivingItemDetailPage'));
const MyContributionsPage = lazy(() => import('../pages/MyContributionsPage'));
const RecurringSchedulesPage = lazy(() => import('../pages/RecurringSchedulesPage'));
const GivingLeaderboardPage = lazy(() => import('../pages/GivingLeaderboardPage'));

/**
 * AlumniRoutes — alumni-specific feature routes.
 * Includes directory, mentorship, and alumni-giving hub.
 */
export default function AlumniRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {/* Directory */}
      {isEnabled('directory_enabled') && (
        <>
          <Route
            path="/directory"
            element={
              <ProtectedRoute allowRoles={['student', 'alumni', 'admin', 'super_admin']} requiredPermission="view:alumni_directory">
                <DirectoryPage />
              </ProtectedRoute>
            }
          />
          <Route path="/directory-actions" element={<Navigate to="/directory" replace />} />
          <Route
            path="/directory/:id"
            element={
              <ProtectedRoute requiredPermission="view:alumni_directory">
                <AlumniProfile />
              </ProtectedRoute>
            }
          />
        </>
      )}
      {!isEnabled('directory_enabled') && (
        <Route path="/directory/*" element={<FeatureUnavailable />} />
      )}

      {/* Mentorship Module - Canonical UUX-∞ Atomic Structure */}
      {isEnabled('mentorship_enabled') && (
        <>
          {/* Canonical route: single hub with query params */}
          <Route
            path="/mentorship"
            element={
              <EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal">
                <ProtectedRoute allowRoles={['student', 'alumni', 'admin', 'super_admin']} requiredPermission="request:mentorship">
                  <MentorshipLayout />
                </ProtectedRoute>
              </EmployerRestrictedRoute>
            }
          />
          <Route
            path="/mentorship/info"
            element={
              <EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal">
                <ProtectedRoute allowRoles={['student', 'alumni', 'admin', 'super_admin']} requiredPermission="request:mentorship">
                  <MentorshipInfo />
                </ProtectedRoute>
              </EmployerRestrictedRoute>
            }
          />
          {/* FC-UI-11: Legacy route redirects → new tab names */}
          <Route path="/mentorship/find" element={<Navigate to="/mentorship?tab=discover" replace />} />
          <Route path="/mentorship/my-requests" element={<Navigate to="/mentorship?tab=requests&sub=sent" replace />} />
          <Route path="/mentorship/requests-to-me" element={<Navigate to="/mentorship?tab=requests&sub=received" replace />} />
          <Route path="/mentorship/requests" element={<Navigate to="/mentorship?tab=requests&sub=sent" replace />} />
          <Route path="/mentorship/me" element={<Navigate to="/mentorship?tab=my-mentorship&mySub=mentors" replace />} />
          <Route path="/mentorship/my-mentorships" element={<Navigate to="/mentorship?tab=my-mentorship&mySub=mentors" replace />} />
          {/* Standalone mentor profile routes (outside hub) */}
          <Route path="/mentorship/become-mentor" element={<EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal"><Navigate to="/mentorship?tab=profile&mode=mentor" replace /></EmployerRestrictedRoute>} />
          <Route path="/mentorship/become-mentee" element={<EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal"><Navigate to="/mentorship?tab=profile&mode=mentee" replace /></EmployerRestrictedRoute>} />
          <Route path="/mentorship/mentor/:id" element={<EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal"><ProtectedRoute allowRoles={['student', 'alumni', 'admin', 'super_admin']} requiredPermission="view:alumni_directory"><MentorProfile /></ProtectedRoute></EmployerRestrictedRoute>} />
          <Route path="/mentorship/mentor-settings" element={<EmployerRestrictedRoute feature="Mentorship" redirectTo="/jobs" redirectLabel="Go to Job Portal"><Navigate to="/mentorship?tab=profile&mode=mentor" replace /></EmployerRestrictedRoute>} />
        </>
      )}
      {!isEnabled('mentorship_enabled') && (
        <Route path="/mentorship/*" element={<FeatureUnavailable />} />
      )}

      {/* P0B: Alumni Giving Hub routes */}
      {isEnabled('alumni_giving_enabled') && (
        <>
          {/* P0D: Mentor removed from Alumni Giving routes (browse-only for admin/super_admin, contributor-only for alumni) */}
          <Route path="/alumni-giving" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><ErrorBoundary><AlumniGivingPage /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/alumni-giving/:itemId" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><ErrorBoundary><AlumniGivingItemDetailPage /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/alumni-giving/my-contributions" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><ErrorBoundary><MyContributionsPage /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/alumni-giving/recurring" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><ErrorBoundary><RecurringSchedulesPage /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/alumni-giving/leaderboard" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><ErrorBoundary><GivingLeaderboardPage /></ErrorBoundary></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('alumni_giving_enabled') && (
        <>
          <Route path="/alumni-giving/*" element={<FeatureUnavailable />} />
        </>
      )}
    </>
  );
}
