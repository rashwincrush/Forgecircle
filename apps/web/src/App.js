import React, { useEffect, lazy, Suspense } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate, useLocation, useNavigate, useParams } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { RealtimeProvider } from './utils/supabase';
import { Toaster } from 'react-hot-toast';
import { ThemeProvider as MuiThemeProvider } from '@mui/material/styles';
import './App.css';
import './styles/brand-tokens.css';
import logger from './utils/logger';
import forgeCircleTheme from './styles/muiForgeCircleTheme';
import { useAuth, AuthProvider } from './contexts/AuthContext';
import { MobileNavProvider } from './components/Layout/MobileNavContext';
import { RoleplayProvider } from './contexts/RoleplayContext';
import { ViewAsRoleProvider } from './contexts/ViewAsRoleContext';
import ViewAsRoleBanner from './components/shared/ViewAsRoleBanner';
import { useFeatureFlagChecker } from './hooks/useFeatureFlag';
import { useFeatureFlags, useEntitledFeatures } from './hooks/usePayments';
import { getRoleHomePath } from './utils/roles';
import RoleplayBanner from './components/Founder/RoleplayBanner';
import { NotificationProvider } from './components/common/NotificationCenter';
import { ThemeProvider } from './hooks/useTheme';
import SupportWidget from './components/support/SupportWidget';
import ThemePickerWidget from './components/common/ThemePickerWidget';
import V3DashboardShell from './components/Layout/V3DashboardShell';
import DevRoleSwitcher from './components/Layout/DevRoleSwitcher';
import AuthListener from './components/Auth/AuthListener';
import SessionExpiryWatcher from './components/Auth/SessionExpiryWatcher';
import ProtectedRoute from './components/Auth/ProtectedRoute';
import EmployerRestrictedRoute from './components/Auth/EmployerRestrictedRoute';
import RequireGroupAdmin from './routes/RequireGroupAdmin';
import AdminGate from './components/Admin/AdminGate';
import PreviewWrapper from './components/Admin/PreviewWrapper';
import CookieConsentBanner from './components/Privacy/CookieConsentBanner';
import { ErrorBoundary } from './components/shared/ErrorBoundary';
import { FeatureUnavailable, FeatureGate } from './components/shared';


// Context

// Founder QA Cockpit (internal tool, super_admin only)

// Common Components (static — needed on every render)

// Home Page
const LandingPage = lazy(() => import('./components/Landing/LandingPage'));

// Notifications Component - Use NotificationsPage (canonical) instead of legacy Notifications.js
const NotificationsPage = lazy(() => import('./components/Notifications/NotificationsPage'));

// Layout Components (static — shell rendered on every authenticated page)
const CreateEvent = lazy(() => import('./components/Events/CreateEvent'));
const EventFeedbackReport = lazy(() => import('./components/Admin/EventFeedbackReport'));
const MyRegistrationsList = lazy(() => import('./components/Events/MyRegistrationsList'));

const Login = lazy(() => import('./components/Auth/Login'));
const LoggedOut = lazy(() => import('./components/Auth/LoggedOut'));
const EnhancedRegister = lazy(() => import('./components/Auth/EnhancedRegister'));
const Profile = lazy(() => import('./components/Auth/Profile'));
const ForgotPassword = lazy(() => import('./components/Auth/ForgotPassword'));
const UpdatePassword = lazy(() => import('./components/Auth/UpdatePassword'));
const AuthCallback = lazy(() => import('./components/Auth/AuthCallback'));
const AccessDenied = lazy(() => import('./components/Auth/AccessDenied'));
const RejectionPage = lazy(() => import('./components/Auth/RejectionPage'));
const PendingApprovalPage = lazy(() => import('./components/Auth/PendingApprovalPage'));
const ApprovalPendingScreen = lazy(() => import('./components/Auth/ApprovalPendingScreen'));
const OnboardingWizard = lazy(() => import('./components/Onboarding/OnboardingWizard'));
const VerifyEmailPage = lazy(() => import('./components/Auth/VerifyEmailPage'));

// Dashboard Components
const AlumniDashboardV3 = lazy(() => import('./components/Dashboard/AlumniDashboard-V3'));
const AdminDashboardV3 = lazy(() => import('./components/Dashboard/AdminDashboard-V3'));
const PlacementDashboardV3 = lazy(() => import('./components/Dashboard/PlacementDashboard-V3'));
const EmployerDashboardV3 = lazy(() => import('./components/Dashboard/EmployerDashboard-V3'));
const StudentDashboardV3 = lazy(() => import('./components/Dashboard/StudentDashboard-V3'));
const SuperAdminDashboardV3 = lazy(() => import('./components/Dashboard/SuperAdminDashboard-V3'));
// Route to role-specific dashboards


