/**
 * AdminPlacementDriveLinkJobsPage — Link jobs to placement drive
 * ForgeRouter V4 Phase 1
 */

import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { fetchLinkableJobs, linkJobsToDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { usePermissions } from '../../../hooks/usePermissions';

export default function AdminPlacementDriveLinkJobsPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { showSuccess, showError, showInfo } = useNotification();
  const [jobs, setJobs] = useState([]);
  const [selected, setSelected] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchLinkableJobs();
      if (error) {
        showError('Failed to load jobs');
      } else {
        setJobs(data || []);
      }
      setLoading(false);
    };
    load();
  }, [showError]);

  const toggleJob = (jobId) => {
    setSelected((prev) =>
      prev.includes(jobId) ? prev.filter((j) => j !== jobId) : [...prev, jobId]
    );
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (selected.length === 0) {
      showInfo('Select at least one job');
      return;
    }
    setSaving(true);
    const { data, error } = await linkJobsToDrive(id, selected);
    setSaving(false);
    if (error) {
      showError(`Failed to link jobs: ${error.message}`);
    } else {
      showSuccess(`Linked ${data?.length || selected.length} jobs`);
      setSelected([]);
      navigate(`/placement-staff/drives/${id}`);
    }
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Link Jobs to Drive</h1>
        <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back to Drive</Link>
      </div>

      {loading ? (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
        </div>
      ) : (
        <form onSubmit={handleSubmit} className="bg-white rounded-lg shadow p-6">
          <div className="mb-4">
            <p className="text-sm text-gray-500">
              Select approved jobs to link to this drive. Only jobs not already in a drive are shown.
            </p>
          </div>

          {jobs.length === 0 ? (
            <p className="text-gray-500 py-4">No linkable jobs available.</p>
          ) : (
            <div className="space-y-2 mb-6">
              {jobs.map((job) => (
                <label
                  key={job.id}
                  className="flex items-center gap-3 min-h-[44px] p-3 border border-gray-200 rounded-md hover:bg-gray-50 cursor-pointer"
                >
                  <input
                    type="checkbox"
                    checked={selected.includes(job.id)}
                    onChange={() => toggleJob(job.id)}
                    aria-label={`Link job: ${job.title}`}
                    className="h-5 w-5 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500"
                  />
                  <div>
                    <div className="text-sm font-medium text-gray-900">{job.title}</div>
                    <div className="text-xs text-gray-500">{job.company_name} • {job.status}</div>
                  </div>
                </label>
              ))}
            </div>
          )}

          <div className="flex justify-end space-x-3">
            <Link
              to={`/placement-staff/drives/${id}`}
              className="px-4 py-2 min-h-[44px] border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
            >
              Cancel
            </Link>
            <button
              type="submit"
              disabled={saving || selected.length === 0}
              className="px-4 py-2 min-h-[44px] border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
              data-testid="link-jobs-submit"
            >
              {saving ? 'Linking...' : `Link ${selected.length} Job${selected.length !== 1 ? 's' : ''}`}
            </button>
          </div>
        </form>
      )}
    </div>
  );
}
