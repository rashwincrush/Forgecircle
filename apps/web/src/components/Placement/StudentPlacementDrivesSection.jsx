/**
 * StudentPlacementDrivesSection — Browse open placement drives and apply
 * ForgeRouter V4 Phase 1
 *
 * PLM-01: Added 5s timeout on eligibility check with accessible fallback
 */

import React, { useEffect, useState, useRef } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { fetchOpenPlacementDrives, fetchDriveJobs, applyToPlacementDrive, checkStudentEligibilityForDrive, fetchMyApplicationsForDrives } from '../../api/placementApi';
import { useNotification } from '../../hooks/useNotification';

// PLM-01: Wrap eligibility check with 5s timeout
const ELIGIBILITY_TIMEOUT_MS = 5000;

function checkEligibilityWithTimeout(driveId) {
  const timeoutPromise = new Promise((_, reject) =>
    setTimeout(() => reject(new Error('Eligibility check timed out')), ELIGIBILITY_TIMEOUT_MS)
  );
  return Promise.race([
    checkStudentEligibilityForDrive(driveId),
    timeoutPromise,
  ]);
}

export default function StudentPlacementDrivesSection() {
  const { user } = useAuth();
  const { showSuccess, showError } = useNotification();
  const [drives, setDrives] = useState([]);
  const [driveJobs, setDriveJobs] = useState({});
  const [eligibilityMap, setEligibilityMap] = useState({});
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
          // Mark as loading until resolved
          setEligibilityMap((prev) => ({ ...prev, [drive.id]: { loading: true } }));
          // PLM-01: Use timeout-wrapped eligibility check
          checkEligibilityWithTimeout(drive.id)
            .then(({ data: eligData, error: eligError }) => {
              if (eligError) {
                setEligibilityMap((prev) => ({ ...prev, [drive.id]: { eligible: null, error: true } }));
              } else if (typeof eligData === 'boolean') {
                setEligibilityMap((prev) => ({ ...prev, [drive.id]: { eligible: eligData } }));
              } else if (eligData && typeof eligData === 'object') {
                setEligibilityMap((prev) => ({
                  ...prev,
                  [drive.id]: {
                    eligible: eligData.eligible,
                    reasons: eligData.reasons || eligData.reason || null,
                  },
                }));
              } else {
                setEligibilityMap((prev) => ({ ...prev, [drive.id]: { eligible: null } }));
              }
            })
            .catch(() => {
              // PLM-01: Timeout or network error — show actionable fallback
              setEligibilityMap((prev) => ({
                ...prev,
                [drive.id]: { eligible: null, timedOut: true },
              }));
            });
        }
        setDriveJobs(jobsMap);

        // S2: Preload existing applications so "Applied" state persists across refresh
        const { data: myApps } = await fetchMyApplicationsForDrives(user.id);
        if (myApps && Array.isArray(myApps)) {
          const appliedMap = {};
          for (const app of myApps) {
            if (app.job_id) appliedMap[app.job_id] = true;
          }
          setApplied(appliedMap);
        }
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
        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
          Check back soon or ask your placement officer about upcoming opportunities.
        </div>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow p-6 space-y-6" data-testid="student-placement-drives">
      <h2 className="text-lg font-semibold">Open Placement Drives</h2>

      {/* S1: Onboarding prompt for first-time students with no placement profile */}
      {drives.some((d) => {
        const e = eligibilityMap[d.id];
        return e?.eligible === false && !e?.error && !e?.timedOut;
      }) && (
        <div className="rounded-md bg-indigo-50 border border-indigo-200 px-4 py-3">
          <p className="text-sm text-indigo-800">
            You need a placement profile to apply.{' '}
            <Link to="/placement/profile" className="font-medium text-indigo-700 hover:text-indigo-800 underline">
              Create your profile →
            </Link>
          </p>
        </div>
      )}

      {drives.map((drive) => {
        const elig = eligibilityMap[drive.id];
        const isEligible = elig?.eligible === true;
        const isNotEligible = elig?.eligible === false;
        const isTimedOut = elig?.timedOut === true;
        const isError = elig?.error === true;
        const isLoading = !elig || elig.loading;
        const isUnknown = !isEligible && !isNotEligible && !isLoading;
        const reasons = Array.isArray(elig?.reasons)
          ? elig.reasons.join(', ')
          : elig?.reasons || '';

        return (
          <div key={drive.id} className="border rounded-lg p-4 space-y-3">
            <div className="flex flex-col sm:flex-row justify-between items-start gap-2">
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <h3 className="text-md font-medium text-gray-900">
                    <Link to={`/placement/drives/${drive.id}`} className="hover:text-ocean-600 hover:underline">
                      {drive.title}
                    </Link>
                  </h3>
                  <span
                    data-testid={`drive-eligibility-${drive.id}`}
                    className={`px-2 py-0.5 rounded-full text-xs font-medium ${
                      isEligible
                        ? 'bg-green-100 text-green-800'
                        : isNotEligible
                        ? 'bg-red-100 text-red-800'
                        : 'bg-gray-100 text-gray-600'
                    }`}
                  >
                    {isLoading && 'Checking...'}
                    {isEligible && 'You are eligible'}
                    {isNotEligible && `Not eligible${reasons ? `: ${reasons}` : ''}`}
                    {(isUnknown && !isTimedOut && !isError) && 'Eligibility unknown'}
                    {(isTimedOut || isError) && 'Eligibility check failed'}
                  </span>
                </div>
                <p className="text-sm text-gray-500">{drive.companies?.name || '—'} · {drive.academic_year} · <span className="capitalize">{drive.season}</span></p>

                {/* PLM-01: Accessible fallback for timeout/error with action link */}
                {(isTimedOut || isError) && (
                  <div className="mt-2 rounded-md bg-slate-50 border border-slate-200 px-3 py-2">
                    <p className="text-xs text-slate-800">
                      We couldn't verify your eligibility for this drive. This may be a temporary issue.
                    </p>
                    <Link
                      to="/placement/profile"
                      className="mt-1 inline-block text-xs font-medium text-slate-700 hover:text-slate-800"
                    >
                      Check your placement profile →
                    </Link>
                  </div>
                )}

                {/* PLM-01: Accessible reasons display (not just tooltip) */}
                {isNotEligible && reasons && (
                  <div className="mt-2 rounded-md bg-red-50 border border-red-100 px-3 py-2">
                    <p className="text-xs text-red-700">
                      <strong>Reason:</strong> {reasons}
                    </p>
                  </div>
                )}
              </div>
              <span className="px-2 py-1 rounded-full text-xs font-medium capitalize bg-green-100 text-green-800">{drive.status}</span>
            </div>

            {driveJobs[drive.id]?.length === 0 ? (
              <>
                <p className="text-sm text-gray-500">No jobs listed for this drive yet.</p>
                <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                  Check back later or contact your placement officer for updates on this drive.
                </div>
              </>
            ) : (
              <div className="space-y-2">
                {driveJobs[drive.id].map((job) => (
                  <div key={job.id} className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-2 bg-gray-50 rounded p-3">
                    <div className="flex-1 min-w-0">
                      <div className="text-sm font-medium text-gray-900">{job.title}</div>
                      <div className="text-xs text-gray-500">{job.company_name || drive.companies?.name || '—'} · {job.location || '—'}</div>
                    </div>
                    <button
                      onClick={() => handleApply(drive.id, job.id)}
                      disabled={applied[job.id] || isNotEligible || isTimedOut || isError || isUnknown || isLoading || drive.status !== 'open'}
                      data-testid={`apply-drive-job-${job.id}`}
                      className="px-3 py-1 rounded-md text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50 w-full sm:w-auto"
                    >
                      {applied[job.id] ? 'Applied' : isLoading ? 'Checking...' : drive.status !== 'open' ? 'Closed' : 'Apply'}
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
}