// Feature Components
const DirectoryPage = lazy(() => import('./components/Directory/DirectoryPage'));
const ProfileCompletion = lazy(() => import('./components/Auth/ProfileCompletion'));
const AlumniProfile = lazy(() => import('./components/Directory/AlumniProfile'));
const EventsPage = lazy(() => import('./pages/EventsPage'));
const EmployerHostedEvents = lazy(() => import('./components/Events/EmployerHostedEvents'));
const GroupsPage = lazy(() => import('./pages/GroupsPage'));
const GroupManage = lazy(() => import('./pages/GroupManage'));
const JobListingsPage = lazy(() => import('./components/Jobs/JobListingsPage'));
const JobDetails = lazy(() => import('./components/Jobs/JobDetails'));
const UserProfilePage = lazy(() => import('./pages/UserProfilePage'));
const PublicCompanyProfile = lazy(() => import('./components/Companies/PublicCompanyProfile'));
const CSVImportExport = lazy(() => import('./components/Admin/CSVImportExport'));
const EditCompanyProfile = lazy(() => import('./components/Companies/EditCompanyProfile'));
const EmployerCompanyProfile = lazy(() => import('./components/Companies/EmployerCompanyProfile'));
const PostJob = lazy(() => import('./components/Jobs/PostJob'));
const PostJobSelection = lazy(() => import('./components/Jobs/PostJobSelection'));
const PostJobWithLink = lazy(() => import('./components/Jobs/PostJobWithLink'));
const JobAlerts = lazy(() => import('./components/Jobs/JobAlerts'));
const SavedJobsPage = lazy(() => import('./components/Jobs/SavedJobsPage'));
const Messages = lazy(() => import('./components/Messages/Messages'));
// REMOVED: JobApplication - legacy direct-insert component, use ApplyDialog via JobDetailsInApp instead
// REMOVED: ApplicationTracking - was routed as employer-only but component redirected employers away; consolidated to /jobs/applicants (CandidatePipeline)
const EditJob = lazy(() => import('./components/Jobs/EditJob'));
const MyJobPostings = lazy(() => import('./components/Jobs/MyJobPostings'));
// New mentorship module components
const MentorshipLayout = lazy(() => import('./components/Mentorship/MentorshipLayout'));
const MentorProfile = lazy(() => import('./components/Mentorship/MentorProfile'));
const Analytics = lazy(() => import('./components/Admin/Analytics'));
const AdminNarrativeCard = lazy(() => import('./components/Admin/AdminNarrativeCard'));

const AdminSettings = lazy(() => import('./components/Admin/AdminSettings'));
const AdminUsersPage = lazy(() => import('./components/Admin/users/AdminUsersPage'));
const SuperAdminPanel = lazy(() => import('./components/Admin/SuperAdminPanel'));
const FeatureCoverageConsole = lazy(() => import('./components/Admin/FeatureCoverageConsole'));
const PackageManagementConsole = lazy(() => import('./components/Admin/PackageManagementConsole'));
const PackageBuilder = lazy(() => import('./components/Admin/PackageBuilder'));
const ActivityLogs = lazy(() => import('./components/Admin/ActivityLogs'));
const EventModerationPanel = lazy(() => import('./components/Events/EventModerationPanel'));
const JobApplicationStatus = lazy(() => import('./components/Jobs/JobApplicationStatus'));
const ManageJobApplications = lazy(() => import('./components/Jobs/ManageJobApplications'));
const CandidatePipeline = lazy(() => import('./components/Jobs/CandidatePipeline'));
const JobPortalErrorBoundary = lazy(() => import('./components/Jobs/JobPortalErrorBoundary'));
const AdminMentorApprovals = lazy(() => import('./components/Mentorship/AdminMentorApprovals.js'));
const DataVerificationDashboard = lazy(() => import('./components/Admin/DataVerificationDashboard.jsx'));
const DataTools = lazy(() => import('./components/Admin/DataTools.jsx'));
const AdminGroupsPage = lazy(() => import('./pages/AdminGroupsPage'));
const PaymentVerificationQueue = lazy(() => import('./components/Admin/PaymentVerificationQueue.jsx'));
const CampaignReviewQueue = lazy(() => import('./components/Admin/CampaignReviewQueue.jsx'));
const EmailTemplateManager = lazy(() => import('./components/Admin/email/EmailTemplateManager'));
const EmailTemplateEditor = lazy(() => import('./components/Admin/email/EmailTemplateEditor'));
const AdminSupportQueue = lazy(() => import('./components/Admin/support').then(m => ({ default: m.AdminSupportQueue })));
const AdminSupportTicketDetail = lazy(() => import('./components/Admin/support').then(m => ({ default: m.AdminSupportTicketDetail })));
const TermsOfService = lazy(() => import('./pages/TermsOfService'));
const PrivacyPolicy = lazy(() => import('./pages/PrivacyPolicy'));
const PrivacyCenter = lazy(() => import('./pages/PrivacyCenter'));
const AboutPage = lazy(() => import('./pages/AboutPage'));
const Security = lazy(() => import('./pages/Profile/Security'));
const ResumeProfileSettings = lazy(() => import('./pages/Profile/ResumeProfileSettings'));
const HelpCenter = lazy(() => import('./pages/HelpCenter'));
const MentorshipInfo = lazy(() => import('./pages/MentorshipInfo'));

