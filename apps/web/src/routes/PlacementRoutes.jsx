import React, { lazy, Suspense } from 'react';
import { Route, Navigate, useParams } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureGate, FeatureUnavailable } from '../components/shared';

// Placement admin components
const AdminCompaniesPage = lazy(() => import('../components/Admin/placement/AdminCompaniesPage'));
const AdminCompanyDetailPage = lazy(() => import('../components/Admin/placement/AdminCompanyDetailPage'));
const AdminCompanyEditPage = lazy(() => import('../components/Admin/placement/AdminCompanyEditPage'));
const AdminCompanyCreatePage = lazy(() => import('../components/Admin/placement/AdminCompanyCreatePage'));
const AdminPlacementDrivesPage = lazy(() => import('../components/Admin/placement/AdminPlacementDrivesPage'));
const AdminPlacementDriveCreatePage = lazy(() => import('../components/Admin/placement/AdminPlacementDriveCreatePage'));
const AdminPlacementDriveDetailPage = lazy(() => import('../components/Admin/placement/AdminPlacementDriveDetailPage'));
const AdminPlacementDriveEditPage = lazy(() => import('../components/Admin/placement/AdminPlacementDriveEditPage'));
const AdminPlacementDriveCreateJobPage = lazy(() => import('../components/Admin/placement/AdminPlacementDriveCreateJobPage'));
const AdminPlacementDriveLinkJobsPage = lazy(() => import('../components/Admin/placement/AdminPlacementDriveLinkJobsPage'));
const AdminPlacementReportsPage = lazy(() => import('../components/Admin/placement/AdminPlacementReportsPage'));
const AdminReferralImpactPage = lazy(() => import('../components/Admin/placement/AdminReferralImpactPage'));
const AdminPlacementAuditTrailPage = lazy(() => import('../components/Admin/placement/AdminPlacementAuditTrailPage'));
const AdminJobApplicationEditPage = lazy(() => import('../components/Admin/placement/AdminJobApplicationEditPage'));
const OutcomeEvidenceCenterPage = lazy(() => import('../components/Admin/OutcomeEvidenceCenterPage'));
const PlacementFunnelChart = lazy(() => import('../components/Dashboard/PlacementFunnelChart'));
const AccreditationReportsPage = lazy(() => import('../components/Admin/AccreditationReportsPage'));

// Student / Alumni placement portal components
const StudentPlacementProfileSection = lazy(() => import('../components/Placement/StudentPlacementProfileSection'));
const StudentPlacementStatusSection = lazy(() => import('../components/Placement/StudentPlacementStatusSection'));
const StudentPlacementDrivesSection = lazy(() => import('../components/Placement/StudentPlacementDrivesSection'));
const StudentPlacementDriveDetail = lazy(() => import('../components/Placement/StudentPlacementDriveDetail'));

// FC-UI-05: Redirect scattered placement drive sub-routes to the tabbed workspace
// Preserves direct URLs by redirecting /admin/placement-drives/:id/eligibility → /admin/placement-drives/:id?tab=eligibility
const DriveTabRedirect = ({ tab }) => {
  const { id } = useParams();
  return <Navigate to={`/admin/placement-drives/${id}?tab=${tab}`} replace />;
};

// CIRCLE-1095: Dedicated placement funnel page wrapper
function PlacementFunnelPage() {
  return (
    <div className="p-4 md:p-6 max-w-5xl mx-auto">
      <h1 className="text-2xl font-bold text-slate-900 mb-1">Placement Funnel</h1>
      <p className="text-sm text-slate-600 mb-6">
        Track conversion rates across the placement pipeline: Applied → Screening → Shortlisted → Interviewed → Offered → Hired.
      </p>
      <PlacementFunnelChart />
    </div>
  );
}

/**
 * PlacementRoutes — placement drives, companies, and student placement portal routes.
 * Includes both the student/alumni placement portal and the admin placement management routes.
 */
