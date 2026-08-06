import React, { useState, useEffect, useMemo, useCallback } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useApproval } from '../../hooks/useApproval';
import { hasOverviewData, coalesceAppUrl, computeJobApplyState, getJobLogoUrl, getJobCompanyName, getOpportunitySourceBadge, isReferralAvailable } from '../../utils/jobs';
import logger from '../../utils/logger';
import { buildMessagesPath, buildProfilePath } from '../../utils/canonicalRoutes';
import { getApplicantsCount } from '../../utils/applicants';
import { requestConnectionForJob } from '../../utils/connections';
import toast from 'react-hot-toast'; // Assuming you have react-hot-toast installed
import ApplyDialog from './ApplyDialog';
import { handleBlockedUserError } from '../../utils/blockedUserError';
import { hasApplied as hasAppliedHelper } from '../../utils/jobApplications';
import ImageWithFallback from '../common/ImageWithFallback';
import FitScoreCard from './FitScoreCard';
import AlumniReferralPanel from './AlumniReferralPanel';
import AIErrorBoundary from '../common/AIErrorBoundary';
import { UsersIcon, ClipboardDocumentListIcon, DocumentTextIcon, LinkIcon } from '@heroicons/react/24/outline';

export default function JobDetailsInApp({ job, companyName, companyLogo, isOwner, isAdmin, onShare }) {
  const { user, userRole, isBlocked } = useAuth();
  const { isApproved } = useApproval();
  const navigate = useNavigate();
  const canEdit = isOwner || isAdmin;
  const employerId = job?.posted_by || job?.user_id || job?.created_by;
  const [applyOpen, setApplyOpen] = useState(false);
  const [applied, setApplied] = useState(false);

  // ─── Tab navigation (employer workspace) ───
  const [searchParams, setSearchParams] = useSearchParams();
  const activeTab = searchParams.get('tab') || 'overview';
  const setTab = useCallback((tab) => {
    const next = new URLSearchParams(searchParams);
    if (tab === 'overview') next.delete('tab');
    else next.set('tab', tab);
    setSearchParams(next, { replace: true });
  }, [searchParams, setSearchParams]);

  const coalescedDeadline = job?.closes_at || job?.deadline || job?.application_deadline || null;
  const applyState = computeJobApplyState({ ...job, deadline: coalescedDeadline });
  const { canApplyInApp, isClosed, disabledReason } = applyState;
  const formatKolkata = (iso) => {
    try {
      return new Intl.DateTimeFormat('en-GB', { day: '2-digit', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' }).format(new Date(iso));
    } catch (_) { return new Date(iso).toLocaleDateString(); }
  };
  const isEmployer = userRole === 'employer';
  const isEmployerOwner = isEmployer && (job?.created_by === user?.id || job?.posted_by === user?.id);
  const isAlumniShared = job?.job_origin === 'alumni_shared' || !!job?.shared_by_profile_id;
  const sharer = job?.shared_by_profile || job?.sharer || job?.shared_by;
  const sharerName = [sharer?.first_name, sharer?.last_name].filter(Boolean).join(' ') || sharer?.full_name || job?.shared_by_name || 'alumni';
  const sharerId = job?.shared_by_profile_id || sharer?.id;
  const placementDriveTitle = job?.placement_drive_title || job?.placement_drive_name || null;

  useEffect(() => {
    let mounted = true;
    if (user?.id && job?.id) {
      hasAppliedHelper(job.id).then(v => { if (mounted) setApplied(Boolean(v)); });
    }
    return () => { mounted = false; };
  }, [user?.id, job?.id]);

  // P3-7: Re-check applied state when ApplyDialog opens to catch cross-tab applications.
  // Also refresh after a successful application via onSuccess callback.
  const refreshAppliedState = useCallback(async () => {
    if (user?.id && job?.id) {
      const v = await hasAppliedHelper(job.id);
      setApplied(Boolean(v));
    }
  }, [user?.id, job?.id]);

  const handleApplyOpen = useCallback(async () => {
    if (isBlocked) {
      toast.error('Your account is restricted and cannot perform this action');
      return;
    }
    // Re-check applied state before opening dialog
    await refreshAppliedState();
    setApplyOpen(true);
  }, [isBlocked, refreshAppliedState]);

  const handleApplySuccess = useCallback(() => {
    setApplied(true);
    setApplyOpen(false);
  }, []);

  // Unified display helpers for logo/name (enforce 23-char max for display)
  const resolvedCompanyName = useMemo(() => {
    const baseName = companyName || getJobCompanyName(job);
    const name = baseName || '';
    return name.length > 23 ? name.slice(0, 23) : name;
  }, [companyName, job]);
  const resolvedLogo = useMemo(() => (companyLogo || getJobLogoUrl(job) || ''), [companyLogo, job]);

  if (!job) return null;

  // Helper functions to handle string or array fields
  const getListFromField = (field) => {
    if (Array.isArray(field)) return field;
    if (typeof field === 'string') return field.split('\n').map(item => item.trim()).filter(item => item);
    return [];
  };

  const responsibilities = getListFromField(job.responsibilities);
  const requirements = getListFromField(job.requirements);
  const benefits = getListFromField(job.benefits);
  const niceToHaveSkills = Array.isArray(job.nice_to_have_skills) ? job.nice_to_have_skills : (job.preferredQualifications || []);
  const skills = Array.isArray(job.skills) ? job.skills : [];

  return (
    <div className="max-w-6xl mx-auto px-4 pb-12">
      {/* Back Button */}
      <button
        onClick={() => navigate(-1)}
        className="inline-flex items-center gap-2 mb-4 px-3 py-2 rounded-lg text-ocean-600 hover:bg-ocean-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 transition-colors"
        aria-label="Go back to previous page"
      >
        <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 19l-7-7 7-7" />
        </svg>
        <span className="text-sm font-medium">Back</span>
      </button>

      {/* Header */}
      <div className="bg-white rounded-2xl shadow-sm border p-6 mb-6">
        <div className="flex items-start gap-4">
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

          <div className="flex-1">
            <div className="flex flex-wrap items-center gap-3">
              <h1 className="text-2xl font-semibold text-gray-900">{job.title}</h1>
              <span className="text-xs font-semibold px-2 py-1 rounded-full bg-emerald-50 text-emerald-700 border border-emerald-200">
                In-app
              </span>
              {/* FC-UI-10: Opportunity source badge */}
              {(() => {
                const badge = getOpportunitySourceBadge(job);
                if (!badge) return null;
                // Don't duplicate — placement drive badge below covers campus
                if (job?.placement_drive_id) return null;
                return (
                  <span className={`text-xs font-semibold px-2 py-1 rounded-full border ${badge.className}`}>
                    {badge.label}
                  </span>
                );
              })()}
              {job?.placement_drive_id && (
                <span className="text-xs font-semibold px-2 py-1 rounded-full bg-purple-50 text-purple-700 border border-purple-200">
                  {placementDriveTitle ? `Placement Drive: ${placementDriveTitle}` : 'Placement Drive'}
                </span>
              )}
              {/* FC-UI-10: Referral available badge */}
              {isReferralAvailable(job) && (
                <span className="text-xs font-semibold px-2 py-1 rounded-full bg-teal-50 text-teal-700 border border-teal-200">
                  Referral Available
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

          <div className="flex flex-wrap items-center gap-3">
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
            {isEmployerOwner && !isAlumniShared ? (
              <Link to={`/jobs/${job.id}/manage`} className="px-3 py-2 rounded-lg bg-ocean-600 text-white hover:bg-ocean-700 text-sm inline-flex items-center gap-2">
                Manage applications
                {(() => { const c = getApplicantsCount(job); return c !== null && c > 0 ? (
                  <span className="px-1.5 py-0.5 text-xs bg-white text-ocean-700 rounded-full">{c}</span>
                ) : null; })()}
              </Link>
            ) : (
              <>
                {isAlumniShared && sharerId && user?.id && user.id !== sharerId && !isBlocked && (
                  <button
                    onClick={() => navigate(buildMessagesPath({ peer: sharerId, job: job.id, source: 'job_lead' }))}
                    className="px-3 py-2 rounded-lg border text-sm hover:bg-gray-50"
                  >
                    Message Alumni
                  </button>
                )}
                {!isAlumniShared && user?.id && employerId && user.id !== employerId && (
                  <button
                    onClick={async () => {
                      if (isBlocked) {
                        toast.error('Your account is restricted and cannot perform this action');
                        return;
                      }
                      try {
                        await requestConnectionForJob(job.id, employerId, user?.id);
                        navigate(buildMessagesPath({ peer: employerId, job: job.id }));
                      } catch (error) {
                        if (!handleBlockedUserError(error)) {
                          logger.error('Failed to request connection:', error);
                          toast.error('Connection request failed. Please try again.');
                        }
                      }
                    }}
                    disabled={isBlocked}
                    className={`px-3 py-2 rounded-lg border text-sm ${isBlocked ? 'text-gray-400 cursor-not-allowed' : 'hover:bg-gray-50'}`}
                  >
                    Connect with employer
                  </button>
                )}
                {/* In-app apply controls (non-owner viewers only) */}
                {applied ? (
                  <button disabled className="px-3 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed">Application submitted</button>
                ) : !isApproved ? (
                  <button
                    disabled
                    className="px-3 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed"
                    title="Your account is pending approval"
                  >
                    Awaiting approval
                  </button>
                ) : isEmployer ? (
                  <button
                    type="button"
                    className="px-3 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed"
                    aria-disabled="true"
                  >
                    {isClosed ? 'Applications closed' : 'Accepting applications'}
                  </button>
                ) : canApplyInApp ? (
                  <button
                    onClick={handleApplyOpen}
                    disabled={isBlocked}
                    className={`px-3 py-2 rounded-lg text-sm ${isBlocked ? 'bg-gray-300 text-gray-600 cursor-not-allowed' : 'bg-ocean-600 text-white hover:bg-ocean-700'}`}
                  >
                    Apply now
                  </button>
                ) : (
                  <button disabled className="px-3 py-2 rounded-lg border text-sm text-gray-400 cursor-not-allowed">Applications closed</button>
                )}
              </>
            )}
          </div>
        </div>

        {/* Minimal meta: Deadline only if present */}
        {coalescedDeadline && (
          <div className="mt-4 text-xs text-gray-500">
            Deadline: {formatKolkata(coalescedDeadline)}
          </div>
        )}

        {/* Inline deadline urgency banner — CIRCLE-1083 */}
        {coalescedDeadline && !isClosed && !isEmployer && (() => {
          const hoursLeft = (new Date(coalescedDeadline).getTime() - Date.now()) / 3600000;
          if (hoursLeft <= 0 || hoursLeft > 48) return null;
          const urgency = hoursLeft <= 6 ? 'critical' : hoursLeft <= 24 ? 'urgent' : 'warning';
          const styles = {
            critical: { bg: '#f1f5f9', border: '#e2e8f0', color: '#475569', label: 'Critical' },
            urgent:   { bg: '#f8fafc', border: '#e2e8f0', color: '#475569', label: 'Urgent' },
            warning:  { bg: '#f1f5f9', border: '#cbd5e1', color: '#475569', label: 'Closing soon' },
          };
          const s = styles[urgency];
          const h = Math.round(hoursLeft);
          const timeLeft = h < 24 ? `${h}h left` : `${Math.floor(h / 24)}d ${h % 24}h left`;
          return (
            <div className={`mt-3 rounded-lg border px-3 py-2 text-sm flex items-center justify-between`} style={{ background: s.bg, borderColor: s.border }}>
              <span style={{ color: s.color, fontWeight: 600 }}>⏰ {s.label}</span>
              <span style={{ color: s.color }}>{timeLeft}</span>
            </div>
          );
        })()}
      </div>

      {/* ─── Employer Workspace Tabs ─── */}
      {isEmployerOwner && !isAlumniShared && (
        <div className="mb-6 border-b border-gray-200" role="tablist" aria-label="Job workspace">
          <nav className="flex gap-1 -mb-px overflow-x-auto" aria-label="Job tabs">
            <button
              role="tab"
              aria-selected={activeTab === 'overview'}
              onClick={() => setTab('overview')}
              className={`whitespace-nowrap inline-flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 ${
                activeTab === 'overview'
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              <DocumentTextIcon className="w-4 h-4" /> Overview
            </button>
            <button
              role="tab"
              aria-selected={activeTab === 'applicants'}
              onClick={() => setTab('applicants')}
              className={`whitespace-nowrap inline-flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 ${
                activeTab === 'applicants'
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              <UsersIcon className="w-4 h-4" /> Applicants
              {(() => { const c = getApplicantsCount(job); return c !== null && c > 0 ? (
                <span className="px-1.5 py-0.5 text-xs bg-ocean-100 text-ocean-700 rounded-full">{c}</span>
              ) : null; })()}
            </button>
            <button
              role="tab"
              aria-selected={activeTab === 'manage'}
              onClick={() => setTab('manage')}
              className={`whitespace-nowrap inline-flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 ${
                activeTab === 'manage'
                  ? 'border-ocean-500 text-ocean-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              <ClipboardDocumentListIcon className="w-4 h-4" /> Manage
            </button>
          </nav>
        </div>
      )}

      {/* ─── Applicants Tab (employer only) ─── */}
      {isEmployerOwner && !isAlumniShared && activeTab === 'applicants' ? (
        <div role="tabpanel" className="bg-white rounded-2xl shadow-sm border p-6">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h2 className="text-lg font-semibold text-gray-900">Applicants for this job</h2>
              <p className="text-sm text-gray-600 mt-1">Review and manage candidates who applied to this posting.</p>
            </div>
          </div>
          {(() => { const c = getApplicantsCount(job); return c !== null && c > 0 ? (
            <div className="space-y-4">
              <div className="bg-ocean-50 border border-ocean-200 rounded-lg p-4">
                <p className="text-sm text-ocean-800">
                  <strong>{c}</strong> applicant{c !== 1 ? 's' : ''} for <strong>{job.title}</strong>
                </p>
              </div>
              <div className="flex flex-wrap gap-3">
                <Link
                  to={`/jobs/${job.id}/manage`}
                  className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-white text-sm font-semibold hover:bg-ocean-700 transition-colors"
                >
                  <UsersIcon className="w-4 h-4" /> Manage applicants
                </Link>
                <Link
                  to="/jobs/applicants"
                  className="inline-flex items-center gap-2 px-4 py-2 rounded-lg border border-gray-300 text-sm font-semibold text-gray-800 hover:bg-gray-50 transition-colors"
                >
                  <ClipboardDocumentListIcon className="w-4 h-4" /> Cross-job pipeline
                </Link>
              </div>
            </div>
          ) : (
            <div className="text-center py-12">
              <UsersIcon className="w-12 h-12 text-gray-400 mx-auto mb-3" />
              <p className="text-gray-500 font-medium">No applicants yet</p>
              <p className="text-gray-400 text-sm mt-1">Applicants will appear here once candidates apply.</p>
              <Link
                to={`/jobs/${job.id}/manage`}
                className="mt-4 inline-flex items-center gap-2 px-4 py-2 rounded-lg border border-gray-300 text-sm font-semibold text-gray-800 hover:bg-gray-50 transition-colors"
              >
                Open applicant manager
              </Link>
            </div>
          ); })()}
        </div>
      ) : isEmployerOwner && !isAlumniShared && activeTab === 'manage' ? (
        /* ─── Manage Tab (employer only) ─── */
        <div role="tabpanel" className="bg-white rounded-2xl shadow-sm border p-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4">Manage this job</h2>
          <div className="flex flex-col gap-3 max-w-md">
            <Link
              to={`/jobs/${job.id}/edit`}
              className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-4 py-3 rounded-lg border border-gray-200 hover:bg-gray-50 transition-colors"
            >
              <DocumentTextIcon className="w-5 h-5 text-slate-500" /> Edit job details
            </Link>
            <Link
              to={`/jobs/${job.id}/manage`}
              className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-4 py-3 rounded-lg border border-gray-200 hover:bg-gray-50 transition-colors"
            >
              <UsersIcon className="w-5 h-5 text-ocean-500" /> Manage applicants
            </Link>
            <Link
              to="/jobs/applicants"
              className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-4 py-3 rounded-lg border border-gray-200 hover:bg-gray-50 transition-colors"
            >
              <ClipboardDocumentListIcon className="w-5 h-5 text-indigo-500" /> Cross-job candidate pipeline
            </Link>
            <Link
              to="/jobs/manage"
              className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-4 py-3 rounded-lg border border-gray-200 hover:bg-gray-50 transition-colors"
            >
              <DocumentTextIcon className="w-5 h-5 text-gray-500" /> All my postings
            </Link>
          </div>
        </div>
      ) : (
      /* ─── Overview Tab (default — all roles) ─── */
      <div role="tabpanel" className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 space-y-6">
          {/* Summary/Description */}
          {(job.description || job.summary) && (
            <div className="bg-white rounded-2xl shadow-sm border p-6 job-content">
              <h2 className="text-lg font-semibold mb-4">Job description</h2>
              <p className="text-gray-700 whitespace-pre-wrap leading-relaxed text-left">
                {job.description || job.summary}
              </p>
            </div>
          )}

          {/* How to Apply section — shows external link + contact info for alumni-shared jobs */}
          {(isAlumniShared || job?.application_url || job?.contact_email || job?.contact_phone || job?.contact_name) && !isEmployerOwner && (
            <div className="bg-ocean-50 rounded-2xl border border-ocean-200 p-6">
              <h2 className="text-lg font-semibold text-ocean-900 mb-3">How to apply</h2>
              {job?.application_url && (
                <a
                  href={job.application_url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm font-semibold hover:bg-ocean-700 mb-4"
                >
                  <LinkIcon className="h-4 w-4" />
                  Apply via external link
                </a>
              )}
              {(job?.contact_name || job?.contact_email || job?.contact_phone) && (
                <div className="space-y-1 text-sm text-gray-700">
                  <p className="font-medium text-gray-900 mb-1">Or contact directly:</p>
                  {job?.contact_name && <p>{job.contact_name}</p>}
                  {job?.contact_email && (
                    <p>
                      <a href={`mailto:${job.contact_email}`} className="text-ocean-600 hover:underline">
                        {job.contact_email}
                      </a>
                    </p>
                  )}
                  {job?.contact_phone && (
                    <p>
                      <a href={`tel:${job.contact_phone}`} className="text-ocean-600 hover:underline">
                        {job.contact_phone}
                      </a>
                    </p>
                  )}
                </div>
              )}
              {isAlumniShared && job?.posted_by_name && (
                <div className="mt-4 pt-4 border-t border-ocean-200 text-sm text-gray-600">
                  Shared by <strong className="text-gray-900">{job.posted_by_name}</strong>
                  {job?.posted_by_batch_year && <span className="text-gray-500"> (Batch {job.posted_by_batch_year})</span>}
                </div>
              )}
            </div>
          )}

          <style>{`
            .job-content.job-content {
              text-align: left;
            }
            .job-content.job-content p,
            .job-content.job-content ul,
            .job-content.job-content ol,
            .job-content.job-content li {
              text-align: left;
              margin: 0;
            }
            .job-content ul,
            .job-content ol {
              list-style-position: inside;
              padding-left: 0;
            }
            .job-content li {
              font-size: 1rem;
              line-height: 1.5;
              margin-bottom: 0.5rem;
            }
            .job-content h1,
            .job-content h2,
            .job-content h3,
            .job-content h4,
            .job-content h5,
            .job-content h6 {
              font-size: 1rem;
              font-weight: 600;
              margin: 0;
            }
            /* Requirements bullets styling */
            .job-requirements ul,
            .job-requirements ol { list-style: disc; margin-left: 1.25rem; padding-left: 1.25rem; text-align: left; }
            .job-requirements li { margin: 0.25rem 0; }
          `}</style>

          {skills.length > 0 && (
            <div className="bg-white rounded-2xl shadow-sm border p-6">
              <h2 className="text-lg font-semibold mb-2">Key skills</h2>
              <div className="flex flex-wrap gap-2">
                {skills.map((skill, index) => (
                  <span key={index} className="px-3 py-1 bg-ocean-100 text-ocean-800 rounded-full text-sm">
                    {skill}
                  </span>
                ))}
              </div>
            </div>
          )}

          {/* Responsibilities */}
          {responsibilities.length > 0 && (
            <div className="bg-white rounded-2xl shadow-sm border p-6 job-content job-requirements">
              <h2 className="text-lg font-semibold mb-4">Responsibilities</h2>
              <ul className="list-disc list-inside space-y-2 text-left">
                {responsibilities.map((responsibility, index) => (
                  <li key={index} className="text-gray-700 text-base leading-relaxed">
                    {responsibility}
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* Qualifications */}
          {requirements.length > 0 && (
            <div className="bg-white rounded-2xl shadow-sm border p-6 job-content job-requirements">
              <h2 className="text-lg font-semibold mb-4">Responsibilities</h2>
              <ul className="list-disc list-inside space-y-2 text-left">
                {requirements.map((requirement, index) => (
                  <li key={index} className="text-gray-700 text-base leading-relaxed">
                    {requirement}
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* Nice-to-have Skills */}
          {niceToHaveSkills.length > 0 && (
            <div className="bg-white rounded-2xl shadow-sm border p-6">
              <h2 className="text-lg font-semibold mb-2">Nice-to-have skills</h2>
              <div className="flex flex-wrap gap-2">
                {niceToHaveSkills.map((skill, index) => (
                  <span key={index} className="px-3 py-1 bg-ocean-100 text-ocean-800 rounded-full text-sm">
                    {skill}
                  </span>
                ))}
              </div>
            </div>
          )}

          {/* Benefits */}
          {benefits.length > 0 && (
            <div className="bg-white rounded-2xl shadow-sm border p-6">
              <h2 className="text-lg font-semibold mb-2">Benefits and perks</h2>
              <ul className="space-y-2">
                {benefits.map((benefit, index) => (
                  <li key={index} className="flex items-start">
                    <span className="text-green-500 mr-3 mt-1 text-lg">✓</span>
                    <span className="text-gray-700">{benefit}</span>
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* About the Company */}
          {(job.about_the_company || job.companyInfo?.description) && (
            <div className="bg-white rounded-2xl shadow-sm border p-6">
              <h2 className="text-lg font-semibold mb-2">About the company</h2>
              <p className="text-gray-700 whitespace-pre-wrap">
                {job.about_the_company || job.companyInfo?.description}
              </p>
            </div>
          )}

          {/* TS-JOB-11: Alumni Referral Panel (alumni users only) */}
          <AIErrorBoundary>
            <AlumniReferralPanel jobId={job.id} jobTitle={job.title} companyName={resolvedCompanyName} />
          </AIErrorBoundary>

          {/* Apply Dialog */}
          {!isOwner && !coalesceAppUrl(job) && (
            <ApplyDialog open={applyOpen} onClose={() => setApplyOpen(false)} jobId={job.id} deadline={coalescedDeadline} onSuccess={handleApplySuccess} />
          )}
          {(!canApplyInApp && !applied && !isEmployer && disabledReason) && (
            <p className="mt-2 text-xs text-gray-500 text-right max-w-xs ml-auto">
              {disabledReason}
            </p>
          )}
        </div>

        {/* Overview (render only if something to show) */}
        {hasOverviewData(job) && (
          <aside className="bg-white rounded-2xl shadow-sm border p-6">
            <h3 className="text-base font-semibold mb-3">Job overview</h3>
            <ul className="text-sm text-gray-700 space-y-2">
              {job?.industry && <li><span className="text-gray-500">Industry:</span> {job.industry}</li>}
              {job?.department && <li><span className="text-gray-500">Department:</span> {job.department}</li>}
              {job?.location && <li><span className="text-gray-500">Location:</span> {job.location}</li>}
              {job?.job_type && <li><span className="text-gray-500">Job type:</span> {job.job_type}</li>}
              {job?.experience_level && <li><span className="text-gray-500">Experience level:</span> {job.experience_level}</li>}
              {job?.work_mode && <li><span className="text-gray-500">Work mode:</span> {job.work_mode}</li>}
              {(job?.salary_display_inr || job?.salary_range || job?.salary_min != null || job?.salary_max != null) && (
                <li>
                  <span className="text-gray-500">Salary:</span>{' '}
                  {job?.salary_display_inr || job?.salary_range || (
                    job?.salary_min != null && job?.salary_max != null
                      ? `₹${Number(job.salary_min).toLocaleString('en-IN')} - ₹${Number(job.salary_max).toLocaleString('en-IN')}`
                      : job?.salary_min != null
                        ? `₹${Number(job.salary_min).toLocaleString('en-IN')}+`
                        : `Up to ₹${Number(job?.salary_max).toLocaleString('en-IN')}`
                  )}
                </li>
              )}
              {coalescedDeadline && <li><span className="text-gray-500">Deadline:</span> {formatKolkata(coalescedDeadline)}</li>}
              {(() => { const c = getApplicantsCount(job); return c !== null ? (<li><span className="text-gray-500">Applicants:</span> {c}</li>) : null; })()}
            </ul>

            {/* Career Fit Copilot */}
            {!isOwner && !isAdmin && user?.id && (
              <div className="mt-4 pt-4 border-t border-gray-100">
                <AIErrorBoundary>
                  <FitScoreCard jobId={job.id} />
                </AIErrorBoundary>
              </div>
            )}

            {/* Contact Info */}
            {(job?.contact_name || job?.contact_email || job?.contact_phone) && (
              <div className="mt-4 pt-4 border-t border-gray-100">
                <h4 className="text-sm font-semibold text-gray-900 mb-2">HR Contact</h4>
                <ul className="text-sm text-gray-700 space-y-1">
                  {job?.contact_name && <li><span className="text-gray-500">Name:</span> {job.contact_name}</li>}
                  {job?.contact_email && /^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/.test(job.contact_email) && (
                    <li>
                      <span className="text-gray-500">Email:</span>{' '}
                      <a href={`mailto:${job.contact_email}`} className="text-ocean-600 hover:underline">{job.contact_email}</a>
                    </li>
                  )}
                  {job?.contact_phone && /^[+]?[\d\s\-()]{7,20}$/.test(job.contact_phone) && (
                    <li>
                      <span className="text-gray-500">Phone:</span>{' '}
                      <a href={`tel:${job.contact_phone}`} className="text-ocean-600 hover:underline">{job.contact_phone}</a>
                    </li>
                  )}
                </ul>
              </div>
            )}
          </aside>
        )}
      </div>
      )} {/* end Overview tab conditional */}
    </div>
  );
}
