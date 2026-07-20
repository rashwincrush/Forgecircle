import React, { lazy } from 'react';
import { Route, Navigate, useParams } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { FeatureUnavailable } from '../components/shared';

// Jobs feature components
const JobListingsPage = lazy(() => import('../components/Jobs/JobListingsPage'));
const JobDetails = lazy(() => import('../components/Jobs/JobDetails'));
const PostJob = lazy(() => import('../components/Jobs/PostJob'));
const PostJobSelection = lazy(() => import('../components/Jobs/PostJobSelection'));
const PostJobWithLink = lazy(() => import('../components/Jobs/PostJobWithLink'));
const JobAlerts = lazy(() => import('../components/Jobs/JobAlerts'));
const SavedJobsPage = lazy(() => import('../components/Jobs/SavedJobsPage'));
const EditJob = lazy(() => import('../components/Jobs/EditJob'));
const MyJobPostings = lazy(() => import('../components/Jobs/MyJobPostings'));
const JobApplicationStatus = lazy(() => import('../components/Jobs/JobApplicationStatus'));
const ManageJobApplications = lazy(() => import('../components/Jobs/ManageJobApplications'));
const CandidatePipeline = lazy(() => import('../components/Jobs/CandidatePipeline'));
const JobPortalErrorBoundary = lazy(() => import('../components/Jobs/JobPortalErrorBoundary'));
const AlumniProfile = lazy(() => import('../components/Directory/AlumniProfile'));

// Parameter-aware redirect for legacy /jobs/:jobId/apply route
// Redirects to job details page since in-app applications are handled via ApplyDialog
const JobApplyRedirect = () => {
  const { jobId } = useParams();
  return <Navigate to={`/jobs/${jobId}`} replace />;
};

// FC-UI-09: Consolidate edit path — /jobs/edit/:id → /jobs/:id/edit
const JobEditRedirect = () => {
  const { id } = useParams();
  return <Navigate to={`/jobs/${id}/edit`} replace />;
};

// FC-UI-09: Consolidate job applications path — /jobs/:id/applications → /jobs/:jobId/manage
const JobApplicationsRedirect = () => {
  const { id } = useParams();
  return <Navigate to={`/jobs/${id}/manage`} replace />;
};

/**
 * JobsRoutes — job portal, job applications, and candidate pipeline routes.
 */
export default function JobsRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {isEnabled('jobs_enabled') && (
        <>
          <Route path="/jobs" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><JobListingsPage /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route path="/jobs/alerts" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><JobAlerts /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route path="/jobs/saved" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><SavedJobsPage /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route path="/jobs/post" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJob /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route path="/jobs/post/select" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJobSelection /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route path="/jobs/post/link" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJobWithLink /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* Legacy create routes now redirect to canonical PostJob form mode */}
          <Route path="/jobs/create" element={<Navigate to="/jobs/post?mode=form" replace />} />
          <Route path="/jobs/new" element={<Navigate to="/jobs/post?mode=form" replace />} />
          {/* Canonical manage route for alumni and employers */}
          <Route path="/jobs/manage" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><MyJobPostings /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* Employer: Kanban candidate pipeline across all jobs */}
          <Route path="/jobs/applicants" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="view:job_applications"><JobPortalErrorBoundary><CandidatePipeline /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* Employer: Offers and drafts redirect to manage with tab param */}
          <Route path="/jobs/offers" element={<Navigate to="/jobs/manage?tab=offers" replace />} />
          <Route path="/jobs/drafts" element={<Navigate to="/jobs/manage?tab=drafts" replace />} />
          {/* Consolidated: /jobs/applications now redirects to the Kanban pipeline */}
          <Route path="/jobs/applications" element={<Navigate to="/jobs/applicants" replace />} />
          <Route path="/jobs/applications/:id" element={<Navigate to="/jobs/applicants" replace />} />
          <Route path="/jobs/:jobId/apply" element={<JobApplyRedirect />} />
          <Route path="/jobs/:jobId/application-success" element={<Navigate to="/my-applications" />} />
          <Route path="/jobs/:id" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><JobDetails /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* Support canonical edit route used by details components */}
          <Route path="/jobs/:id/edit" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><EditJob /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* FC-UI-09: Consolidate edit path — /jobs/edit/:id → /jobs/:id/edit */}
          <Route path="/jobs/edit/:id" element={<JobEditRedirect />} />
          <Route path="/jobs/:jobId/manage" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="view:job_applications"><JobPortalErrorBoundary><ManageJobApplications /></JobPortalErrorBoundary></ProtectedRoute>} />
          {/* FC-UI-09: Consolidate manage routes — /jobs/:id/applications → /jobs/:jobId/manage */}
          <Route path="/jobs/:id/applications" element={<JobApplicationsRedirect />} />
          <Route path="/my-applications" element={<ProtectedRoute requiredPermission="apply:jobs"><JobPortalErrorBoundary><JobApplicationStatus /></JobPortalErrorBoundary></ProtectedRoute>} />
          <Route
            path="/jobs/:jobId/applicants/:id"
            element={
              <ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="view:job_applications">
                <JobPortalErrorBoundary><AlumniProfile /></JobPortalErrorBoundary>
              </ProtectedRoute>
            }
          />
        </>
      )}
      {!isEnabled('jobs_enabled') && (
        <Route path="/jobs/*" element={<FeatureUnavailable />} />
      )}
    </>
  );
}
