/**
 * StudentPlacementDriveDetail — Focused view of a single placement drive
 * FC-UI-05: Adds per-drive detail route for students.
 *
 * Reuses existing placementApi hooks. Shows:
 * - Drive header (title, company, status, season/year)
 * - Eligibility status for the current student
 * - Linked jobs with apply buttons
 * - Link back to all drives and to application status
 */

import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import {
  fetchPlacementDrive,
  fetchDriveJobs,
  applyToPlacementDrive,
  checkStudentEligibilityForDrive,
} from '../../api/placementApi';
import { useNotification } from '../../hooks/useNotification';
import ErrorBoundary from '../shared/ErrorBoundary';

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

function StudentPlacementDriveDetailContent() {
  const { id } = useParams();
  const { user } = useAuth();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [jobs, setJobs] = useState([]);
  const [eligibility, setEligibility] = useState(null);
  const [loading, setLoading] = useState(true);
  const [applied, setApplied] = useState({});

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      setLoading(true);
      const [driveRes, jobsRes] = await Promise.all([
        fetchPlacementDrive(id),
        fetchDriveJobs(id),
      ]);

      if (driveRes.error) {
        showError('Failed to load drive');
      } else {
        setDrive(driveRes.data);
      }

      if (jobsRes.error) {
        setJobs([]);
      } else {
        setJobs(jobsRes.data || []);
      }

      // Check eligibility
      checkEligibilityWithTimeout(id)
        .then(({ data, error }) => {
          if (error) {
            setEligibility({ eligible: null, error: true });
          } else if (typeof data === 'boolean') {
            setEligibility({ eligible: data });
          } else if (data && typeof data === 'object') {
            setEligibility({
              eligible: data.eligible,
              reasons: data.reasons || data.reason || null,
            });
          } else {
            setEligibility({ eligible: null });
          }
        })
        .catch(() => {
          setEligibility({ eligible: null, timedOut: true });
        });

      setLoading(false);
    };
    load();
  }, [id, user?.id, showError]);

  const handleApply = async (jobId) => {
    const { error } = await applyToPlacementDrive(id, jobId, user?.id);
    if (error) {
      showError(`Failed to apply: ${error.message}`);
    } else {
      showSuccess('Application submitted');
      setApplied((prev) => ({ ...prev, [jobId]: true }));
    }
  };

  if (loading) {
    return (
      <div className="bg-white rounded-lg shadow p-6" data-testid="student-drive-detail">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      </div>
    );
  }

  if (!drive) {
    return (
      <div className="bg-white rounded-lg shadow p-6 text-center" data-testid="student-drive-detail">
        <h2 className="text-lg font-semibold mb-2">Drive not found</h2>
        <p className="text-gray-500 mb-4">This placement drive may have been removed.</p>
        <Link to="/placement/drives" className="text-ocean-600 hover:underline">
          ← Back to all drives
        </Link>
      </div>
    );
  }

  const isEligible = eligibility?.eligible === true;
  const isNotEligible = eligibility?.eligible === false;
  const isTimedOut = eligibility?.timedOut === true;
  const isError = eligibility?.error === true;
  const isLoadingElig = !eligibility;
  const isDriveClosed = drive?.status !== 'open';
  const reasons = Array.isArray(eligibility?.reasons)
    ? eligibility.reasons.join(', ')
    : eligibility?.reasons || '';

  return (
    <div className="bg-white rounded-lg shadow p-6 space-y-6" data-testid="student-drive-detail">
      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between items-start gap-3">
        <div className="flex-1 min-w-0">
          <Link to="/placement/drives" className="text-sm text-gray-500 hover:text-gray-700 mb-2 inline-block">
            ← All drives
          </Link>
          <h2 className="text-xl font-bold text-gray-900">{drive.title}</h2>
          <p className="text-sm text-gray-500 mt-1">
            {drive.companies?.name || '—'} · {drive.academic_year || '—'} · <span className="capitalize">{drive.season}</span>
          </p>
          {drive.description && (
            <p className="text-sm text-gray-600 mt-2">{drive.description}</p>
          )}
        </div>
        <div className="flex flex-col items-end gap-2">
          <span className="px-2 py-1 rounded-full text-xs font-medium capitalize bg-green-100 text-green-800">
            {drive.status}
          </span>
          <span
            data-testid={`drive-detail-eligibility`}
            className={`px-2 py-0.5 rounded-full text-xs font-medium ${
              isEligible
                ? 'bg-green-100 text-green-800'
                : isNotEligible
                ? 'bg-red-100 text-red-800'
                : 'bg-gray-100 text-gray-600'
            }`}
          >
            {isLoadingElig && 'Checking...'}
            {isEligible && 'You are eligible'}
            {isNotEligible && 'Not eligible'}
            {(isTimedOut || isError) && 'Eligibility check failed'}
          </span>
        </div>
      </div>

      {/* Eligibility reasons */}
      {isNotEligible && reasons && (
        <div className="rounded-md bg-red-50 border border-red-100 px-3 py-2">
          <p className="text-xs text-red-700">
            <strong>Reason:</strong> {reasons}
          </p>
        </div>
      )}
      {(isTimedOut || isError) && (
        <div className="rounded-md bg-slate-50 border border-slate-200 px-3 py-2">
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

      {/* Jobs */}
      <div>
        <h3 className="text-md font-semibold text-gray-900 mb-3">Jobs in this drive</h3>
        {jobs.length === 0 ? (
          <>
            <p className="text-sm text-gray-500">No jobs listed for this drive yet.</p>
            <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
              Check back later or contact your placement officer for updates on this drive.
            </div>
          </>
        ) : (
          <div className="space-y-3">
            {jobs.map((job) => (
              <div
                key={job.id}
                className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-3 bg-gray-50 rounded-lg p-4"
              >
                <div className="flex-1 min-w-0">
                  <div className="text-sm font-medium text-gray-900">{job.title}</div>
                  <div className="text-xs text-gray-500 mt-0.5">
                    {job.company_name || drive.companies?.name || 'No company'}
                    {job.location && ` · ${job.location}`}
                  </div>
                  {job.description && (
                    <p className="text-xs text-gray-600 mt-1 line-clamp-2">{job.description}</p>
                  )}
                </div>
                <div className="flex-shrink-0">
                  {applied[job.id] ? (
                    <span className="text-sm font-medium text-green-600" data-testid={`applied-${job.id}`}>
                      ✓ Applied
                    </span>
                  ) : (
                    <button
                      onClick={() => handleApply(job.id)}
                      disabled={!isEligible || isDriveClosed}
                      className={`px-4 py-2 rounded-lg text-sm font-medium ${
                        (isEligible && !isDriveClosed)
                          ? 'bg-ocean-600 text-white hover:bg-ocean-700'
                          : 'bg-gray-200 text-gray-400 cursor-not-allowed'
                      }`}
                      data-testid={`apply-${job.id}`}
                    >
                      {isDriveClosed ? 'Closed' : 'Apply'}
                    </button>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Status link */}
      <div className="border-t border-gray-100 pt-4">
        <Link
          to="/placement/status"
          className="text-sm font-medium text-ocean-600 hover:text-ocean-700"
        >
          View your application status →
        </Link>
      </div>
    </div>
  );
}

// Wrap with ErrorBoundary to catch data fetch errors (FC-UI-05)
export default function StudentPlacementDriveDetail(props) {
  return (
    <ErrorBoundary>
      <StudentPlacementDriveDetailContent {...props} />
    </ErrorBoundary>
  );
}
