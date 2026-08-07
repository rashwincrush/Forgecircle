import React, { lazy, Suspense, useState, useEffect } from 'react';
import { Route, Navigate, Link, useLocation, useParams } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import { useFeatureFlags, useEntitledFeatures } from '../hooks/usePayments';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import AdminGate from '../components/Admin/AdminGate';
import InstituteAdminGate from '../components/Admin/InstituteAdminGate';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// RCA-Eagle fix: Preserve query params and hash on backward-compat redirects.
// React Router's <Navigate to="string"> strips query params and hash by default.
// This helper reads the current location and appends search + hash to the target.
function PlacementRedirect({ to }) {
  const location = useLocation();
  const target = `${to}${location.search || ''}${location.hash || ''}`;
  return <Navigate to={target} replace />;
}

// F-T2-03 fix: Proper param-preserving redirect for /admin/support/:ticketId → /support/tickets/:ticketId
// PlacementRedirect doesn't interpolate route params, so we need a dedicated component with useParams.
function SupportTicketRedirect() {
  const { ticketId } = useParams();
  const location = useLocation();
  const target = `/support/tickets/${ticketId}${location.search || ''}${location.hash || ''}`;
  return <Navigate to={target} replace />;
}

// Admin feature components
const Analytics = lazy(() => import('../components/Admin/Analytics'));
const AdminNarrativeCard = lazy(() => import('../components/Admin/AdminNarrativeCard'));
const AdminSettings = lazy(() => import('../components/Admin/AdminSettings'));
const AdminUsersPage = lazy(() => import('../components/Admin/users/AdminUsersPage'));
const SuperAdminPanel = lazy(() => import('../components/Admin/SuperAdminPanel'));
const FeatureCoverageConsole = lazy(() => import('../components/Admin/FeatureCoverageConsole'));
const ActivityLogs = lazy(() => import('../components/Admin/ActivityLogs'));
const CSVImportExport = lazy(() => import('../components/Admin/CSVImportExport'));
const ProfileTemplatePreview = lazy(() => import('../components/Admin/ProfileTemplatePreview'));
const EventFeedbackReport = lazy(() => import('../components/Admin/EventFeedbackReport'));
const AdminMentorApprovals = lazy(() => import('../components/Mentorship/AdminMentorApprovals.js'));
const DirectoryModerationQueue = lazy(() => import('../components/Admin/directory/DirectoryModerationQueue'));
const DataVerificationDashboard = lazy(() => import('../components/Admin/DataVerificationDashboard.jsx'));
const DataTools = lazy(() => import('../components/Admin/DataTools.jsx'));
const AdminGroupsPage = lazy(() => import('../pages/AdminGroupsPage'));
const PaymentVerificationQueue = lazy(() => import('../components/Admin/PaymentVerificationQueue.jsx'));
const CampaignReviewQueue = lazy(() => import('../components/Admin/CampaignReviewQueue.jsx'));
const EmailTemplateManager = lazy(() => import('../components/Admin/email/EmailTemplateManager'));
const EmailTemplateEditor = lazy(() => import('../components/Admin/email/EmailTemplateEditor'));
const AdminSupportQueue = lazy(() => import('../components/Admin/support').then(m => ({ default: m.AdminSupportQueue })));
const AdminSupportTicketDetail = lazy(() => import('../components/Admin/support').then(m => ({ default: m.AdminSupportTicketDetail })));
const TenantAccessRequestsPage = lazy(() => import('../components/Support/TenantAccessRequestsPage'));
const SupportViewAsPage = lazy(() => import('../components/Support/SupportViewAsPage'));
const SupportReportsDashboard = lazy(() => import('../pages/SupportReportsDashboard'));
const AdminWorklistPage = lazy(() => import('../pages/AdminWorklistPage'));
const AdminNotificationAnalytics = lazy(() => import('../components/Admin/AdminNotificationAnalytics'));
const AdminBreachWorkflow = lazy(() => import('../components/Admin/AdminBreachWorkflow'));
const InviteUsersPage = lazy(() => import('../components/Admin/InviteUsersPageNew'));
const AdminNewsPage = lazy(() => import('../pages/AdminNewsPage'));
const AdminAlumniGivingPage = lazy(() => import('../pages/AdminAlumniGivingPage'));
const FounderCockpit = lazy(() => import('../components/Founder/FounderCockpit'));
const PlatformDashboard = lazy(() => import('../components/Platform/PlatformDashboard'));
const PlatformPackagesPage = lazy(() => import('../components/Platform/PlatformPackagesPage'));
const PlatformUsersPage = lazy(() => import('../components/Platform/PlatformUsersPage'));
const TenantSetupWizard = lazy(() => import('../components/Platform/TenantSetupWizard'));
const TenantListPage = lazy(() => import('../components/Platform/TenantListPage'));
const TenantDetailPage = lazy(() => import('../components/Platform/TenantDetailPage'));
const TemplateStudio = lazy(() => import('../components/Platform/TemplateStudio'));
const SandboxAnalyticsDashboard = lazy(() => import('../components/Platform/SandboxAnalyticsDashboard'));
const PlatformSettings = lazy(() => import('../components/Platform/PlatformSettings'));
const PlatformHealthDashboard = lazy(() => import('../components/Platform/PlatformHealthDashboard'));