const ContactUs = lazy(() => import('./pages/ContactUs'));
const NotificationSettings = lazy(() => import('./pages/Settings/NotificationSettings'));

// FADOS V4: New feature pages
const NewsPage = lazy(() => import('./pages/NewsPage'));
const NewsDetailPage = lazy(() => import('./pages/NewsDetailPage'));
const AdminNewsPage = lazy(() => import('./pages/AdminNewsPage'));
const SupportReportsDashboard = lazy(() => import('./pages/SupportReportsDashboard'));
const AdminWorklistPage = lazy(() => import('./pages/AdminWorklistPage'));
const AdminNotificationAnalytics = lazy(() => import('./components/Admin/AdminNotificationAnalytics'));
const AdminBreachWorkflow = lazy(() => import('./components/Admin/AdminBreachWorkflow'));
const OutcomeEvidenceCenterPage = lazy(() => import('./components/Admin/OutcomeEvidenceCenterPage'));
const InviteUsersPage = lazy(() => import('./components/Admin/InviteUsersPageNew'));
const AcceptInvitePage = lazy(() => import('./components/Auth/AcceptInvitePageNew'));
const PricingPage = lazy(() => import('./pages/PricingPage'));
const PlanUpgradePage = lazy(() => import('./pages/PlanUpgradePage'));

// P0B: Alumni Giving Hub pages
const AlumniGivingPage = lazy(() => import('./pages/AlumniGivingPage'));
const AlumniGivingItemDetailPage = lazy(() => import('./pages/AlumniGivingItemDetailPage'));
const MyContributionsPage = lazy(() => import('./pages/MyContributionsPage'));
const AdminAlumniGivingPage = lazy(() => import('./pages/AdminAlumniGivingPage'));
const RecurringSchedulesPage = lazy(() => import('./pages/RecurringSchedulesPage'));
const GivingLeaderboardPage = lazy(() => import('./pages/GivingLeaderboardPage'));

// Phase 1: Placement Lite admin UI
const AdminCompaniesPage = lazy(() => import('./components/Admin/placement/AdminCompaniesPage'));
const AdminCompanyDetailPage = lazy(() => import('./components/Admin/placement/AdminCompanyDetailPage'));
const AdminCompanyEditPage = lazy(() => import('./components/Admin/placement/AdminCompanyEditPage'));
const AdminCompanyCreatePage = lazy(() => import('./components/Admin/placement/AdminCompanyCreatePage'));
const AdminPlacementDrivesPage = lazy(() => import('./components/Admin/placement/AdminPlacementDrivesPage'));
const AdminPlacementDriveCreatePage = lazy(() => import('./components/Admin/placement/AdminPlacementDriveCreatePage'));
const AdminPlacementDriveDetailPage = lazy(() => import('./components/Admin/placement/AdminPlacementDriveDetailPage'));
const AdminPlacementDriveEditPage = lazy(() => import('./components/Admin/placement/AdminPlacementDriveEditPage'));
const AdminPlacementDriveCreateJobPage = lazy(() => import('./components/Admin/placement/AdminPlacementDriveCreateJobPage'));
const AdminPlacementDriveLinkJobsPage = lazy(() => import('./components/Admin/placement/AdminPlacementDriveLinkJobsPage'));
// FC-UI-05: Sub-page components now embedded as tab panels in AdminPlacementDriveDetailPage
// import AdminDriveEligibilityPage from './components/Admin/placement/AdminDriveEligibilityPage';
// import AdminDriveApplicantsPage from './components/Admin/placement/AdminDriveApplicantsPage';
// import AdminDriveInterviewsPage from './components/Admin/placement/AdminDriveInterviewsPage';
// import AdminDriveOffersPage from './components/Admin/placement/AdminDriveOffersPage';
// import AdminPlacementReportsPage from './components/Admin/placement/AdminPlacementReportsPage';
const AdminReferralImpactPage = lazy(() => import('./components/Admin/placement/AdminReferralImpactPage'));
const AdminPlacementAuditTrailPage = lazy(() => import('./components/Admin/placement/AdminPlacementAuditTrailPage'));
const StudentPlacementProfileSection = lazy(() => import('./components/Placement/StudentPlacementProfileSection'));
const StudentPlacementStatusSection = lazy(() => import('./components/Placement/StudentPlacementStatusSection'));
const StudentPlacementDrivesSection = lazy(() => import('./components/Placement/StudentPlacementDrivesSection'));
const StudentPlacementDriveDetail = lazy(() => import('./components/Placement/StudentPlacementDriveDetail'));