export default function PlacementRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {/* Student / Alumni placement portal */}
      {isEnabled('placements_enabled') && (
        <>
          <Route path="/placement" element={<Navigate to="/placement/drives" replace />} />
          <Route path="/placement/drives" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementDrivesSection /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/placement/drives/:id" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementDriveDetail /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/placement/profile" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementProfileSection /></ErrorBoundary></ProtectedRoute>} />
          <Route path="/placement/status" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><StudentPlacementStatusSection /></ErrorBoundary></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('placements_enabled') && (
        <Route path="/placement/*" element={<FeatureUnavailable />} />
      )}

      {/* Phase 1-3: Placement Lite admin routes — gated by placements_enabled, not by admin_console tier */}
      {/* VULN-027: Company CRM routes additionally gated by company_crm_enabled */}
      <Route path="/admin/companies" element={<ProtectedRoute requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><FeatureGate flag="company_crm_enabled" title="Company CRM Unavailable" message="The Company CRM feature is not enabled for your tenant."><ErrorBoundary><AdminCompaniesPage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/companies/new" element={<ProtectedRoute requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><FeatureGate flag="company_crm_enabled" title="Company CRM Unavailable" message="The Company CRM feature is not enabled for your tenant."><ErrorBoundary><AdminCompanyCreatePage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/companies/:id" element={<ProtectedRoute requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><FeatureGate flag="company_crm_enabled" title="Company CRM Unavailable" message="The Company CRM feature is not enabled for your tenant."><ErrorBoundary><AdminCompanyDetailPage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/companies/:id/edit" element={<ProtectedRoute requiredPermission="manage:company_crm"><FeatureGate flag="placements_enabled"><FeatureGate flag="company_crm_enabled" title="Company CRM Unavailable" message="The Company CRM feature is not enabled for your tenant."><ErrorBoundary><AdminCompanyEditPage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDrivesPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives/new" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveCreatePage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives/:id" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveDetailPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives/:id/edit" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveEditPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives/:id/jobs/new" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveCreateJobPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-drives/:id/link-jobs" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminPlacementDriveLinkJobsPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/jobs/applications/:id" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminJobApplicationEditPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      {/* VULN-027: Placement reports route additionally gated by placement_reports_enabled */}
      <Route path="/admin/placement-reports/:id" element={<ProtectedRoute requiredPermission="view:placement_reports"><FeatureGate flag="placements_enabled"><FeatureGate flag="placement_reports_enabled" title="Placement Reports Unavailable" message="The Placement Reports feature is not enabled for your tenant."><ErrorBoundary><AdminPlacementReportsPage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />

      {/* FC-UI-05: Scattered drive sub-routes now redirect to the tabbed workspace */}
      <Route path="/admin/placement-drives/:id/eligibility" element={<DriveTabRedirect tab="eligibility" />} />
      <Route path="/admin/placement-drives/:id/applicants" element={<DriveTabRedirect tab="applicants" />} />
      <Route path="/admin/placement-drives/:id/interviews" element={<DriveTabRedirect tab="interviews" />} />

      {/* Phase 3B: Offers + Reports + Referrals */}
      <Route path="/admin/placement-drives/:id/offers" element={<DriveTabRedirect tab="offers" />} />
      <Route path="/admin/placement-drives/:id/reports" element={<DriveTabRedirect tab="reports" />} />
      <Route path="/admin/placement-referrals" element={<ProtectedRoute requiredPermission="manage:placement_drives"><FeatureGate flag="placements_enabled"><ErrorBoundary><AdminReferralImpactPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
      {/* VULN-027: Audit trail, funnel, and accreditation routes additionally gated by placement_reports_enabled */}
      <Route path="/admin/placement-audit-trail" element={<ProtectedRoute requiredPermission="view:placement_reports"><FeatureGate flag="placements_enabled"><FeatureGate flag="placement_reports_enabled" title="Placement Reports Unavailable" message="The Placement Reports feature is not enabled for your tenant."><ErrorBoundary><AdminPlacementAuditTrailPage /></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/placement-funnel" element={<ProtectedRoute requiredPermission="view:placement_reports"><FeatureGate flag="placements_enabled"><FeatureGate flag="placement_reports_enabled" title="Placement Reports Unavailable" message="The Placement Reports feature is not enabled for your tenant."><ErrorBoundary><Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading funnel...</div>}><PlacementFunnelPage /></Suspense></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />
      <Route path="/admin/accreditation-reports" element={<ProtectedRoute requiredPermission="view:placement_reports"><FeatureGate flag="placements_enabled"><FeatureGate flag="placement_reports_enabled" title="Placement Reports Unavailable" message="The Placement Reports feature is not enabled for your tenant."><ErrorBoundary><Suspense fallback={<div className="p-6 text-sm text-gray-600">Loading reports...</div>}><AccreditationReportsPage /></Suspense></ErrorBoundary></FeatureGate></FeatureGate></ProtectedRoute>} />

      {/* FC-OUTCOME-3B: Outcome Evidence Center is not gated by admin_console tier; placement officers need direct access */}
      <Route path="/admin/outcomes" element={<ProtectedRoute requiredPermission="view:placement_reports"><FeatureGate flag="outcome_evidence_center_enabled" tierBypassRoles={['admin', 'platform_owner', 'placement_officer']}><ErrorBoundary><OutcomeEvidenceCenterPage /></ErrorBoundary></FeatureGate></ProtectedRoute>} />
    </>
  );
}
