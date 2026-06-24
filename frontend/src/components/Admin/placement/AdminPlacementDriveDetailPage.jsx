/**
 * AdminPlacementDriveDetailPage — Placement drive detail + summary
 * FADOS V4 Phase 1
 */

import React, { useEffect, useState, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  fetchPlacementDrive,
  updatePlacementDrive,
  fetchPlacementDriveSummary,
  fetchDriveJobs,
  unlinkJobFromDrive,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';

export default function AdminPlacementDriveDetailPage() {
  const { id } = useParams();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [summary, setSummary] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [publishing, setPublishing] = useState(false);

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
      // Summary is best-effort; don't block the page.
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

  const handleStatusChange = async (status) => {
    setPublishing(true);
    const { error } = await updatePlacementDrive(id, { status });
    setPublishing(false);
    if (error) {
      showError(`Failed to update status: ${error.message}`);
    } else {
      showSuccess(`Drive status updated to ${status}`);
      loadAll();
    }
  };

  const handleUnlinkJob = async (jobId) => {
    if (!window.confirm('Remove this job from the drive?')) return;
    const { error } = await unlinkJobFromDrive(jobId);
    if (error) {
      showError(`Failed to unlink job: ${error.message}`);
    } else {
      showSuccess('Job unlinked');
      loadAll();
    }
  };

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-500"></div>
      </div>
    );
  }

  if (!drive) {
    return (
      <div className="container mx-auto p-4">
        <div className="bg-white rounded-lg shadow p-6 text-center text-gray-500">Placement drive not found.</div>
      </div>
    );
  }

  const fields = [
    { label: 'Title', value: drive.title, testId: 'drive-title' },
    { label: 'Description', value: drive.description || '—', testId: 'drive-description' },
    { label: 'Company', value: drive.companies?.name || '—' },
    { label: 'Academic Year', value: drive.academic_year || '—' },
    { label: 'Season', value: <span className="capitalize">{drive.season || '—'}</span> },
    { label: 'Drive Type', value: <span className="capitalize">{drive.drive_type || '—'}</span> },
    { label: 'Status', value: <span className="capitalize">{drive.status || '—'}</span> },
    { label: 'Open At', value: drive.open_at ? new Date(drive.open_at).toLocaleString() : '—' },
    { label: 'Close At', value: drive.close_at ? new Date(drive.close_at).toLocaleString() : '—' },
  ];

  return (
    <div className="container mx-auto p-4 space-y-6">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Placement Drive Detail</h1>
        <div className="space-x-2">
          <Link to="/admin/placement-drives" className="text-gray-600 hover:text-gray-900">← Back</Link>
          <Link to={`/admin/placement-drives/${id}/edit`} className="inline-flex items-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700">Edit</Link>
          <Link to={`/admin/placement-drives/${id}/jobs/new`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-create-job">Create Job</Link>
          <Link to={`/admin/placement-drives/${id}/link-jobs`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-jobs">Link Jobs</Link>
          <Link to={`/admin/placement-drives/${id}/eligibility`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-eligibility">Eligibility</Link>
          <Link to={`/admin/placement-drives/${id}/applicants`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-applicants">Applicants</Link>
          <Link to={`/admin/placement-drives/${id}/interviews`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-interviews">Interviews</Link>
          <Link to={`/admin/placement-drives/${id}/offers`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-offers">Offers</Link>
          <Link to={`/admin/placement-drives/${id}/reports`} className="inline-flex items-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50" data-testid="drive-link-reports">Reports</Link>
        </div>
      </div>

      <div className="bg-white rounded-lg shadow overflow-hidden">
        <div className="px-6 py-4 border-b border-gray-200 flex justify-between items-center">
          <h2 className="text-lg font-semibold">{drive.title}</h2>
          <div className="space-x-2">
            {drive.status === 'draft' && (
              <button
                onClick={() => handleStatusChange('open')}
                disabled={publishing}
                className="px-3 py-1 rounded-md text-sm font-medium text-white bg-green-600 hover:bg-green-700 disabled:opacity-50"
              >
                Publish
              </button>
            )}
            {drive.status === 'open' && (
              <button
                onClick={() => handleStatusChange('closed')}
                disabled={publishing}
                className="px-3 py-1 rounded-md text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-50"
              >
                Close
              </button>
            )}
            {(drive.status === 'draft' || drive.status === 'open') && (
              <button
                onClick={() => handleStatusChange('cancelled')}
                disabled={publishing}
                className="px-3 py-1 rounded-md text-sm font-medium text-white bg-red-600 hover:bg-red-700 disabled:opacity-50"
              >
                Cancel
              </button>
            )}
          </div>
        </div>
        <dl className="divide-y divide-gray-200">
          {fields.map((field) => (
            <div key={field.label} className="px-6 py-4 grid grid-cols-3 gap-4">
              <dt className="text-sm font-medium text-gray-500">{field.label}</dt>
              <dd data-testid={field.testId} className="text-sm text-gray-900 col-span-2">{field.value}</dd>
            </div>
          ))}
        </dl>
      </div>

      {summary && (
        <div className="bg-white rounded-lg shadow p-6">
          <h2 className="text-lg font-semibold mb-4">Drive Summary</h2>
          <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
            <div className="bg-gray-50 rounded p-3 text-center">
              <div className="text-2xl font-bold text-gray-900">{summary.total_jobs || 0}</div>
              <div className="text-xs text-gray-500">Jobs</div>
            </div>
            <div className="bg-gray-50 rounded p-3 text-center">
              <div className="text-2xl font-bold text-gray-900">{summary.total_applications || 0}</div>
              <div className="text-xs text-gray-500">Applications</div>
            </div>
            <div className="bg-gray-50 rounded p-3 text-center">
              <div className="text-2xl font-bold text-gray-900">{summary.shortlisted || 0}</div>
              <div className="text-xs text-gray-500">Shortlisted</div>
            </div>
            <div className="bg-gray-50 rounded p-3 text-center">
              <div className="text-2xl font-bold text-gray-900">{summary.offers || 0}</div>
              <div className="text-xs text-gray-500">Offers</div>
            </div>
            <div className="bg-gray-50 rounded p-3 text-center">
              <div className="text-2xl font-bold text-gray-900">{summary.hired || 0}</div>
              <div className="text-xs text-gray-500">Hired</div>
            </div>
          </div>
        </div>
      )}

      <div className="bg-white rounded-lg shadow p-6">
        <h2 className="text-lg font-semibold mb-4">Linked Jobs</h2>
        {jobs.length === 0 ? (
          <p className="text-gray-500">No jobs linked yet.</p>
        ) : (
          <ul className="divide-y divide-gray-200">
            {jobs.map((job) => (
              <li key={job.id} data-job-id={job.id} className="py-3 flex justify-between items-center">
                <div>
                  <div className="text-sm font-medium text-gray-900">{job.title}</div>
                  <div className="text-xs text-gray-500">{job.company_name} • {job.status}</div>
                </div>
                <button
                  onClick={() => handleUnlinkJob(job.id)}
                  className="text-red-600 hover:text-red-900 text-sm"
                >
                  Remove
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  );
}
