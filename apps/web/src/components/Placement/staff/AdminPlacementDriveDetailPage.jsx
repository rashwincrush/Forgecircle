/**
 * AdminPlacementDriveDetailPage — Placement drive workspace with tabs
 * FC-UI-05: Consolidated from summary+links to tabbed workspace.
 *
 * Tabs: Overview | Eligibility | Applicants | Interviews | Offers | Reports
 * Each tab embeds the existing sub-page component directly.
 * Create Job, Link Jobs, and Edit remain separate pages (complex forms).
 *
 * Old scattered routes redirect here with ?tab=... preserving direct URLs.
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link, useSearchParams } from 'react-router-dom';
import {
  BriefcaseIcon,
  UsersIcon,
  ClipboardDocumentListIcon,
  TrophyIcon,
  CheckCircleIcon,
  PlusIcon,
  LinkIcon,
  TrashIcon,
} from '@heroicons/react/24/outline';
import {
  fetchPlacementDrive,
  updatePlacementDrive,
  fetchPlacementDriveSummary,
  fetchDriveJobs,
  unlinkJobFromDrive,
  notifyStudentsDrivePublished,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { useAuth } from '../../../contexts/AuthContext';
import logger from '../../../utils/logger';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';
import {
  AdminPageHeader,
  StatusBadge,
  DetailField,
  StatCard,
  EmptyState,
} from './shared';
import { ConfirmationDialog } from '../../shared';
// Tab panel components (self-contained — use useParams to get drive id)
import AdminDriveEligibilityPage from './AdminDriveEligibilityPage';
import AdminDriveApplicantsPage from './AdminDriveApplicantsPage';
import AdminDriveInterviewsPage from './AdminDriveInterviewsPage';
import AdminDriveOffersPage from './AdminDriveOffersPage';
import AdminPlacementReportsPage from './AdminPlacementReportsPage';
import { usePermissions } from '../../../hooks/usePermissions';

const TABS = [
  { key: 'overview', label: 'Overview' },
  { key: 'eligibility', label: 'Eligibility' },
  { key: 'applicants', label: 'Applicants' },
  { key: 'interviews', label: 'Interviews' },
  { key: 'offers', label: 'Offers' },
  { key: 'reports', label: 'Reports' },
];

const VALID_TABS = TABS.map((t) => t.key);

export default function AdminPlacementDriveDetailPage() {
  const { id } = useParams();
  const [searchParams, setSearchParams] = useSearchParams();
  const { showSuccess, showError } = useNotification();
  const { isBlocked } = useAuth();
  const [drive, setDrive] = useState(null);
  const [summary, setSummary] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [publishing, setPublishing] = useState(false);
  const [confirmCancel, setConfirmCancel] = useState(false);
  const [confirmPublish, setConfirmPublish] = useState(false);
  const [confirmUnlink, setConfirmUnlink] = useState(null);

  // Tab state from URL query param
  const tabParam = searchParams.get('tab');
  const activeTab = VALID_TABS.includes(tabParam) ? tabParam : 'overview';

  const setTab = (key) => {
    const next = new URLSearchParams(searchParams);
    if (key === 'overview') {
      next.delete('tab');
    } else {
      next.set('tab', key);
    }
    setSearchParams(next, { replace: true });
  };

  const loadAll = useCallback(async () => {
    setLoading(true);
    const [driveRes, summaryRes, jobsRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchPlacementDriveSummary(id),
      fetchDriveJobs(id),
    ]);

    if (driveRes.error) {
      showError('Failed to load drive');
    } else {
      setDrive(driveRes.data);
    }

    if (summaryRes.error) {
      setSummary(null);
    } else {
      setSummary(summaryRes.data);
    }

    if (jobsRes.error) {
      showError('Failed to load linked jobs');
    } else {
      setJobs(jobsRes.data || []);
    }
    setLoading(false);
  }, [id, showError]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  // Save current drive to recently viewed in localStorage
  useEffect(() => {
    if (!drive) return;
    try {
      const raw = localStorage.getItem('fc_recent_drives');
      let existing = [];
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) existing = parsed;
      }
      const filtered = existing.filter((d) => d.id !== drive.id);
      const entry = {
        id: drive.id,
        title: drive.title,
        viewed_at: new Date().toISOString(),
      };
      const updated = [entry, ...filtered].slice(0, 10);
      localStorage.setItem('fc_recent_drives', JSON.stringify(updated));
    } catch {
      // ignore storage errors
    }
  }, [drive]);

  const handleStatusChange = async (status) => {
    setPublishing(true);
    const { error } = await updatePlacementDrive(id, { status });
    setPublishing(false);
    if (error) {
      showError(`Failed to update status: ${error.message}`);
    } else {
      showSuccess(`Drive status updated to ${status}`);
      // P1-5: Notify eligible students when drive is published — show error if notification fails
      if (status === 'open' && drive?.title) {
        try {
          const res = await notifyStudentsDrivePublished({ driveId: id, driveTitle: drive.title });
          if (res?.notified > 0) {
            showSuccess(`Notified ${res.notified} eligible students.`);
          } else {
            showError('Drive published but no eligible students were notified. Send manual notification.');
          }
        } catch (notifyErr) {
          showError('Drive published but student notification failed. Send manual notification.');
          logger.error('notifyStudentsDrivePublished failed:', notifyErr);
        }
      }
      loadAll();
    }
  };

  const handleUnlinkJob = async (jobId) => {
    const { error } = await unlinkJobFromDrive(jobId);
    if (error) {
      showError(`Failed to unlink job: ${error.message}`);
    } else {
      showSuccess('Job unlinked');
      loadAll();
    }
  };

  // RCA-A1 fix: Placement components must check isPlacementStaff, NOT isAdminLike.
  // Placement officers are NOT admins — they lack isAdminLike. Using isAdminLike
  // here would block placement officers from their own pages.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  if (!drive) {
    return (
      <div className="container mx-auto p-4">
        <EmptyState
          title="Drive not found"
          description="The placement drive you are looking for does not exist or has been removed."
          action={
            <Button asChild variant="outline">
              <Link to="/placement-staff/drives">Back to drives</Link>
            </Button>
          }
        />
      </div>
    );
  }

  const statusActions = (
    <div className="flex flex-wrap gap-2">
      {drive.status === 'draft' && (
        <Button
          onClick={() => setConfirmPublish(true)}
          disabled={publishing}
          className="bg-green-600 hover:bg-green-700"
        >
          <CheckCircleIcon className="w-4 h-4 mr-1" />
          Publish
        </Button>
      )}
      {drive.status === 'open' && (
        <Button
          onClick={() => handleStatusChange('closed')}
          disabled={publishing}
        >
          Close
        </Button>
      )}
      {(drive.status === 'draft' || drive.status === 'open') && (
        <Button
          onClick={() => setConfirmCancel(true)}
          disabled={publishing}
          variant="destructive"
        >
          Cancel
        </Button>
      )}
    </div>
  );

  const formatDate = (date) => {
    if (!date) return '—';
    return new Date(date).toLocaleString(undefined, {
      dateStyle: 'medium',
      timeStyle: 'short',
    });
  };

  // ─── Tab bar ───
  const tabBar = (
    <div className="border-b border-gray-200" role="tablist" aria-label="Drive workspace tabs">
      <nav className="flex gap-1 overflow-x-auto -mb-px" aria-label="Tabs">
        {TABS.map((t) => {
          const isActive = activeTab === t.key;
          return (
            <button
              key={t.key}
              role="tab"
              aria-selected={isActive}
              onClick={() => setTab(t.key)}
              className={`whitespace-nowrap px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
                isActive
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
              data-testid={`drive-tab-${t.key}`}
            >
              {t.label}
            </button>
          );
        })}
      </nav>
    </div>
  );

  // ─── Overview tab content (inline) ───
  const overviewContent = (
    <div className="flex flex-col lg:flex-row gap-6">
      {/* Main column */}
      <div className="flex-1 min-w-0 space-y-6">
        <Card>
          <CardHeader>
            <CardTitle>Drive Overview</CardTitle>
            <CardDescription>Key details about this placement drive.</CardDescription>
          </CardHeader>
          <CardContent>
            <dl className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
              <DetailField label="Title" value={drive.title} testId="drive-title" />
              <DetailField label="Company" value={drive.companies?.name} />
              <DetailField label="Academic Year" value={drive.academic_year} />
              <DetailField label="Season" value={drive.season ? drive.season.charAt(0).toUpperCase() + drive.season.slice(1) : '—'} />
              <DetailField label="Drive Type" value={drive.drive_type ? drive.drive_type.charAt(0).toUpperCase() + drive.drive_type.slice(1) : '—'} />
              <DetailField label="Status" value={<StatusBadge status={drive.status} />} />
              <DetailField label="Opens At" value={formatDate(drive.open_at)} />
              <DetailField label="Closes At" value={formatDate(drive.close_at)} />
              <DetailField label="Description" value={drive.description} />
            </dl>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Linked Jobs</CardTitle>
            <CardDescription>Jobs associated with this drive.</CardDescription>
          </CardHeader>
          <CardContent>
            {jobs.length === 0 ? (
              <EmptyState
                title="No jobs linked yet"
                description="Create a new job or link existing jobs to start accepting applications."
                action={
                  <div className="flex flex-wrap justify-center gap-2">
                    <Button asChild size="sm">
                      <Link to={`/placement-staff/drives/${id}/jobs/new`}>
                        <PlusIcon className="w-4 h-4 mr-1" />
                        Create Job
                      </Link>
                    </Button>
                    <Button asChild variant="outline" size="sm">
                      <Link to={`/placement-staff/drives/${id}/link-jobs`}>
                        <LinkIcon className="w-4 h-4 mr-1" />
                        Link Jobs
                      </Link>
                    </Button>
                  </div>
                }
              />
            ) : (
              <ul className="divide-y divide-gray-100">
                {jobs.map((job) => (
                  <li
                    key={job.id}
                    data-job-id={job.id}
                    className="py-4 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
                  >
                    <div className="min-w-0">
                      <div className="text-sm font-semibold text-gray-900 truncate">{job.title}</div>
                      <div className="text-xs text-gray-500 mt-0.5 flex flex-wrap items-center gap-2">
                        <span>{job.company_name || drive.companies?.name || 'No company'}</span>
                        <span className="w-1 h-1 rounded-full bg-gray-300"></span>
                        <StatusBadge status={job.status} />
                      </div>
                    </div>
                    <Button
                      onClick={() => setConfirmUnlink(job)}
                      variant="ghost"
                      size="sm"
                      className="text-red-600 hover:text-red-700 hover:bg-red-50 self-start"
                    >
                      <TrashIcon className="w-4 h-4 mr-1" />
                      Remove
                    </Button>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>

      {/* Sidebar */}
      <div className="w-full lg:w-80 xl:w-96 space-y-6">
        <Card>
          <CardHeader>
            <CardTitle>Drive Actions</CardTitle>
            <CardDescription>Manage this drive.</CardDescription>
          </CardHeader>
          <CardContent className="space-y-2">
            <div className="flex flex-wrap gap-2">
              <Button asChild variant="outline" size="sm" data-testid="drive-create-job">
                <Link to={`/placement-staff/drives/${id}/jobs/new`}>
                  <PlusIcon className="w-4 h-4 mr-1" />
                  Create Job
                </Link>
              </Button>
              <Button asChild variant="outline" size="sm" data-testid="drive-link-jobs">
                <Link to={`/placement-staff/drives/${id}/link-jobs`}>
                  <LinkIcon className="w-4 h-4 mr-1" />
                  Link Jobs
                </Link>
              </Button>
            </div>
          </CardContent>
        </Card>

        {summary && (
          <Card>
            <CardHeader>
              <CardTitle>Drive Summary</CardTitle>
              <CardDescription>Application pipeline at a glance.</CardDescription>
            </CardHeader>
            <CardContent>
              <div className="grid grid-cols-2 gap-3">
                <StatCard
                  label="Jobs"
                  value={summary.total_jobs || 0}
                  icon={<BriefcaseIcon className="w-5 h-5" />}
                />
                <StatCard
                  label="Applications"
                  value={summary.total_applications || 0}
                  icon={<ClipboardDocumentListIcon className="w-5 h-5" />}
                />
                <StatCard
                  label="Shortlisted"
                  value={summary.shortlisted || 0}
                  icon={<UsersIcon className="w-5 h-5" />}
                />
                <StatCard
                  label="Offers"
                  value={summary.offers || 0}
                  icon={<TrophyIcon className="w-5 h-5" />}
                />
                <StatCard
                  label="Hired"
                  value={summary.hired || 0}
                  icon={<TrophyIcon className="w-5 h-5" />}
                />
              </div>
            </CardContent>
          </Card>
        )}
      </div>
    </div>
  );

  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-gray-900 mb-2">Access restricted</h2>
          <p className="text-sm text-gray-500">Your account is currently restricted. Please contact an administrator for assistance.</p>
        </div>
      </div>
    );
  }

  return (
    <div className="container mx-auto p-4 space-y-6">
      <AdminPageHeader
        title={drive.title}
        subtitle={`${drive.companies?.name || 'No company'} • ${drive.academic_year || 'No academic year'} • ${drive.season ? drive.season.charAt(0).toUpperCase() + drive.season.slice(1) : 'No season'}`}
        backTo="/placement-staff/drives"
        backLabel="Back to drives"
        statusComponent={<StatusBadge status={drive.status} />}
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <Button asChild variant="outline">
              <Link to={`/placement-staff/drives/${id}/edit`}>Edit</Link>
            </Button>
            {statusActions}
          </div>
        }
      />

      {tabBar}

      {/* Tab content */}
      <div role="tabpanel" data-testid={`drive-panel-${activeTab}`}>
        {activeTab === 'overview' && overviewContent}
        {activeTab === 'eligibility' && <AdminDriveEligibilityPage embedded />}
        {activeTab === 'applicants' && <AdminDriveApplicantsPage embedded />}
        {activeTab === 'interviews' && <AdminDriveInterviewsPage embedded />}
        {activeTab === 'offers' && <AdminDriveOffersPage embedded />}
        {activeTab === 'reports' && <AdminPlacementReportsPage embedded />}
      </div>

      {/* Cancel Drive Confirmation */}
      <ConfirmationDialog
        isOpen={confirmCancel}
        onClose={() => setConfirmCancel(false)}
        onConfirm={async () => {
          await handleStatusChange('cancelled');
          setConfirmCancel(false);
        }}
        title="Cancel Drive"
        description="This will cancel the placement drive. Students will no longer be able to apply. This action cannot be undone."
        confirmText="Cancel Drive"
        variant="danger"
        loading={publishing}
      />

      {/* Publish Drive Confirmation */}
      <ConfirmationDialog
        isOpen={confirmPublish}
        onClose={() => setConfirmPublish(false)}
        onConfirm={async () => {
          await handleStatusChange('open');
          setConfirmPublish(false);
        }}
        title="Publish Drive"
        description="This will make the drive visible to eligible students. They will be able to start applying immediately."
        confirmText="Publish Drive"
        variant="warning"
        loading={publishing}
      />

      {/* Unlink Job Confirmation */}
      <ConfirmationDialog
        isOpen={!!confirmUnlink}
        onClose={() => setConfirmUnlink(null)}
        onConfirm={async () => {
          await handleUnlinkJob(confirmUnlink.id);
          setConfirmUnlink(null);
        }}
        title="Unlink Job"
        description="This will remove the job from this placement drive. Students applying through this drive will no longer see this job."
        confirmText="Unlink Job"
        variant="danger"
        itemName={confirmUnlink?.title}
      />
    </div>
  );
}