// Lazy-loaded founder cockpit keeps its CSS scoped to the /founder-cockpit route.
const FounderCockpit = lazy(() => import('./components/Founder/FounderCockpit'));

// Create a client
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 1000 * 60 * 5, // 5 minutes
      cacheTime: 1000 * 60 * 10, // 10 minutes
    },
  },
});

// Parameter-aware redirect for legacy /jobs/:jobId/apply route
// Redirects to job details page since in-app applications are handled via ApplyDialog
const JobApplyRedirect = () => {
  const { jobId } = useParams();
  return <Navigate to={`/jobs/${jobId}`} replace />;
};

// FC-UI-05: Redirect scattered placement drive sub-routes to the tabbed workspace
// Preserves direct URLs by redirecting /admin/placement-drives/:id/eligibility → /admin/placement-drives/:id?tab=eligibility
const DriveTabRedirect = ({ tab }) => {
  const { id } = useParams();
  return <Navigate to={`/admin/placement-drives/${id}?tab=${tab}`} replace />;
};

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

// FC-UI-09: Consolidate job edit path — /jobs/edit/:id → /jobs/:id/edit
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
 * AdminCatchAll — handles unmatched /admin/* routes.
 * - While auth/flags are loading: show a loading spinner (don't redirect yet)
 * - Once resolved: redirect to /dashboard (specific admin routes handle their own access)
 * This prevents non-admin users from seeing "Feature Unavailable" and prevents
 * admin users from being redirected before the admin routes have a chance to render.
 */
function AdminCatchAll() {
  const { loading: authLoading, userRole } = useAuth();
  const { data: featureFlags, isLoading: flagsLoading } = useFeatureFlags();
  const { isLoading: entLoading } = useEntitledFeatures();

  // Wait for auth, feature flags, and entitlements to resolve
  const isResolving = authLoading || flagsLoading || entLoading;

  if (isResolving) {
    return (
      <div className="min-h-screen bg-white flex items-center justify-center">
        <div className="text-center">
          <div className="w-16 h-16 bg-blue-600 rounded-lg flex items-center justify-center shadow-lg mb-4 mx-auto animate-pulse">
            <span className="text-white font-bold text-xl">FC</span>
          </div>
          <div className="text-gray-600 text-lg mb-2">Loading...</div>
        </div>
      </div>
    );
  }

  // For admin/super_admin: if admin_console_enabled is true, the specific routes
  // should have matched. If we're here, either the flag is false or the route doesn't exist.
  // For non-admin: always redirect to dashboard.
  return <Navigate to="/dashboard" replace />;
}

// Suspense fallback for lazy-loaded route pages
const PageSuspense = ({ children }) => (
  <Suspense
    fallback={
      <div className="flex items-center justify-center min-h-[60vh]">
        <div className="spinner spinner-lg" aria-hidden="true" />
      </div>
    }
  >
    {children}
  </Suspense>
);