// Implementation Officer, CSM, AM role dashboards (FSRD Batch 2-4, 2026-08-01)
const ImplementationDashboard = lazy(() => import('../components/Implementation/ImplementationDashboard'));
const OnboardingQueue = lazy(() => import('../components/Implementation/OnboardingQueue'));
const OnboardingCaseDetail = lazy(() => import('../components/Implementation/OnboardingCaseDetail'));
const CustomerSuccessDashboard = lazy(() => import('../components/CustomerSuccess/CustomerSuccessDashboard'));
const TenantHealthPage = lazy(() => import('../components/CustomerSuccess/TenantHealthPage'));
const QBRSessions = lazy(() => import('../components/CustomerSuccess/QBRSessions'));
const EngagementMetrics = lazy(() => import('../components/CustomerSuccess/EngagementMetrics'));
const AccountManagementDashboard = lazy(() => import('../components/AccountManagement/AccountManagementDashboard'));
const RenewalsPipeline = lazy(() => import('../components/AccountManagement/RenewalsPipeline'));
const ExpansionOpportunities = lazy(() => import('../components/AccountManagement/ExpansionOpportunities'));
const ContractsManagement = lazy(() => import('../components/AccountManagement/ContractsManagement'));
const NRRSnapshots = lazy(() => import('../components/AccountManagement/NRRSnapshots'));

/**
 * AdminCatchAll — handles unmatched /admin/* routes.
 * - While auth/flags are loading: show a loading spinner (don't redirect yet)
 * - Once resolved: redirect to /dashboard (specific admin routes handle their own access)
 * This prevents non-admin users from seeing "Feature Unavailable" and prevents
 * admin users from being redirected before the admin routes have a chance to render.
 */
function AdminCatchAll() {
  const { loading: authLoading } = useAuth();
  const { isLoading: flagsLoading } = useFeatureFlags();
  const { isLoading: entLoading } = useEntitledFeatures();

  const [ready, setReady] = useState(false);
  const [redirecting, setRedirecting] = useState(false);
  useEffect(() => {
    setReady(true);
  }, []);

  // F-T1-02 fix: setTimeout moved into useEffect to prevent re-scheduling on every re-render.
  useEffect(() => {
    if (redirecting) return;
    const timer = setTimeout(() => setRedirecting(true), 3000);
    return () => clearTimeout(timer);
  }, [redirecting]);

  // Wait for auth, feature flags, and entitlements to resolve
  const isResolving = authLoading || flagsLoading || entLoading || !ready;

  if (isResolving) {
    return (
      <div className="min-h-screen bg-white flex items-center justify-center">
        <div className="text-center">
          <div className="w-16 h-16 bg-[var(--fc-primary)] rounded-lg flex items-center justify-center shadow-lg mb-4 mx-auto animate-pulse">
            <span className="text-white font-bold text-xl">FC</span>
          </div>
          <div className="text-gray-600 text-lg mb-2">Loading...</div>
        </div>
      </div>
    );
  }

  // For admin/platform_owner: if admin_console_enabled is true, the specific routes
  // should have matched. If we're here, either the flag is false or the route doesn't exist.
  // For non-admin: always redirect to dashboard.
  // Show a brief "Page not found" message before redirecting.
  if (redirecting) {
    return <Navigate to="/dashboard" replace />;
  }
  return (
    <div className="min-h-screen bg-white flex items-center justify-center">
      <div className="text-center max-w-md px-6">
        <h2 className="text-2xl font-bold text-gray-900 mb-2">Page not found</h2>
        <p className="text-gray-600 mb-6">
          The admin page you're looking for doesn't exist or may have been moved.
        </p>
        <Link
          to="/dashboard"
          className="inline-flex items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)]"
        >
          Return to Dashboard
        </Link>
        <p className="mt-4 text-xs text-gray-400">Redirecting automatically…</p>
      </div>
    </div>
  );
}

