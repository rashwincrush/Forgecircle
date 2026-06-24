/**
 * AdminPlacementDriveLinkJobsPage — Link jobs to placement drive
 * FADOS V4 Phase 1
 */

import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { fetchLinkableJobs, linkJobsToDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';

export default function AdminPlacementDriveLinkJobsPage() {
  const { id } = useParams();
  const { addNotification } = useNotification();
  const [jobs, setJobs] = useState([]);
  const [selected, setSelected] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const { data, error } = await fetchLinkableJobs();
      if (error) {
        addNotification('Failed to load jobs', 'error');
      } else {
        setJobs(data || []);
      }
      setLoading(false);
    };
    load();
  }, [addNotification]);

  const toggleJob = (jobId) => {
    setSelected((prev) =>
      prev.includes(jobId) ? prev.filter((j) => j !== jobId) : [...prev, jobId]
    );
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (selected.length === 0) {
      addNotification('Select at least one job', 'warning');
      return;
    }
    setSaving(true);
    const { data, error } = await linkJobsToDrive(id, selected);
    setSaving(false);
    if (error) {
      addNotification(`Failed to link jobs: ${error.message}`, 'error');
    } else {
      addNotification(`Linked ${data?.length || selected.length} jobs`, 'success');
      setSelected([]);
    }
  };

  return (
    <div className="container mx-auto p-4">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Link Jobs to Drive</h1>
        <Link to={`/admin/placement-drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back to Drive</Link>
      </div>

      {loading ? (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-500"></div>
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
                  className="flex items-start p-3 border border-gray-200 rounded-md hover:bg-gray-50 cursor-pointer"
                >
                  <input
                    type="checkbox"
                    checked={selected.includes(job.id)}
                    onChange={() => toggleJob(job.id)}
                    className="mt-1 h-4 w-4 text-indigo-600 border-gray-300 rounded focus:ring-indigo-500"
                  />
                  <div className="ml-3">
                    <div className="text-sm font-medium text-gray-900">{job.title}</div>
                    <div className="text-xs text-gray-500">{job.company_name} • {job.status}</div>
                  </div>
                </label>
              ))}
            </div>
          )}

          <div className="flex justify-end space-x-3">
            <Link
              to={`/admin/placement-drives/${id}`}
              className="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
            >
              Cancel
            </Link>
            <button
              type="submit"
              disabled={saving || selected.length === 0}
              className="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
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