function AppContent() {
  const { user, profile, loading, getUserRole, rejectionStatus, isReadOnlyAccount, isBlocked, isWarned } = useAuth();
  const isEnabled = useFeatureFlagChecker();
  const location = useLocation();
  const navigate = useNavigate();

  // This effect handles the crucial post-login redirect.
  // When the `user` object becomes available (meaning login was successful and context is updated)
  // and the user is still on the login page, we programmatically redirect them to the role-specific home.
  useEffect(() => {
    if (user && location.pathname === '/login') {
      const homePath = getRoleHomePath(profile?.role || user?.user_metadata?.role);
      logger.info('User authenticated, redirect to role home', { homePath });
      navigate(homePath, { replace: true });
    }
  }, [user, profile, location.pathname, navigate]);

  // Simple logging of app state
  useEffect(() => {
    logger.info('App state changed');
  }, [loading, user, profile, getUserRole]);

  // Onboarding gating is handled by ProtectedRoute (role-aware check)
  // which redirects incomplete profiles to /onboarding wizard
  useEffect(() => {
    // No-op — gating is in ProtectedRoute
  }, []);


  // Resolve effective role from profile or user metadata; default to 'alumni' for safety
  const effectiveRole = profile?.role || user?.user_metadata?.role || 'alumni';
  const roleHomePath = getRoleHomePath(effectiveRole);

  const DashboardRedirect = () => <Navigate to={roleHomePath} replace />;

  // Check if user is rejected - if so, we'll only render the RejectionPage
  const { isRejected } = rejectionStatus;
  const showReadOnlyBanner = !loading && !!profile && isReadOnlyAccount;

  // Special handling for rejection page - no navigation, header or main app
  if (user && isRejected) {
    return (
      <PageSuspense>
      <Routes>
        <Route path="*" element={<Navigate to="/rejection" />} />
        <Route path="/rejection" element={<RejectionPage />} />
      </Routes>
      </PageSuspense>
    );
  }

  // If loading, show a minimal spinner and wait for auth to resolve
  if (loading) {
    return (
      <div className="min-h-screen bg-[#F8FAFC] flex items-center justify-center">
        <div className="flex flex-col items-center gap-4">
          <div className="spinner spinner-lg" aria-hidden="true" />
          <p className="text-sm text-gray-600 font-medium">Initializing...</p>
        </div>
      </div>
    );
  }

  // After loading, render routes based on user authentication
  // V3DashboardShell is now the global shell for ALL authenticated routes.
  // It renders the V3 sidebar + header + main content area.
  // The old Navigation sidebar and old Header are no longer used.

  return user ? (
    <>
      <V3DashboardShell>
        <DevRoleSwitcher />
        <RoleplayBanner />
        {showReadOnlyBanner && !isBlocked && (
          <div className="mb-4 rounded-lg border border-amber-300 bg-amber-50 px-4 py-3 text-sm text-amber-800">
            Your account is currently in read-only mode. You can view your past activity but cannot perform new actions. Contact your administrator for more information.
          </div>
        )}
        <PageSuspense>
          <Routes>
            <Route path="/" element={<Navigate to={roleHomePath} replace />} />
            <Route path="/approval-pending" element={<ApprovalPendingScreen />} />
            <Route path="/onboarding" element={<ProtectedRoute skipOnboardingCheck><OnboardingWizard /></ProtectedRoute>} />
            <Route path="/terms-of-service" element={<TermsOfService />} />
            <Route path="/privacy-policy" element={<PrivacyPolicy />} />
            <Route path="/privacy-center" element={<ProtectedRoute requiredPermission="access:profile_settings"><PrivacyCenter /></ProtectedRoute>} />
            <Route path="/help" element={<HelpCenter />} />
            <Route path="/contact" element={<ContactUs />} />
            {/* Employer billing placeholder */}
            <Route path="/billing" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="access:profile_settings"><FeatureUnavailable /></ProtectedRoute>} />
            <Route path="/complete-profile" element={<ProfileCompletion />} />
            {/* /dashboard is a one-way alias into the role-specific home — it must never
                be a redirect target itself, or it forms a cycle with the routes below. */}
            <Route path="/dashboard" element={
              <ProtectedRoute requiredPermission="access:dashboard"><DashboardRedirect /></ProtectedRoute>
            } />
            {/* V3 role-specific dashboard routes — each renders its own floating sidebar. */}
            <Route path="/alumni-dashboard" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:dashboard"><AlumniDashboardV3 /></ProtectedRoute>} />
            <Route path="/student-dashboard" element={<ProtectedRoute allowRoles={['student', 'admin', 'super_admin']} requiredPermission="access:dashboard"><StudentDashboardV3 /></ProtectedRoute>} />
            <Route path="/employer-dashboard" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="access:dashboard"><EmployerDashboardV3 /></ProtectedRoute>} />
            <Route path="/admin-dashboard" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:dashboard"><AdminDashboardV3 /></ProtectedRoute>} />
            <Route path="/super-admin-dashboard" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="access:dashboard"><SuperAdminDashboardV3 /></ProtectedRoute>} />
            <Route path="/placement-dashboard" element={<ProtectedRoute allowRoles={['placement_officer', 'admin', 'super_admin']} requiredPermission="access:dashboard"><PlacementDashboardV3 /></ProtectedRoute>} />
            <Route path="/alumni-dashboard-v3" element={<ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:dashboard"><AlumniDashboardV3 /></ProtectedRoute>} />
            <Route path="/profile" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><Profile user={profile || user} /></ErrorBoundary></ProtectedRoute>} />
            {/* Security settings and password management */}
            <Route path="/profile/security" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><Security /></ErrorBoundary></ProtectedRoute>} />
            <Route path="/profile/resume" element={<ProtectedRoute allowRoles={['alumni', 'student']} requiredPermission="access:profile_settings"><ErrorBoundary><ResumeProfileSettings /></ErrorBoundary></ProtectedRoute>} />
            <Route path="/settings/notifications" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><NotificationSettings /></ErrorBoundary></ProtectedRoute>} />
            {/* Allow password update page for logged-in users too (e.g., via header button) */}
            <Route path="/update-password" element={<UpdatePassword />} />
            <Route path="/companies/:id" element={<PublicCompanyProfile />} />
            <Route path="/company/edit" element={<ProtectedRoute requiredPermission="manage:company_profile"><EditCompanyProfile user={profile || user} /></ProtectedRoute>} />
            {/* Employer company details — single page with hiring team section inline */}
            <Route path="/company" element={<ProtectedRoute allowRoles={['employer']} requiredPermission="manage:company_profile"><ErrorBoundary><EmployerCompanyProfile /></ErrorBoundary></ProtectedRoute>} />
            {/* Legacy /company/team route redirects to canonical /company */}
            <Route path="/company/team" element={<Navigate to="/company" replace />} />
            {isEnabled('events_enabled') && (
              <>
                <Route path="/events/*" element={<ProtectedRoute requiredPermission="access:events"><EventsPage /></ProtectedRoute>} />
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
              </>
            )}
            {!isEnabled('events_enabled') && (
              <Route path="/events/*" element={<FeatureUnavailable />} />
            )}
            {isEnabled('jobs_enabled') && (
              <>
                <Route path="/jobs" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><JobListingsPage /></JobPortalErrorBoundary></ProtectedRoute>} />
                <Route path="/jobs/alerts" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><JobAlerts /></JobPortalErrorBoundary></ProtectedRoute>} />
                <Route path="/jobs/saved" element={<ProtectedRoute requiredPermission="view:jobs"><JobPortalErrorBoundary><SavedJobsPage /></JobPortalErrorBoundary></ProtectedRoute>} />
                <Route path="/jobs/post" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJob /></JobPortalErrorBoundary></ProtectedRoute>} />
                <Route path="/jobs/post/select" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJobSelection /></JobPortalErrorBoundary></ProtectedRoute>} />
                <Route path="/jobs/post/link" element={<ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="post:jobs"><JobPortalErrorBoundary><PostJobWithLink /></JobPortalErrorBoundary></ProtectedRoute>} />
                {/* Legacy create route now redirects to canonical PostJob */}
                <Route path="/jobs/create" element={<Navigate to="/jobs/post" replace />} />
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

            {/* Student / Alumni placement portal */}
            {isEnabled('placements_enabled') && (
              <>
                <Route path="/placement" element={<Navigate to="/placement/drives" replace />} />
                <Route path="/placement/drives" element={<ProtectedRoute allowRoles={['student', 'alumni']} requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementDrivesSection /></ErrorBoundary></ProtectedRoute>} />
                <Route path="/placement/drives/:id" element={<ProtectedRoute allowRoles={['student', 'alumni']} requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementDriveDetail /></ErrorBoundary></ProtectedRoute>} />
                <Route path="/placement/profile" element={<ProtectedRoute allowRoles={['student', 'alumni']} requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementProfileSection /></ErrorBoundary></ProtectedRoute>} />
                <Route path="/placement/status" element={<ProtectedRoute allowRoles={['student', 'alumni']} requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementStatusSection /></ErrorBoundary></ProtectedRoute>} />
              </>
            )}
            {!isEnabled('placements_enabled') && (
              <Route path="/placement/*" element={<FeatureUnavailable />} />
            )}

            <Route path="/profile/:userId" element={<ProtectedRoute requiredPermission="view:alumni_directory"><UserProfilePage /></ProtectedRoute>} />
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

            {isEnabled('messaging_enabled') && (
              <Route path="/messages" element={<ProtectedRoute allowRoles={['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer']} requiredPermission="message:users"><Messages /></ProtectedRoute>} />
            )}
            {!isEnabled('messaging_enabled') && (
              <Route path="/messages" element={<FeatureUnavailable />} />
            )}
            {/* Notifications route */}
            {isEnabled('notifications_enabled') && (
              <Route path="/notifications" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><NotificationsPage /></ErrorBoundary></ProtectedRoute>} />
            )}
            {!isEnabled('notifications_enabled') && (
              <Route path="/notifications" element={<FeatureUnavailable />} />
            )}
            {/* Admin Console routes */}
            {isEnabled('admin_console_enabled') && (
              <>
                <Route path="/admin/worklist" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminWorklistPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/analytics" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><Analytics /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/users" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminUsersPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/activity-logs" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><ActivityLogs /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/settings" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminSettings /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/invites" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><InviteUsersPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/csv" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><CSVImportExport /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/data-tools" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><DataTools /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/events/:id/feedback" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><EventFeedbackReport /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/mentor-approvals" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminMentorApprovals /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/verify" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><DataVerificationDashboard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/groups" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminGroupsPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/email-templates" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><EmailTemplateManager /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/email-templates/new" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><EmailTemplateEditor /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/email-templates/:id" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><EmailTemplateEditor /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/payments" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><PaymentVerificationQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/campaigns" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><CampaignReviewQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/alumni-giving" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminAlumniGivingPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/alumni-giving/verification" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminAlumniGivingPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/notifications" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminNotificationAnalytics /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/insights" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><div className="max-w-3xl mx-auto p-6"><h1 className="text-2xl font-semibold mb-6">Institutional Insights</h1><AdminNarrativeCard /></div></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/super-admin" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings"><AdminGate><ErrorBoundary><SuperAdminPanel /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/feature-coverage" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings"><AdminGate><ErrorBoundary><FeatureCoverageConsole /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/packages" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings"><AdminGate><ErrorBoundary><PackageManagementConsole /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/package-builder" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings"><AdminGate><ErrorBoundary><PackageBuilder /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/news" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminNewsPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/breach" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminBreachWorkflow /></ErrorBoundary></AdminGate></ProtectedRoute>} />
              </>
            )}

            {/* Content Reports routes — gated by content_reports_enabled, not admin_console tier */}
            {isEnabled('content_reports_enabled') && (
              <>
                <Route path="/admin/reports" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><SupportReportsDashboard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/messaging" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><Navigate to="/admin/reports" replace /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/feedback" element={<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><Navigate to="/admin/reports" replace /></ErrorBoundary></AdminGate></ProtectedRoute>} />
              </>
            )}
            {!isEnabled('content_reports_enabled') && (
              <>
                <Route path="/admin/reports" element={<FeatureUnavailable />} />
                <Route path="/admin/messaging" element={<Navigate to="/admin/reports" replace />} />
                <Route path="/admin/feedback" element={<Navigate to="/admin/reports" replace />} />
              </>
            )}

            {/* Support queue routes — gated by support_assistant_enabled, not admin_console tier */}
            {isEnabled('support_assistant_enabled') && (
              <>
                <Route path="/admin/support" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminSupportQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
                <Route path="/admin/support/:ticketId" element={<ProtectedRoute allowRoles={['super_admin']} requiredPermission="access:all"><AdminGate><ErrorBoundary><AdminSupportTicketDetail /></ErrorBoundary></AdminGate></ProtectedRoute>} />
              </>
            )}
            {!isEnabled('support_assistant_enabled') && (
              <>
                <Route path="/admin/support" element={<FeatureUnavailable />} />
                <Route path="/admin/support/:ticketId" element={<FeatureUnavailable />} />
              </>
            )}

            {/* Phase 1-3: Placement Lite admin routes — gated by placements_enabled, not by admin_console tier */}
            <Route path="/admin/companies" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminCompaniesPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/companies/new" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminCompanyCreatePage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/companies/:id" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminCompanyDetailPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/companies/:id/edit" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminCompanyEditPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDrivesPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives/new" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveCreatePage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives/:id" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveDetailPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives/:id/edit" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveEditPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives/:id/jobs/new" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveCreateJobPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-drives/:id/link-jobs" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveLinkJobsPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />

            {/* FC-UI-05: Scattered drive sub-routes now redirect to the tabbed workspace */}
            <Route path="/admin/placement-drives/:id/eligibility" element={<DriveTabRedirect tab="eligibility" />} />
            <Route path="/admin/placement-drives/:id/applicants" element={<DriveTabRedirect tab="applicants" />} />
            <Route path="/admin/placement-drives/:id/interviews" element={<DriveTabRedirect tab="interviews" />} />

            {/* Phase 3B: Offers + Reports + Referrals */}
            <Route path="/admin/placement-drives/:id/offers" element={<DriveTabRedirect tab="offers" />} />
            <Route path="/admin/placement-drives/:id/reports" element={<DriveTabRedirect tab="reports" />} />
            <Route path="/admin/placement-referrals" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminReferralImpactPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
            <Route path="/admin/placement-audit-trail" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="view:placement_reports"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementAuditTrailPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />

            {/* FC-OUTCOME-3B: Outcome Evidence Center is not gated by admin_console tier; placement officers need direct access */}
            <Route path="/admin/outcomes" element={<ProtectedRoute allowRoles={['admin', 'super_admin', 'placement_officer']} requiredPermission="view:placement_reports"><FeatureGate flag="outcome_evidence_center_enabled" tierBypassRoles={['admin', 'super_admin', 'placement_officer']}><ErrorBoundary><OutcomeEvidenceCenterPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />

            {/* Founder QA Cockpit — internal testing tool, super_admin only */}
            <Route
              path="/founder-cockpit"
              element={
                <ProtectedRoute allowRoles={['super_admin']} requiredPermission="manage_settings">
                  <ErrorBoundary>
                    <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading founder cockpit...</div>}>
                      <FounderCockpit />
                    </Suspense>
                  </ErrorBoundary>
                </ProtectedRoute>
              }
            />

            {/* Admin catch-all: redirect any unmatched /admin/* to dashboard.
                Specific admin routes above handle role-based access via ProtectedRoute + AdminGate.
                Uses a loading-aware component so admin users aren't redirected before flags resolve. */}
            <Route path="/admin/*" element={<AdminCatchAll />} />
            {/* FADOS V4: News Module */}
            {isEnabled('news_enabled') && (
              <>
                <Route path="/news" element={<ProtectedRoute requiredPermission="access:news"><NewsPage /></ProtectedRoute>} />
                <Route path="/news/:slug" element={<ProtectedRoute requiredPermission="access:news"><NewsDetailPage /></ProtectedRoute>} />
              </>
            )}
            {!isEnabled('news_enabled') && (
              <Route path="/news/*" element={<FeatureUnavailable />} />
            )}
            {/* FADOS V4: Pricing & Plans */}
            <Route path="/pricing" element={<PricingPage />} />
            <Route path="/plan-upgrade" element={<PlanUpgradePage />} />
            <Route path="/rejection" element={<RejectionPage />} />
            <Route path="/pending-approval" element={<PendingApprovalPage />} />
            {/* Note: /complete-profile is the canonical route, defined above */}
            <Route path="/access-denied" element={<AccessDenied />} />
            <Route path="*" element={<Navigate to="/dashboard" />} />
          </Routes>
          </PageSuspense>
      </V3DashboardShell>
    </>
  ) : (
    <PageSuspense>
    <Routes>
      <Route path="/" element={<LandingPage />} />
      <Route path="/home" element={<LandingPage />} />
      <Route path="/login" element={<Login />} />
      <Route path="/logged-out" element={<LoggedOut />} />
      <Route path="/forgot-password" element={<ForgotPassword />} />
      <Route path="/register" element={<EnhancedRegister />} />
      <Route path="/accept-invite" element={<AcceptInvitePage />} />
      <Route path="/verify-email" element={<VerifyEmailPage />} />
      <Route path="/terms-of-service" element={<TermsOfService />} />
      <Route path="/privacy-policy" element={<PrivacyPolicy />} />
      <Route path="/privacy-center" element={<PrivacyCenter />} />
      <Route path="/help" element={<HelpCenter />} />
      <Route path="/contact" element={<ContactUs />} />
      {/* Legacy networking group routes removed; use /groups instead */}
      <Route path="/update-password" element={<UpdatePassword />} />
      <Route path="/auth/callback" element={<AuthCallback />} />
      <Route path="/directory" element={<Navigate to="/login" />} />
      <Route path="/events" element={<Navigate to="/login" replace />} />
      <Route path="/events/*" element={<Navigate to="/login" replace />} />
      <Route path="/jobs" element={<Navigate to="/login" replace />} />
      <Route path="/jobs/*" element={<Navigate to="/login" replace />} />
      <Route path="/mentorship" element={<Navigate to="/login" replace />} />
      <Route path="/mentorship/*" element={<Navigate to="/login" replace />} />
      <Route path="/admin/*" element={<Navigate to="/login" replace />} />
      {/* P1 fix: /dashboard must redirect to /logged-out (not /) when unauthenticated,
          so users who just signed out see the confirmation page, not the landing page. */}
      <Route path="/dashboard" element={<Navigate to="/logged-out" replace />} />
      <Route path="/dashboard/*" element={<Navigate to="/logged-out" replace />} />
      {/* Preview routes removed — security: were public without auth */}
      <Route path="/about" element={<AboutPage />} />
      <Route path="*" element={<Navigate to="/" />} />
    </Routes>
    </PageSuspense>
  );
}

