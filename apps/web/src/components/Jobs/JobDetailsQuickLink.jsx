import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import toast from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import { coalesceAppUrl, isQuickLink, computeJobApplyState, getJobLogoUrl, getJobCompanyName } from '../../utils/jobs';
import logger from '../../utils/logger';
import { requestConnectionForJob } from '../../utils/connections';
import ImageWithFallback from '../common/ImageWithFallback';
import { disableJob } from '../../services/jobService';
import { buildMessagesPath, buildProfilePath } from '../../utils/canonicalRoutes';

export default function JobDetailsQuickLink({ job, companyName, companyLogo, isOwner, isAdmin, onShare }) {
  const { user, userRole, getUserRole, isBlocked } = useAuth();
  const navigate = useNavigate();
  const externalUrl = useMemo(() => job?.external_apply_url || coalesceAppUrl(job), [job]);
  const employerId = job?.posted_by || job?.user_id || job?.created_by;
  const derivedIsOwner = !!(user?.id && employerId && user.id === employerId);
  const canEdit = (typeof isOwner === 'boolean' ? isOwner : derivedIsOwner) || isAdmin;
  const role = userRole || (typeof getUserRole === 'function' ? getUserRole() : null);
  const isEmployer = role === 'employer';
  const isAlumniShared = job?.job_origin === 'alumni_shared' || !!job?.shared_by_profile_id;
  const sharer = job?.shared_by_profile || job?.sharer || job?.shared_by;
  const sharerName = [sharer?.first_name, sharer?.last_name].filter(Boolean).join(' ') || sharer?.full_name || job?.shared_by_name || 'alumni';
  const sharerId = job?.shared_by_profile_id || sharer?.id;
  const placementDriveTitle = job?.placement_drive_title || job?.placement_drive_name || null;
  const skills = Array.isArray(job?.skills)
    ? job.skills
    : typeof job?.skills === 'string'
      ? job.skills.split(',').map((s) => s.trim()).filter(Boolean)
      : [];

  const applyState = computeJobApplyState(job);
  const { canApplyExternally, isClosed, disabledReason } = applyState;

  const [confirmDisable, setConfirmDisable] = useState(false);
  const [disabling, setDisabling] = useState(false);

  const handleDisable = async () => {
    if (disabling) return;
    setDisabling(true);
    const result = await disableJob(job.id, 'Owner disabled from quick-link details');
    setDisabling(false);
    setConfirmDisable(false);
    if (!result.success) {
      logger.error('Disable failed:', result.error);
      toast.error('We could not disable this listing. Please try again.');
    } else {
      toast.success('Quick link disabled.');
    }
  };

  // Unified display helpers (must be declared before any early return)
  const resolvedCompanyName = useMemo(() => {
    const baseName = companyName || getJobCompanyName(job);
    const name = baseName || '';
    return name.length > 23 ? name.slice(0, 23) : name;
  }, [companyName, job]);
  const resolvedLogo = useMemo(() => (companyLogo || getJobLogoUrl(job) || ''), [companyLogo, job]);

  // Guards
  if (!job || !isQuickLink(job)) return null;

  return (
    <div className="max-w-6xl mx-auto px-4 pb-12">
      {/* Header */}
      <div className="bg-white rounded-2xl shadow-sm border p-6 mb-6">
        {/* Always show Back button */}
        <div className="mb-4">
          <button onClick={() => navigate(-1)} className="text-sm text-gray-600 hover:text-gray-800">
            ← Back
          </button>
        </div>
        <div className="flex items-start gap-4">
          {/* Logo */}
          <div className="w-12 h-12 rounded-full bg-white border border-gray-200 flex items-center justify-center overflow-hidden">
            <ImageWithFallback
              src={resolvedLogo}
              alt={resolvedCompanyName || 'Company'}
              className="w-12 h-12"
              imgClassName="w-full h-full object-contain"
              placeholderSrc="/default-avatar.svg"
              emptyMessage="Employer logo to be uploaded"
            />
          </div>

          {/* Title & Meta */}
          <div className="flex-1">
            <div className="flex items-center gap-3">
              <h1 className="text-2xl font-semibold text-gray-900">{job.title}</h1>
              <span className="text-xs font-semibold px-2 py-1 rounded-full bg-indigo-50 text-indigo-700 border border-indigo-200">
                Quick link
              </span>
              {job?.placement_drive_id && (
                <span className="text-xs font-semibold px-2 py-1 rounded-full bg-purple-50 text-purple-700 border border-purple-200">
                  {placementDriveTitle ? `Placement Drive: ${placementDriveTitle}` : 'Placement Drive'}
                </span>
              )}
            </div>
            {!!resolvedCompanyName && (
              <div className="mt-1 text-ocean-600 font-medium">{resolvedCompanyName}</div>
            )}
            {job?.placement_drive_id && (
              <div className="mt-1 text-sm text-purple-700">
                This job is part of {placementDriveTitle ? `the "${placementDriveTitle}" placement drive` : 'a placement drive'}.
              </div>
            )}
            {isAlumniShared && (
              <div className="mt-2 text-sm text-gray-600">
                Shared by{' '}
                {sharerId ? (
                  <Link to={buildProfilePath(sharerId)} className="font-medium text-ocean-600 hover:underline">
                    {sharerName}
                  </Link>
                ) : (
                  <span className="font-medium">alumni</span>
                )}
              </div>
            )}
          </div>

          {/* Actions */}
          <div className="flex items-center gap-3">
            {canEdit && (
              <Link to={`/jobs/${job.id}/edit`} className="px-3 py-2 rounded-lg border text-sm hover:bg-gray-50">
                Edit job
              </Link>
            )}
            {typeof onShare === 'function' && (
              <button
                type="button"
                onClick={onShare}
                className="px-3 py-2 rounded-lg border text-sm hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
                aria-label="Share this job"
              >
                Share
              </button>
            )}
            {/* No "Manage Applications" for Quick Links */}
          </div>
        </div>

        {/* Primary CTA */}
        <div className="mt-6 flex flex-wrap gap-3">
          {isEmployer ? (
            <button
              type="button"
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed"
              aria-disabled="true"
            >
              {isClosed ? 'Applications closed' : 'Accepting applications'}
            </button>
          ) : (canApplyExternally || !!externalUrl) ? (
            <button
              onClick={() => {
                if (!externalUrl) return;
                window.open(externalUrl, '_blank', 'noopener');
              }}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-white hover:bg-ocean-700"
            >
              Apply Externally
            </button>
          ) : (
            <button
              type="button"
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed"
              aria-disabled="true"
            >
              View Instructions
            </button>
          )}
          {!canApplyExternally && !isEmployer && disabledReason && (
            <p className="text-xs text-gray-500">
              {disabledReason}
            </p>
          )}

          {/* Optional: Ask Employer if viewer isn’t the poster */}
          {isAlumniShared && sharerId && user?.id && user.id !== sharerId && !isBlocked && (
            <button
              onClick={() => navigate(buildMessagesPath({ peer: sharerId, job: job.id, source: 'job_lead' }))}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border hover:bg-gray-50"
            >
              Message Alumni
            </button>
          )}
          {!isAlumniShared && user?.id && employerId && user.id !== employerId && (
            <button
              onClick={async () => {
                try {
                  await requestConnectionForJob(job.id, employerId, user?.id);
                } catch (error) {
                  logger.error('Failed to request connection:', error);
                  toast.error('Connection request failed. Please try again.');
                }
                navigate(`/messages?peer=${employerId}&job=${job.id}`);
              }}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border hover:bg-gray-50"
            >
              Ask Employer
            </button>
          )}

          {canEdit && !confirmDisable && (
            <button
              onClick={() => setConfirmDisable(true)}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border border-red-300 text-red-600 hover:bg-red-50"
            >
              Disable
            </button>
          )}
          {canEdit && confirmDisable && (
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border border-slate-200 bg-slate-50 text-slate-800 text-sm">
              <span>Disable this listing?</span>
              <button
                onClick={handleDisable}
                disabled={disabling}
                className={`px-2 py-1 rounded bg-red-600 text-white text-xs ${disabling ? 'opacity-50 cursor-not-allowed' : ''}`}
              >
                {disabling ? 'Disabling…' : 'Confirm'}
              </button>
              <button
                onClick={() => setConfirmDisable(false)}
                disabled={disabling}
                className="px-2 py-1 rounded border text-xs"
              >
                Cancel
              </button>
            </div>
          )}
        </div>

        {/* External disclaimer */}
        <div className="flex justify-between items-center mt-3">
          <p className="text-xs text-gray-500">
            External listing. You will be redirected to the employer's site to apply. Availability depends on the external deadline.
          </p>
        </div>

        {/* Meta row removed per minimal spec */}
      </div>

      {/* Description (only if present) */}
      {job?.description && job.description.trim() && (
        <div className="bg-white rounded-2xl shadow-sm border p-6">
          <h2 className="text-lg font-semibold mb-2">Job Description</h2>
          <p className="text-gray-700 whitespace-pre-wrap">{job.description}</p>
        </div>
      )}

      {skills.length > 0 && (
        <div className="bg-white rounded-2xl shadow-sm border p-6 mt-4">
          <h2 className="text-lg font-semibold mb-2">Key Skills</h2>
          <div className="flex flex-wrap gap-2">
            {skills.map((skill, index) => (
              <span key={index} className="px-3 py-1 bg-ocean-100 text-ocean-800 rounded-full text-sm">
                {skill}
              </span>
            ))}
          </div>
        </div>
      )}

      {/* NOTHING ELSE. No empty “Overview”, no salary/department placeholders. */}
    </div>
  );
}