/**
 * AdminRoutes — admin console, user management, and internal tooling routes.
 * Includes admin_console_enabled, content_reports_enabled, and support_assistant_enabled gated routes,
 * plus the founder cockpit and admin catch-all.
 */
export default function AdminRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {/* Legacy admin routes — redirect to new /platform paths (Epic 2 Phase 7) */}
      <Route path="/admin/tenants" element={<Navigate to="/platform/tenants" replace />} />
      <Route path="/admin/tenants/new" element={<Navigate to="/platform/tenants/new" replace />} />
      <Route path="/admin/packages" element={<Navigate to="/platform/packages" replace />} />
      <Route path="/admin/platform-users" element={<Navigate to="/platform/users" replace />} />
      <Route path="/admin/feature-coverage" element={<Navigate to="/platform/feature-coverage" replace />} />
      <Route path="/admin/package-builder" element={<Navigate to="/platform/packages" replace />} />
      <Route path="/admin/super-admin" element={<Navigate to="/platform/access-control" replace />} />
      {/* Legacy invitation route — redirect to canonical /admin/invites */}
      <Route path="/admin/invitations" element={<Navigate to="/admin/invites" replace />} />

      {/* RCA-A4: Backward-compat redirects for placement routes renamed from /admin/* to /placement-staff/*
          These keep old bookmarks working for one release cycle. Safe to remove after 2026-09-04.
          RCA-Eagle fix: Using PlacementRedirect to preserve query params and hash fragments. */}
      <Route path="/admin/companies" element={<PlacementRedirect to="/placement-staff/companies" />} />
      <Route path="/admin/companies/new" element={<PlacementRedirect to="/placement-staff/companies/new" />} />
      <Route path="/admin/companies/:id" element={<PlacementRedirect to="/placement-staff/companies/:id" />} />
      <Route path="/admin/companies/:id/edit" element={<PlacementRedirect to="/placement-staff/companies/:id/edit" />} />
      <Route path="/admin/placement-drives" element={<PlacementRedirect to="/placement-staff/drives" />} />
      <Route path="/admin/placement-drives/new" element={<PlacementRedirect to="/placement-staff/drives/new" />} />
      <Route path="/admin/placement-drives/:id" element={<PlacementRedirect to="/placement-staff/drives/:id" />} />
      <Route path="/admin/placement-drives/:id/edit" element={<PlacementRedirect to="/placement-staff/drives/:id/edit" />} />
      <Route path="/admin/placement-drives/:id/jobs/new" element={<PlacementRedirect to="/placement-staff/drives/:id/jobs/new" />} />
      <Route path="/admin/placement-drives/:id/link-jobs" element={<PlacementRedirect to="/placement-staff/drives/:id/link-jobs" />} />
      <Route path="/admin/placement-drives/:id/eligibility" element={<PlacementRedirect to="/placement-staff/drives/:id/eligibility" />} />
      <Route path="/admin/placement-drives/:id/applicants" element={<PlacementRedirect to="/placement-staff/drives/:id/applicants" />} />
      <Route path="/admin/placement-drives/:id/interviews" element={<PlacementRedirect to="/placement-staff/drives/:id/interviews" />} />
      <Route path="/admin/placement-drives/:id/offers" element={<PlacementRedirect to="/placement-staff/drives/:id/offers" />} />
      <Route path="/admin/placement-drives/:id/reports" element={<PlacementRedirect to="/placement-staff/drives/:id/reports" />} />
      <Route path="/admin/jobs/applications/:id" element={<PlacementRedirect to="/placement-staff/jobs/applications/:id" />} />
      <Route path="/admin/placement-reports/:id" element={<PlacementRedirect to="/placement-staff/reports/:id" />} />
      <Route path="/admin/placement-referrals" element={<PlacementRedirect to="/placement-staff/referrals" />} />
      <Route path="/admin/placement-audit-trail" element={<PlacementRedirect to="/placement-staff/audit-trail" />} />
      <Route path="/admin/placement-funnel" element={<PlacementRedirect to="/placement-staff/funnel" />} />
      <Route path="/admin/accreditation-reports" element={<PlacementRedirect to="/placement-staff/accreditation-reports" />} />
      <Route path="/admin/outcomes" element={<PlacementRedirect to="/placement-staff/outcomes" />} />

      {/* Admin Console routes */}
      {isEnabled('admin_console_enabled') && (
        <>
          <Route path="/admin/worklist" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminWorklistPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/analytics" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><Analytics /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/users" element={<ProtectedRoute requiredPermission="tenant.members.manage"><AdminGate><ErrorBoundary><AdminUsersPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/activity-logs" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><ActivityLogs /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/settings" element={<ProtectedRoute requiredPermission="tenant.settings.manage"><InstituteAdminGate><ErrorBoundary><AdminSettings /></ErrorBoundary></InstituteAdminGate></ProtectedRoute>} />
          <Route path="/admin/invites" element={<ProtectedRoute requiredAnyPermission={['platform.users.invite', 'tenant.members.manage']}><AdminGate><ErrorBoundary><InviteUsersPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/csv" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><CSVImportExport /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/profile-template/:discipline" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><ProfileTemplatePreview /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/data-tools" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><DataTools /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/events/:id/feedback" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><EventFeedbackReport /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/mentor-approvals" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><AdminMentorApprovals /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/directory/moderation" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><DirectoryModerationQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/verify" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><DataVerificationDashboard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/groups" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminGroupsPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/email-templates" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><InstituteAdminGate><ErrorBoundary><EmailTemplateManager /></ErrorBoundary></InstituteAdminGate></ProtectedRoute>} />
          <Route path="/admin/email-templates/new" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><InstituteAdminGate><ErrorBoundary><EmailTemplateEditor /></ErrorBoundary></InstituteAdminGate></ProtectedRoute>} />
          <Route path="/admin/email-templates/:id" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><InstituteAdminGate><ErrorBoundary><EmailTemplateEditor /></ErrorBoundary></InstituteAdminGate></ProtectedRoute>} />
          <Route path="/admin/payments" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><PaymentVerificationQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/campaigns" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><CampaignReviewQueue /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/alumni-giving" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminAlumniGivingPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/alumni-giving/verification" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminAlumniGivingPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/notifications" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminNotificationAnalytics /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/insights" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><div className="max-w-3xl mx-auto p-6"><h1 className="text-2xl font-semibold mb-6">Institutional Insights</h1><AdminNarrativeCard /></div></ErrorBoundary></AdminGate></ProtectedRoute>} />
          {/* F-T1-01 fix: Removed dead /admin/super-admin and /admin/package-builder routes.
              These were shadowed by legacy redirects at lines 156-157 (outside the feature flag block).
              The canonical paths are /platform/access-control and /platform/packages. */}
          <Route path="/admin/news" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminNewsPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/breach" element={<ProtectedRoute requiredPermission="admin.console.access"><AdminGate><ErrorBoundary><AdminBreachWorkflow /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          {/* F-T2-03 fix: Moved /admin/access-requests to /support/access-requests.
              platform_support is NOT admin-level, so this route must NOT use /admin/ prefix.
              Backward-compat redirect kept for one release cycle. */}
          <Route path="/admin/access-requests" element={<Navigate to="/support/access-requests" replace />} />
        </>
      )}

      {/* Content Reports routes — gated by content_reports_enabled, not admin_console tier */}
      {isEnabled('content_reports_enabled') && (
        <>
          <Route path="/admin/reports" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><SupportReportsDashboard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/messaging" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><Navigate to="/admin/reports" replace /></ErrorBoundary></AdminGate></ProtectedRoute>} />
          <Route path="/admin/feedback" element={<ProtectedRoute requiredPermission="tenant.content.moderate"><AdminGate><ErrorBoundary><Navigate to="/admin/reports" replace /></ErrorBoundary></AdminGate></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('content_reports_enabled') && (
        <>
          <Route path="/admin/reports" element={<FeatureUnavailable />} />
          <Route path="/admin/messaging" element={<Navigate to="/admin/reports" replace />} />
          <Route path="/admin/feedback" element={<Navigate to="/admin/reports" replace />} />
        </>
      )}

      {/* F-T2-03 fix: Moved /admin/support/* to /support/* — platform_support is NOT admin-level.
          Backward-compat redirects kept for one release cycle. */}
      <Route path="/admin/support" element={<Navigate to="/support/tickets" replace />} />
      <Route path="/admin/support/:ticketId" element={<SupportTicketRedirect />} />
      <Route path="/admin/support/view-as" element={<Navigate to="/support/view-as" replace />} />

      {/* Support queue routes — gated by support_assistant_enabled, not admin_console tier.
          RC-4 fix (2026-08-02): Changed requiredPermission from 'admin.console.access' to
          'platform.support.access' so platform_support role can access its own home dashboard.
          F-T2-03 fix (2026-08-06): Moved from /admin/support/* to /support/* per route naming convention. */}
      {isEnabled('support_assistant_enabled') && (
        <>
          <Route path="/support/tickets" element={<ProtectedRoute requiredPermission="platform.support.access" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><AdminSupportQueue /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/support/tickets/:ticketId" element={<ProtectedRoute requiredPermission="platform.support.access" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><AdminSupportTicketDetail /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/support/view-as" element={<ProtectedRoute requiredPermission="platform.impersonation.start" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><SupportViewAsPage /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/support/access-requests" element={<ProtectedRoute requiredPermission="platform.support.access" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><TenantAccessRequestsPage /></ErrorBoundary></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('support_assistant_enabled') && (
        <>
          <Route path="/support/tickets" element={<FeatureUnavailable />} />
          <Route path="/support/tickets/:ticketId" element={<FeatureUnavailable />} />
        </>
      )}

      {/* Implementation Officer hub — gated by platform.tenants.manage.io.
          IO manages tenant onboarding sessions. NOT wrapped in AdminGate.
          FSRD Batch 2 (2026-08-01): Role-exclusive routes for implementation_officer.
          Permission split (2026-08-05): platform.tenants.manage → platform.tenants.manage.io */}
      <Route path="/implementation" element={<ProtectedRoute requiredPermission="platform.tenants.manage.io" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><ImplementationDashboard /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/implementation/onboarding" element={<ProtectedRoute requiredPermission="platform.tenants.manage.io" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><OnboardingQueue /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/implementation/onboarding/:sessionId" element={<ProtectedRoute requiredPermission="platform.tenants.manage.io" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><OnboardingCaseDetail /></ErrorBoundary></ProtectedRoute>} />

      {/* Customer Success Manager hub — gated by platform.tenants.manage.csm.
          CSM manages tenant health, renewals, QBRs. NOT wrapped in AdminGate.
          FSRD Batch 3 (2026-08-01): Role-exclusive routes for customer_success_manager.
          Permission split (2026-08-05): platform.tenants.manage → platform.tenants.manage.csm */}
      <Route path="/customer-success" element={<ProtectedRoute requiredPermission="platform.tenants.manage.csm" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><CustomerSuccessDashboard /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/customer-success/health" element={<ProtectedRoute requiredPermission="platform.tenants.manage.csm" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><TenantHealthPage /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/customer-success/renewals" element={<ProtectedRoute requiredPermission="platform.tenants.manage.csm" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><RenewalsPipeline /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/customer-success/qbrs" element={<ProtectedRoute requiredPermission="platform.tenants.manage.csm" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><QBRSessions /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/customer-success/engagement" element={<ProtectedRoute requiredPermission="platform.tenants.manage.csm" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><EngagementMetrics /></ErrorBoundary></ProtectedRoute>} />

      {/* Account Manager hub — gated by platform.tenants.manage.am.
          AM manages renewals pipeline, expansion, contracts. NOT wrapped in AdminGate.
          FSRD Batch 4 (2026-08-01): Role-exclusive routes for account_manager.
          Permission split (2026-08-05): platform.tenants.manage → platform.tenants.manage.am */}
      <Route path="/account-management" element={<ProtectedRoute requiredPermission="platform.tenants.manage.am" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><AccountManagementDashboard /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/account-management/renewals" element={<ProtectedRoute requiredPermission="platform.tenants.manage.am" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><RenewalsPipeline /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/account-management/expansion" element={<ProtectedRoute requiredPermission="platform.tenants.manage.am" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><ExpansionOpportunities /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/account-management/contracts" element={<ProtectedRoute requiredPermission="platform.tenants.manage.am" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><ContractsManagement /></ErrorBoundary></ProtectedRoute>} />
      <Route path="/account-management/nrr" element={<ProtectedRoute requiredPermission="platform.tenants.manage.am" skipApprovalCheck skipOnboardingCheck><ErrorBoundary><NRRSnapshots /></ErrorBoundary></ProtectedRoute>} />

      {/* Platform Operations hub — super-admin and platform staff */}
      <Route
        path="/platform"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading platform dashboard...</div>}>
                  <PlatformDashboard />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/tenants"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading tenants...</div>}>
                  <TenantListPage />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/tenants/:id"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading tenant...</div>}>
                  <TenantDetailPage />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/tenants/new"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading tenant wizard...</div>}>
                  <TenantSetupWizard />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/packages"
        element={
          <ProtectedRoute requiredPermission="platform.packages.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading packages...</div>}>
                  <PlatformPackagesPage />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/template-studio"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading template studio...</div>}>
                  <TemplateStudio />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/health"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading health dashboard...</div>}>
                  <PlatformHealthDashboard />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/users"
        element={
          <ProtectedRoute requiredPermission="platform.users.invite">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading users...</div>}>
                  <PlatformUsersPage />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/feature-coverage"
        element={
          <ProtectedRoute requiredPermission="platform.packages.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading feature coverage...</div>}>
                  <FeatureCoverageConsole />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/sandbox-analytics"
        element={
          <ProtectedRoute requiredPermission="platform.tenants.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading sandbox analytics...</div>}>
                  <SandboxAnalyticsDashboard />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/settings"
        element={
          <ProtectedRoute requiredPermission="platform.settings.manage">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading platform settings...</div>}>
                  <PlatformSettings />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      <Route
        path="/platform/access-control"
        element={
          <ProtectedRoute requiredPermission="platform.security.alert">
              <ErrorBoundary>
                <Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading access control...</div>}>
                  <SuperAdminPanel />
                </Suspense>
              </ErrorBoundary>
          </ProtectedRoute>
        }
      />

      {/* Founder QA Cockpit — internal testing tool, platform_owner only.
          RC-7 fix (2026-08-02): Changed requiredPermission from 'platform.tenants.manage'
          (which 5 platform roles have) to 'platform.roleplay.swap' (which only
          platform_owner has). This prevents CSM, AM, IO, and platform_admin from
          accessing this dev tool in production. */}
      <Route
        path="/founder-cockpit"
        element={
          <ProtectedRoute requiredPermission="platform.roleplay.swap">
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

      {/* Platform catch-all: redirect any unmatched /platform/* to /platform.
          Specific platform routes above handle their own access via ProtectedRoute.
          Uses loading-aware component so platform users aren't redirected before flags resolve. */}
      <Route path="/platform/*" element={<PlatformCatchAll />} />
    </>
  );
}

/**
 * PlatformCatchAll — handles unmatched /platform/* routes.
 * - While auth/flags are loading: show a loading spinner
 * - Once resolved: redirect to /platform (the platform dashboard)
 * This prevents platform users from being redirected to /dashboard for unknown /platform/* URLs.
 */
function PlatformCatchAll() {
  const { loading: authLoading } = useAuth();
  const { isLoading: flagsLoading } = useFeatureFlags();
  const { isLoading: entLoading } = useEntitledFeatures();

  const [ready, setReady] = useState(false);
  const [redirecting, setRedirecting] = useState(false);
  useEffect(() => {
    setReady(true);
  }, []);

  // F-T1-02 fix: setTimeout moved into useEffect to prevent re-scheduling on every re-render.
  useEffect(() => {
    if (redirecting) return;
    const timer = setTimeout(() => setRedirecting(true), 3000);
    return () => clearTimeout(timer);
  }, [redirecting]);

  const isResolving = authLoading || flagsLoading || entLoading || !ready;

  if (isResolving) {
    return (
      <div className="min-h-screen bg-white flex items-center justify-center">
        <div className="text-center">
          <div className="w-16 h-16 bg-[var(--fc-primary)] rounded-lg flex items-center justify-center shadow-lg mb-4 mx-auto animate-pulse">
            <span className="text-white font-bold text-xl">FC</span>
          </div>
          <div className="text-gray-600 text-lg mb-2">Loading...</div>
        </div>
      </div>
    );
  }

  // Show a brief "Page not found" message before redirecting to /platform.
  if (redirecting) {
    return <Navigate to="/platform" replace />;
  }
  return (
    <div className="min-h-screen bg-white flex items-center justify-center">
      <div className="text-center max-w-md px-6">
        <h2 className="text-2xl font-bold text-gray-900 mb-2">Page not found</h2>
        <p className="text-gray-600 mb-6">
          The platform page you're looking for doesn't exist or may have been moved.
        </p>
        <Link
          to="/platform"
          className="inline-flex items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)]"
        >
          Return to Platform
        </Link>
        <p className="mt-4 text-xs text-gray-400">Redirecting automatically…</p>
      </div>
    </div>
  );
}