function SupportWidgetGate() {
  return <SupportWidget />;
}

function App() {
  return (
    <Router>
      <MobileNavProvider>
      <MuiThemeProvider theme={forgeCircleTheme}>
        <QueryClientProvider client={queryClient}>
          <AuthProvider>
            <RealtimeProvider>
              <NotificationProvider>
                <RoleplayProvider>
                  <ViewAsRoleProvider>
                  <ThemeProvider>
                    <AuthListener />
                    <SessionExpiryWatcher />
                    <ViewAsRoleBanner />
                    <ErrorBoundary>
                      <AppContent />
                    </ErrorBoundary>
                    <div
                      className="fixed bottom-4 right-4 z-[var(--fc-layer-popover)] flex items-end gap-2"
                      aria-label="Floating actions"
                      role="region"
                    >
                      <ThemePickerWidget />
                      <SupportWidgetGate />
                    </div>
                    <CookieConsentBanner />
                    <Toaster
                    position="top-right"
                    ariaLive="polite"
                    toastOptions={{
                      duration: 4000,
                      style: {
                        background: 'var(--fc-surface)',
                        color: 'var(--fc-text-heading)',
                      },
                      success: {
                        style: {
                          background: '#e6f7e6',
                          border: '1px solid #c3e6cb',
                        },
                      },
                      error: {
                        style: {
                          background: '#f8d7da',
                          border: '1px solid #f5c6cb',
                        },
                        duration: 5000,
                      },
                    }}
                  />
                  </ThemeProvider>
                  </ViewAsRoleProvider>
                </RoleplayProvider>
              </NotificationProvider>
            </RealtimeProvider>
          </AuthProvider>
        </QueryClientProvider>
      </MuiThemeProvider>
      </MobileNavProvider>
    </Router>
  );
}

export default App;
