/**
 * StudentPlacementDrivesSection — Browse open placement drives and apply
 * FADOS V4 Phase 1
 */

import React, { useEffect, useState, useRef } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { fetchOpenPlacementDrives, fetchDriveJobs, applyToPlacementDrive } from '../../api/placementApi';
import { useNotification } from '../../hooks/useNotification';

export default function StudentPlacementDrivesSection() {
  const { user } = useAuth();
  const { showSuccess, showError } = useNotification();
  const [drives, setDrives] = useState([]);
  const [driveJobs, setDriveJobs] = useState({});
  const [applied, setApplied] = useState({});
  const [loading, setLoading] = useState(true);
  const lastUserIdRef = useRef(null);

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      if (lastUserIdRef.current === user.id) return;
      lastUserIdRef.current = user.id;
      setLoading(true);
      const { data: drivesData, error: drivesError } = await fetchOpenPlacementDrives();
      if (drivesError) {
        showError('Failed to load placement drives');
      } else {
        const openDrives = drivesData || [];
        setDrives(openDrives);
        const jobsMap = {};
        for (const drive of openDrives) {
          const { data: jobs } = await fetchDriveJobs(drive.id);
          jobsMap[drive.id] = jobs || [];
        }
        setDriveJobs(jobsMap);
      }
      setLoading(false);
    };
    load();
  }, [user?.id, showError]);

  const handleApply = async (driveId, jobId) => {
    const { error } = await applyToPlacementDrive(driveId, jobId, user?.id);
    if (error) {
      showError(`Failed to apply: ${error.message}`);
    } else {
      showSuccess('Application submitted');
      setApplied((prev) => ({ ...prev, [jobId]: true }));
    }
  };

  if (loading) {
    return (
      <div className="bg-white rounded-lg shadow p-6" data-testid="student-placement-drives">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      </div>
    );
  }

  if (drives.length === 0) {
    return (
      <div className="bg-white rounded-lg shadow p-6" data-testid="student-placement-drives">
        <h2 className="text-lg font-semibold mb-2">Placement Drives</h2>
        <p className="text-gray-500">No open placement drives right now.</p>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow p-6 space-y-6" data-testid="student-placement-drives">
      <h2 className="text-lg font-semibold">Open Placement Drives</h2>

      {drives.map((drive) => (
        <div key={drive.id} className="border rounded-lg p-4 space-y-3">
          <div className="flex justify-between items-start">
            <div>
              <h3 className="text-md font-medium text-gray-900">{drive.title}</h3>
              <p className="text-sm text-gray-500">{drive.companies?.name || '—'} · {drive.academic_year} · <span className="capitalize">{drive.season}</span></p>
            </div>
            <span className="px-2 py-1 rounded-full text-xs font-medium capitalize bg-green-100 text-green-800">{drive.status}</span>
          </div>

          {driveJobs[drive.id]?.length === 0 ? (
            <p className="text-sm text-gray-500">No jobs listed for this drive yet.</p>
          ) : (
            <div className="space-y-2">
              {driveJobs[drive.id].map((job) => (
                <div key={job.id} className="flex justify-between items-center bg-gray-50 rounded p-3">
                  <div>
                    <div className="text-sm font-medium text-gray-900">{job.title}</div>
                    <div className="text-xs text-gray-500">{job.company_name || drive.companies?.name || '—'} · {job.location || '—'}</div>
                  </div>
                  <button
                    onClick={() => handleApply(drive.id, job.id)}
                    disabled={applied[job.id]}
                    data-testid={`apply-drive-job-${job.id}`}
                    className="px-3 py-1 rounded-md text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50"
                  >
                    {applied[job.id] ? 'Applied' : 'Apply'}
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>
      ))}
    </div>
  );
}
