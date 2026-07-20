import React, { lazy } from 'react';
import { Route, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// Profile / settings / company components
const Profile = lazy(() => import('../components/Auth/Profile'));
const ProfileCompletion = lazy(() => import('../components/Auth/ProfileCompletion'));
const Security = lazy(() => import('../pages/Profile/Security'));
const ResumeProfileSettings = lazy(() => import('../pages/Profile/ResumeProfileSettings'));
const NotificationSettings = lazy(() => import('../pages/Settings/NotificationSettings'));
const UpdatePassword = lazy(() => import('../components/Auth/UpdatePassword'));
const UserProfilePage = lazy(() => import('../pages/UserProfilePage'));
const PrivacyCenter = lazy(() => import('../pages/PrivacyCenter'));
const PublicCompanyProfile = lazy(() => import('../components/Companies/PublicCompanyProfile'));
const EditCompanyProfile = lazy(() => import('../components/Companies/EditCompanyProfile'));
const EmployerCompanyProfile = lazy(() => import('../components/Companies/EmployerCompanyProfile'));

/**
 * ProfileRoutes — user profile, security settings, company profiles, and privacy center.
 */
export default function ProfileRoutes() {
  const { profile, user } = useAuth();

  return (
    <>
      <Route path="/profile" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><Profile user={profile || user} /></ErrorBoundary></ProtectedRoute>} />
      {/* Security settings and password management */}
      <Route path="/profile/security" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><Security /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/profile/resume" element={<ProtectedRoute allowRoles={['alumni', 'student']} requiredPermission="access:profile_settings"><ErrorBoundary><ResumeProfileSettings /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/settings/notifications" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><NotificationSettings /></ErrorBoundary></ProtectedRoute>} />
      {/* Allow password update page for logged-in users too (e.g., via header button) */}
      <Route path="/update-password" element={<UpdatePassword />} />
      {/* Legacy company creation path */}
      <Route path="/companies/new" element={<Navigate to="/admin/companies/new" replace />} />
      <Route path="/companies/:id" element={<PublicCompanyProfile />} />
      <Route path="/company/edit" element={<ProtectedRoute requiredPermission="manage:company_profile"><EditCompanyProfile user={profile || user} /></ProtectedRoute>} />
      {/* Employer company details — single page with hiring team section inline */}
      <Route path="/company" element={<ProtectedRoute allowRoles={['employer']} requiredPermission="manage:company_profile"><ErrorBoundary><EmployerCompanyProfile /></ErrorBoundary></ProtectedRoute>} />
      {/* Legacy /company/team route redirects to canonical /company */}
      <Route path="/company/team" element={<Navigate to="/company" replace />} />
      <Route path="/profile/:userId" element={<ProtectedRoute requiredPermission="view:alumni_directory"><UserProfilePage /></ProtectedRoute>} />
      <Route path="/privacy-center" element={<ProtectedRoute requiredPermission="access:profile_settings"><PrivacyCenter /></ProtectedRoute>} />
      {/* Employer billing placeholder */}
      <Route path="/billing" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><FeatureUnavailable /></ProtectedRoute>} />
      <Route path="/complete-profile" element={<ProfileCompletion />} />
    </>
  );
}
