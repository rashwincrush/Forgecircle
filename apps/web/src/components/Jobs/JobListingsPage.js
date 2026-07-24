import React, { useState, useEffect, useCallback, useRef, useMemo } from 'react';
import { Link, useSearchParams, useNavigate } from 'react-router-dom';
import useJobsRealtime from '../../hooks/useJobsRealtime';
import {
  MagnifyingGlassIcon,
  FunnelIcon,
  Squares2X2Icon,
  ListBulletIcon,
  MapPinIcon,
  BriefcaseIcon,
  ClockIcon,
  ShareIcon,
  PlusIcon,
  BellIcon,
  BookmarkIcon,
  DocumentTextIcon,
  CurrencyDollarIcon,
  CalendarIcon,
  XMarkIcon,
  AcademicCapIcon,
  UserGroupIcon,
  UsersIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { coalesceAppUrl, getJobLogoUrl, getJobCompanyName, getSourceType, getOpportunitySourceBadge, computeJobApplyState } from '../../utils/jobs';
import { toggleJobVisibility } from '../../services/jobService';
import { sanitizeJobDescription } from '../../utils/sanitize';
import { mapJobError } from '../../utils/jobErrors';
import logger from '../../utils/logger';
import { jobAnalytics } from '../../utils/jobAnalytics';
import { useApproval } from '../../hooks/useApproval';
import { getApplicantsCount } from '../../utils/applicants';
import { requestConnectionForJob } from '../../utils/connections';
import toast from 'react-hot-toast';
import { useNotification } from '../common/NotificationCenter';
import { shareJob } from '../../utils/share';
import BookmarkButton from './BookmarkButton';
import { toggleBookmarkRPC } from '../../utils/bookmarks';
import ApplyDialog from './ApplyDialog';
import { getAppliedJobIdsForCurrentUser } from '../../utils/jobApplications';
import { buildMessagesPath, buildProfilePath } from '../../utils/canonicalRoutes';
import { useSLOTracker } from '../../hooks/useSLOTracker';
import { useTranslation } from 'react-i18next';

/* ---------- Helpers ---------- */
// eslint-disable-next-line no-unused-vars
const timeAgo = (date) => {
  if (!date) return '';
  const seconds = Math.floor((new Date() - new Date(date)) / 1000);
  let interval = seconds / 31536000;
  if (interval > 1) return Math.floor(interval) + ' years ago';
  interval = seconds / 2592000;
  if (interval > 1) return Math.floor(interval) + ' months ago';
  interval = seconds / 86400;
  if (interval > 1) return Math.floor(interval) + ' days ago';
  interval = seconds / 3600;
  if (interval > 1) return Math.floor(interval) + ' hours ago';
  interval = seconds / 60;
  if (interval > 1) return Math.floor(interval) + ' minutes ago';
  return Math.floor(seconds) + ' seconds ago';
};

const filterOptions = {
  jobType: [
    { value: 'all', label: "jobs.jobTypeAll" },
    { value: 'full-time', label: "jobs.fullTime" },
    { value: 'part-time', label: "jobs.partTime" },
    { value: 'contract', label: "jobs.contract" },
    { value: 'internship', label: "jobs.internship" },
    { value: 'temporary', label: "jobs.temporary" },
  ],
  experience: [
    { value: 'all', label: "jobs.experienceAll" },
    { value: 'entry', label: "jobs.entryLevel" },
    { value: 'mid', label: "jobs.midLevel" },
    { value: 'senior', label: "jobs.seniorLevel" },
    { value: 'director+', label: "jobs.directorPlus" },
  ],
  salaryRange: [
    { value: 'all', label: "jobs.salaryAll" },
    { value: '0-300000', label: "jobs.salaryUpTo3L" },
    { value: '300000-600000', label: "jobs.salary3LTo6L" },
    { value: '600000-1000000', label: "jobs.salary6LTo10L" },
    { value: '1000000-1500000', label: "jobs.salary10LTo15L" },
    { value: '1500000-', label: "jobs.salaryAbove15L" },
  ],
  postedWithin: [
    { value: 'all', label: "jobs.postedAnytime" },
    { value: '1', label: "jobs.postedToday" },
    { value: '7', label: "jobs.postedLastWeek" },
    { value: '30', label: "jobs.postedLastMonth" },
    { value: '90', label: "jobs.postedLast3Months" },
  ],
};

const resolveJobLogo = (row) =>
  row?.logo_url ??
  row?.logoUrl ??
  row?.company_logo_url ??
  row?.companyLogoUrl ??
  row?.job_logo_url ??
  null;

/* ---------- Small subcomponents that need the bookmark state passed in ---------- */
// Format a date in Asia/Kolkata as dd MMM yyyy
const formatKolkata = (iso) => {
  try {
    return new Intl.DateTimeFormat('en-GB', { day: '2-digit', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' }).format(new Date(iso));
  } catch (_) { return new Date(iso).toLocaleDateString(); }
};

// Consider date-only deadlines as end-of-day Asia/Kolkata time for closing logic
// eslint-disable-next-line no-unused-vars
const isDeadlinePassed = (isoLike) => {
  if (!isoLike) return false;
  try {
    const s = String(isoLike);
    if (/^\d{4}-\d{2}-\d{2}$/.test(s)) {
      // Treat as end-of-day IST
      const ist = new Date(`${s}T23:59:59.999+05:30`);
      return ist < new Date();
    }
    const d = new Date(s);
    // If explicit midnight time, also treat as end-of-day IST to avoid early close
    if (d.getHours() === 0 && d.getMinutes() === 0 && d.getSeconds() === 0) {
      const yyyy = d.getFullYear();
      const mm = String(d.getMonth() + 1).padStart(2, '0');
      const dd = String(d.getDate()).padStart(2, '0');
      const ist = new Date(`${yyyy}-${mm}-${dd}T23:59:59.999+05:30`);
      return ist < new Date();
    }
    return d < new Date();
  } catch {
    return false;
  }
};

const getJobStatusMeta = (job, { isAdmin = false, isEmployer = false } = {}) => {
  const approved = job?.is_approved === true;
  const rejected = job?.is_rejected === true;
  const active = job?.is_active === true;

  // Rejected always wins
  if (rejected) {
    return { label: "jobs.statusRejected", tone: 'danger' };
  }

  // Pending approval (not approved yet, regardless of visibility)
  if (!approved) {
    return { label: "jobs.statusPendingApproval", tone: 'warning' };
  }

  // Approved but active vs paused
  if (approved && active) {
    return { label: "jobs.statusLive", tone: 'success' };
  }

  if (approved && !active) {
    return { label: "jobs.statusPaused", tone: 'muted' };
  }

  // Fallback
  return { label: "jobs.statusPendingApproval", tone: 'warning' };
};

const formatSalary = (job, t) => {
  if (job?.salary_display_inr) return job.salary_display_inr;
  if (job?.salary_range) return job.salary_range;
  if (job?.salary_min != null && job?.salary_max != null) {
    return t('jobs.salaryRange', {
      min: Number(job.salary_min).toLocaleString('en-IN'),
      max: Number(job.salary_max).toLocaleString('en-IN'),
    });
  }
  if (job?.salary_min != null) {
    return t('jobs.salaryMinPlus', { min: Number(job.salary_min).toLocaleString('en-IN') });
  }
  if (job?.salary_max != null) {
    return t('jobs.salaryUpTo', { max: Number(job?.salary_max).toLocaleString('en-IN') });
  }
  return null;
};

const StatusBadge = ({ job, isAdmin, isEmployer }) => {
  const { t } = useTranslation();
  const { label, tone } = getJobStatusMeta(job, { isAdmin, isEmployer });

  const toneClasses = {
    success: 'bg-[var(--fc-text-heading)] text-[var(--fc-text-on-primary)] border-[var(--fc-text-heading)]',
    warning: 'bg-[var(--fc-border-soft)] text-[var(--fc-text-body)] border-[var(--fc-border-strong)]',
    danger: 'bg-[var(--fc-text-heading)] text-[var(--fc-text-on-primary)] border-[var(--fc-text-heading)]',
    muted: 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-body)] border-[var(--fc-border)]',
  }[tone] || 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-body)] border-[var(--fc-border)]';

  return (
    <span className={`inline-flex items-center rounded-full border px-2.5 py-1 text-xs font-medium ${toneClasses}`}>
      {t(label)}
    </span>
  );
};

const JobCard = ({ job, handleBookmark, isBookmarked, onSkillClick, hasApplied = false, onApplied, showMatchExplanation = false }) => {
  const navigate = useNavigate();
  const { t } = useTranslation();
  const { user, userRole, isBlocked } = useAuth();
  const employerId = job?.posted_by || job?.user_id || job?.created_by || job?.employer_id;
  const isOwner = !!(user?.id && (
    [job?.created_by, job?.posted_by, job?.user_id, job?.employer_id, job?.__auth_user_id].some(v => v === user.id)
    || job?.is_owner === true
  ));
  const isApplicantRole = ['alumni', 'student'].includes(userRole);
  const [localIsActive, setLocalIsActive] = useState(job?.is_active ?? true);
  useEffect(() => {
    setLocalIsActive(job?.is_active ?? true);
  }, [job?.id, job?.is_active]);

  const jobView = useMemo(() => ({ ...job, is_active: localIsActive }), [job, localIsActive]);
  const applyState = computeJobApplyState(jobView);
  const quick = applyState.isQuickLink;
  const { canApplyInApp, canApplyExternally, isClosed } = applyState;
  const isAlumniShared = job?.job_origin === 'alumni_shared' || !!job?.shared_by_profile_id;
  const sharer = job?.shared_by_profile || job?.sharer || job?.shared_by;
  const sharerName = [sharer?.first_name, sharer?.last_name].filter(Boolean).join(' ') || sharer?.full_name || job?.shared_by_name || t("jobs.alumni");
  const sharerId = job?.shared_by_profile_id || sharer?.id;
  const ownerOrAdmin = isOwner || ['admin', 'super_admin'].includes(userRole);
  const pauseJob = async () => {
    if (localIsActive === false) return;
    try {
      const result = await toggleJobVisibility(job.id, false);
      if (!result.success) {
        throw new Error(result.error || t('jobs.failedToPauseListing'));
      }
      setLocalIsActive(false);
      if (job) job.is_active = false;
      toast.success(t("jobs.listingPaused"));
    } catch (e) {
      logger.error('Pause listing failed', e);
      toast.error(mapJobError(e));
    }
  };

  const resumeJob = async () => {
    if (localIsActive === true || job?.is_active == null) return;
    try {
      const result = await toggleJobVisibility(job.id, true);
      if (!result.success) {
        throw new Error(result.error || t('jobs.failedToResumeListing'));
      }
      setLocalIsActive(true);
      if (job) job.is_active = true;
      toast.success(t("jobs.listingResumed"));
    } catch (e) {
      logger.error('Resume listing failed', e);
      toast.error(mapJobError(e));
    }
  };


  const [applyOpen, setApplyOpen] = useState(false);
  const [visibilityDialog, setVisibilityDialog] = useState({ open: false, mode: null });
  const href = job?.external_apply_url || coalesceAppUrl(job);
  const titleTrim = (job.title || '').trim();
  const companyNameRaw = (getJobCompanyName(job) || '').trim();
  const showCompanyName = !!companyNameRaw && companyNameRaw !== titleTrim;
  const descTrim = (job.description || '').trim();
  const matchReasons = job?.matched_reasons || null;
  const matchLabel = matchReasons?.match_active
    ? [
        matchReasons.education_level
          ? matchReasons.education_level.charAt(0).toUpperCase() + matchReasons.education_level.slice(1) + "'s"
          : null,
        matchReasons.department || null,
      ].filter(Boolean).join(' · ')
    : '';
  const showDescription = !!descTrim;
  const coalescedDeadline = jobView?.deadline || jobView?.application_deadline || null;

  const rejected = job?.is_rejected === true;
  const isPaused = localIsActive === false && !rejected;
  const canToggleVisibility = ownerOrAdmin && !rejected;

  if (!job) return null;
  return (
    <div className="group relative flex h-full min-h-[520px] flex-col rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] shadow-sm ring-1 ring-transparent transition-[box-shadow,border-color] duration-200 hover:border-[var(--fc-border-strong)] hover:shadow-md hover:ring-[var(--fc-border-soft)]">
      {/* subtle top accent */}
      <div className="pointer-events-none absolute inset-x-0 top-0 h-0.5 rounded-t-2xl bg-[var(--fc-text-heading)]" />
      <div className="flex items-start justify-between mb-3 px-5 pt-5 pb-3 min-h-[120px]">
          <div className="flex items-center flex-1 gap-3 min-w-0">
            <div className="w-12 h-12 rounded-full border border-[var(--fc-border)] bg-[var(--fc-surface)] shadow-sm flex items-center justify-center overflow-hidden shrink-0">
              {getJobLogoUrl(job) ? (
                <img
                  src={getJobLogoUrl(job)}
                  alt={getJobCompanyName(job) || t("jobs.companyLogo")}
                  className="w-full h-full object-contain"
                  loading="lazy"
                />
              ) : (
                <span className="text-xs font-bold uppercase tracking-wide text-[var(--fc-text-body)]">
                  {(getJobCompanyName(job) || '??').slice(0, 2)}
                </span>
              )}
            </div>
            <div className="flex-1 min-w-0">
            <div className="flex items-center gap-2 flex-wrap">
              <h3 className="font-semibold text-[var(--fc-text-heading)] text-[15px] line-clamp-1" title={job.title}>{job.title}</h3>
            </div>
          <div className="flex items-center gap-2 flex-wrap mt-1">
            {showCompanyName && (
              <Link to={`/companies/${job.company_id}`} className="text-xs font-medium text-[var(--fc-text-body)] hover:underline truncate">
                {companyNameRaw}
              </Link>
            )}
            <span className="inline-flex shrink-0 items-center rounded-full border border-[var(--fc-border-strong)] bg-[var(--fc-surface-soft)] px-2 py-0.5 text-[11px] text-[var(--fc-text-body)]">
              {quick ? t("jobs.quickLink") : t("jobs.inApp")}
            </span>
            {job?.placement_drive_id && (
              <span className="inline-flex max-w-[160px] shrink-0 items-center truncate rounded-full border border-[var(--fc-border-strong)] bg-[var(--fc-border-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-text-body)]" title={job.placement_drive_title || t('jobs.placementDrive')}>
                {job.placement_drive_title ? t('jobs.driveTitle', { title: job.placement_drive_title }) : t('jobs.placementDrive')}
              </span>
            )}
            {/* FC-UI-10: Opportunity source badge (non-campus, to avoid duplication) */}
            {(() => {
              const badge = getOpportunitySourceBadge(job);
              if (!badge || job?.placement_drive_id) return null;
              return (
                <span className="inline-flex shrink-0 items-center rounded-full border border-[var(--fc-border-strong)] bg-[var(--fc-border-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-text-body)]">
                  {badge.label}
                </span>
              );
            })()}
            {showMatchExplanation && matchLabel && (
              <span className="inline-flex items-center gap-1 rounded-full border border-[var(--fc-success)] bg-[var(--fc-success-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-success-text)]" title={t('jobs.matchedEducation', { label: matchLabel })}>
                🎓 <span className="truncate max-w-[160px]">{matchLabel}</span>
              </span>
            )}
            {job?.alumni_colleague_count > 0 && (
              <span className="inline-flex items-center gap-1 rounded-full border border-[var(--fc-primary)] bg-[var(--fc-primary-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-primary-text)]" title={t('jobs.alumniWorkAtCompany', { count: job.alumni_colleague_count })}>
                <UsersIcon className="h-3 w-3" /> {t('jobs.alumniHere', { count: job.alumni_colleague_count })}
              </span>
            )}
          </div>
          {isAlumniShared && (
            <div className="mt-1 text-xs text-[var(--fc-text-body)]">{t("jobs.sharedBy")}{' '}
              {sharerId ? (
                <Link to={buildProfilePath(sharerId)} className="font-medium text-[var(--fc-text-heading)] hover:underline">
                  {sharerName}
                </Link>
              ) : (
                <span className="font-medium">{t("jobs.alumni")}</span>
              )}
            </div>
          )}
          </div>
        </div>
        <div className="flex flex-col items-end gap-1 flex-shrink-0 ml-2">
          <StatusBadge
            job={job}
            isAdmin={['admin', 'super_admin'].includes(userRole)}
            isEmployer={userRole === 'employer'}
          />
          <div className="flex items-center gap-1 relative z-10">
            <button onClick={() => shareJob(job)} className="inline-flex h-9 w-9 items-center justify-center rounded-full hover:bg-[var(--fc-border-soft)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2" aria-label={t("jobs.shareJob")}>
              <ShareIcon className="w-4 h-4 text-[var(--fc-text-muted)]" />
            </button>

            <BookmarkButton
              jobId={job.id}
              isBookmarked={isBookmarked}
              handleBookmark={handleBookmark}
            />
          </div>
          {canToggleVisibility && (
            <button
              onClick={() =>
                setVisibilityDialog({
                  open: true,
                  mode: isPaused ? 'resume' : 'pause',
                })
              }
              className="inline-flex items-center justify-center h-7 px-2 rounded-full border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] text-[11px] font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-border-soft)] hover:border-[var(--fc-border-strong)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-border-strong)] focus-visible:ring-offset-2 focus-visible:ring-offset-white/80"
              title={isPaused ? t("jobs.resumeListing") : t("jobs.pauseListing")}
            >
              {isPaused ? t("jobs.resumeListing") : t("jobs.pauseListing")}
            </button>
          )}
        </div>
      </div>
      <div className="mb-2 px-5 min-h-[88px]">
        <p className="text-[var(--fc-text-body)] text-sm line-clamp-4">{showDescription ? sanitizeJobDescription(descTrim) : t("jobs.noDescription")}</p>
      </div>
      {quick && (
        <div className="px-5 mb-4">
          <p className="text-xs text-[var(--fc-text-muted)]">{t("jobs.externalListingNotice")}</p>
        </div>
      )}
      <div className="min-h-[72px] mb-4 px-5">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-sm">
        {!!job.location && (
          <div className="flex items-center text-[var(--fc-text-body)]">
            <MapPinIcon className="w-4 h-4 mr-2 flex-shrink-0" />
            <span className="truncate">{job.location}</span>
          </div>
        )}
        {!!job.job_type && (
          <div className="flex items-center text-[var(--fc-text-body)]">
            <BriefcaseIcon className="w-4 h-4 mr-2 flex-shrink-0" />
            <span className="capitalize truncate">{job.job_type}</span>
          </div>
        )}
        {!!job.experience_level && (
          <div className="flex items-center text-[var(--fc-text-body)]">
            <ClockIcon className="w-4 h-4 mr-2 flex-shrink-0" />
            <span className="capitalize truncate">{job.experience_level}</span>
          </div>
        )}
        {formatSalary(job, t) && (
          <div className="flex items-center text-[var(--fc-text-body)] col-span-2">
            <CurrencyDollarIcon className="w-4 h-4 mr-2 flex-shrink-0" />
            <span>{formatSalary(job, t)}</span>
          </div>
        )}
        {coalescedDeadline && (
          <div className="flex items-center text-[var(--fc-text-body)] col-span-2">
            <CalendarIcon className="w-4 h-4 mr-2 flex-shrink-0" />
            <span>{t('jobs.deadline', { date: formatKolkata(coalescedDeadline) })}</span>
          </div>
        )}
        </div>
      </div>
      <div className="px-5 mb-3 min-h-[48px]">
        {(() => {
          const raw = job.skills;
          const arr = Array.isArray(raw)
            ? raw
            : typeof raw === 'string'
              ? raw.split(',').map((s) => s.trim()).filter(Boolean)
              : [];
          if (!arr.length) {
            return <p className="text-xs text-[var(--fc-text-muted)] italic">{t("jobs.noSkillsListed")}</p>;
          }
          return (
            <div>
              <p className="text-xs font-medium text-[var(--fc-text-muted)] mb-1">{t("jobs.skillsRequired")}</p>
              <div className="flex flex-wrap gap-1">
                {arr.slice(0, 5).map((skill, idx) => (
                  <button
                    key={idx}
                    type="button"
                    onClick={() => onSkillClick && onSkillClick(skill)}
                    className="inline-flex items-center rounded-full border border-[var(--fc-border-strong)] bg-[var(--fc-border-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-border-strong)] focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-[var(--fc-text-heading)]"
                  >
                    {skill}
                  </button>
                ))}
              </div>
            </div>
          );
        })()}
      </div>
      <div className="mt-auto border-t border-[var(--fc-border-soft)] pt-4 px-5 pb-5">
        <div className="flex justify-between items-center mb-3 min-h-[24px]">
          {(() => { const count = getApplicantsCount(job); return (count !== null && count > 0) ? (
            <span className="text-sm text-[var(--fc-text-body)]">{t('jobs.applicantCount', { count })}</span>
          ) : <span className="text-sm text-transparent select-none">&nbsp;</span>; })()}
        </div>
        <div className="space-y-2">
          {isAlumniShared && sharerId && user?.id && user.id !== sharerId && !isBlocked && (
            <button
              onClick={() => navigate(buildMessagesPath({ peer: sharerId, job: job.id, source: 'job_lead' }))}
              className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg border-2 border-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-heading)] transition-[colors,opacity,transform,shadow] duration-200 ease-out hover:bg-[var(--fc-text-heading)] hover:text-[var(--fc-text-on-primary)] focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
            >{t("jobs.messageAlumni")}</button>
          )}
          {!isAlumniShared && isApplicantRole && employerId && !isOwner && (
            <button
              onClick={async () => {
                try { await requestConnectionForJob(job.id, employerId, user?.id); } catch (error) {
                  logger.error('Failed to request connection:', error);
                  toast.error(t("jobs.connectionRequestFailed"));
                }
                navigate(`/messages?peer=${employerId}&job=${job.id}`);
              }}
              className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg border-2 border-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-heading)] transition-[colors,opacity,transform,shadow] duration-200 ease-out hover:bg-[var(--fc-text-heading)] hover:text-[var(--fc-text-on-primary)] focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
            >{t("jobs.askEmployer")}</button>
          )}
          <Link to={`/jobs/${job.id}`} className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg border border-[var(--fc-border-strong)] px-4 text-sm font-medium text-[var(--fc-text-body)] transition hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)]">{t("jobs.viewDetails")}</Link>
          {quick || isAlumniShared ? (
            (canApplyExternally || !!href) ? (
              <button
                onClick={() => { const url = href; if (!url) return; window.open(url, '_blank', 'noopener'); }}
                aria-label={t("jobs.applyExternally")}
                className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
              >{t("jobs.applyExternally")}</button>
            ) : (
              <Link to={`/jobs/${job.id}`} className="w-full inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-body)] text-sm hover:bg-[var(--fc-surface-soft)]">{t("jobs.viewInstructions")}</Link>
            )
          ) : (userRole === 'employer' && isOwner) ? (
            <Link to={`/jobs/${job.id}/manage`} className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2">{t("jobs.manageApplications")}{(() => { const count = getApplicantsCount(job); return count !== null && count > 0 ? (
                <span className="ml-2 rounded-full bg-[var(--fc-surface)] px-2 py-0.5 text-xs text-[var(--fc-text-heading)]">{count}</span>
              ) : null; })()}
            </Link>
          ) : (userRole === 'employer' && !isOwner) ? (
            !isClosed ? (
              <button
                type="button"
                className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
                aria-label={t("jobs.acceptingApplications")}
                aria-disabled="true"
              >{t("jobs.acceptingApplications")}</button>
            ) : (
              <button
                type="button"
                className="w-full inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed"
                aria-label={t("jobs.applicationsClosed")}
                aria-disabled="true"
              >{t("jobs.applicationsClosed")}</button>
            )
          ) : hasApplied ? (
            <button disabled className="w-full inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed">{t("jobs.applicationSubmitted")}</button>
          ) : canApplyInApp ? (
            <button
              onClick={() => setApplyOpen(true)}
              className="inline-flex min-h-[44px] w-full items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
            >{t("jobs.applyNow")}</button>
          ) : (
            <button disabled className="w-full inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed">{t("jobs.applicationsClosed")}</button>
          )}
          {!quick && (
            <ApplyDialog
              open={applyOpen}
              onClose={() => setApplyOpen(false)}
              jobId={job.id}
              deadline={coalescedDeadline}
              onSuccess={() => { if (onApplied) onApplied(job.id); }}
            />
          )}

        </div>
      </div>
      {visibilityDialog.open && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40">
          <div className="bg-[var(--fc-surface)] rounded-2xl shadow-xl max-w-md w-full mx-4 p-6">
            <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-2">
              {visibilityDialog.mode === 'pause'
                ? t("jobs.pauseListingConfirm")
                : t("jobs.resumeListingConfirm")}
            </h2>
            <p className="text-sm text-[var(--fc-text-body)] mb-6">
              {visibilityDialog.mode === 'pause'
                ? t("jobs.pauseListingBody")
                : t("jobs.resumeListingBody")}
            </p>
            <div className="flex justify-end gap-3">
              <button
                type="button"
                onClick={() => setVisibilityDialog({ open: false, mode: null })}
                className="rounded-lg border border-[var(--fc-border-strong)] px-4 py-2 text-sm font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
              >{t("common.cancel")}</button>
              <button
                type="button"
                onClick={async () => {
                  const mode = visibilityDialog.mode;
                  setVisibilityDialog({ open: false, mode: null });
                  if (mode === 'pause') {
                    await pauseJob();
                  } else if (mode === 'resume') {
                    await resumeJob();
                  }
                }}
                className="rounded-lg bg-[var(--fc-text-heading)] px-4 py-2 text-sm font-medium text-[var(--fc-text-on-primary)] hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
              >
                {visibilityDialog.mode === 'pause' ? t("jobs.pauseListing") : t("jobs.resumeListing")}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

const JobListItem = ({ job, handleBookmark, isBookmarked, onSkillClick, hasApplied = false, onApplied, showMatchExplanation = false }) => {
  const navigate = useNavigate();
  const { t } = useTranslation();
  const { user, userRole } = useAuth();
  const employerId = job?.posted_by || job?.user_id || job?.created_by || job?.employer_id;
  const isOwner = !!(user?.id && (
    [job?.created_by, job?.posted_by, job?.user_id, job?.employer_id, job?.__auth_user_id].some(v => v === user.id)
    || job?.is_owner === true
  ));
  const applyState = computeJobApplyState(job);
  const quick = applyState.isQuickLink;
  const { canApplyInApp, canApplyExternally, isClosed } = applyState;
  const matchReasons = job?.matched_reasons || null;
  const matchLabel = matchReasons?.match_active
    ? [
        matchReasons.education_level
          ? matchReasons.education_level.charAt(0).toUpperCase() + matchReasons.education_level.slice(1) + "'s"
          : null,
        matchReasons.department || null,
      ].filter(Boolean).join(' · ')
    : '';
  const ownerOrAdmin = isOwner || ['admin', 'super_admin'].includes(userRole);
  // eslint-disable-next-line no-unused-vars
  const pauseJob = async () => {
    if (job?.is_active === false) return;
    try {
      const result = await toggleJobVisibility(job.id, false);
      if (!result.success) {
        throw new Error(result.error || t('jobs.failedToPauseListing'));
      }
      toast.success(t("jobs.listingPaused"));
    } catch (e) {
      logger.error('Pause listing failed', e);
      toast.error(mapJobError(e));
    }
  };

  // eslint-disable-next-line no-unused-vars
  const resumeJob = async () => {
    if (job?.is_active === true || job?.is_active == null) return;
    try {
      const result = await toggleJobVisibility(job.id, true);
      if (!result.success) {
        throw new Error(result.error || t('jobs.failedToResumeListing'));
      }
      toast.success(t("jobs.listingResumed"));
    } catch (e) {
      logger.error('Resume listing failed', e);
      toast.error(mapJobError(e));
    }
  };
  const [applyOpen, setApplyOpen] = useState(false);
  // eslint-disable-next-line no-unused-vars
  const [_visibilityDialog2, setVisibilityDialog2] = useState({ open: false, mode: null });

  const coalescedDeadline = job?.deadline || job?.application_deadline || null;
  const rejected = job?.is_rejected === true;
  const isPaused = job?.is_active === false && !rejected;
  const canToggleVisibility = ownerOrAdmin && !rejected;

  if (!job) return null;
  return (
    <div className="glass-card rounded-lg p-4 hover:shadow-lg transition-shadow flex flex-col sm:flex-row items-start gap-4 border border-transparent min-h-[140px]">
      <div className="w-12 h-12 rounded-full border border-[var(--fc-border)] bg-[var(--fc-surface)] shadow-sm flex items-center justify-center overflow-hidden flex-shrink-0">
        {getJobLogoUrl(job) ? (
          <img
            src={getJobLogoUrl(job)}
            alt={getJobCompanyName(job) || t("jobs.companyLogo")}
            className="w-full h-full object-contain"
            loading="lazy"
          />
        ) : (
          <span className="text-[10px] text-[var(--fc-text-muted)] text-center px-1 leading-tight">{t("jobs.logoFallback")}</span>
        )}
      </div>
      <div className="flex-1">
        <div className="flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <Link to={`/jobs/${job.id}`} className="line-clamp-1 text-lg font-bold text-[var(--fc-text-heading)] transition-colors duration-200 hover:text-[var(--fc-text-body)]" title={job.title}>
              {job.title}
            </Link>
            <span className="inline-flex items-center px-2 py-0.5 rounded-full text-[11px] bg-[var(--fc-surface-soft)] text-[var(--fc-text-body)] border border-[var(--fc-border)]">
              {quick ? t("jobs.quickLink") : t("jobs.inApp")}
            </span>
          </div>
          <StatusBadge
            job={job}
            isAdmin={['admin', 'super_admin'].includes(userRole)}
            isEmployer={userRole === 'employer'}
          />
        </div>
        <div className="flex items-center gap-1 mb-2">
          {(() => { const cn = (getJobCompanyName(job) || '').trim(); return (cn && cn !== (job.title || '').trim()) ? (
            <Link to={`/companies/${job.company_id}`} className="font-medium text-[var(--fc-text-body)] hover:underline">{cn}</Link>
          ) : null; })()}
        </div>
        <p className="text-[var(--fc-text-body)] text-sm mt-2 mb-2 line-clamp-2">{(() => { const d = (job.description || '').trim(); return d ? `${d.slice(0, 160)}...` : t("jobs.noDescription"); })()}</p>
        {quick && (
          <p className="text-xs text-[var(--fc-text-muted)] mb-3">{t("jobs.externalListingNotice")}</p>
        )}
        <div className="flex flex-wrap items-center gap-2 text-sm text-[var(--fc-text-body)]">
          {!!job.location && (
            <span className="inline-flex items-center gap-1">
              <MapPinIcon className="w-4 h-4" />
              {job.location}
            </span>
          )}
          {!!job.job_type && (
            <span className="inline-flex items-center gap-1">
              <BriefcaseIcon className="w-4 h-4" />
              {job.job_type}
            </span>
          )}
          {showMatchExplanation && matchLabel && (
            <span className="inline-flex items-center gap-1 rounded-full border border-[var(--fc-success)] bg-[var(--fc-success-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-success-text)]" title={t('jobs.matchedEducation', { label: matchLabel })}>
              🎓 {matchLabel}
            </span>
          )}
          {job?.alumni_colleague_count > 0 && (
            <span className="inline-flex items-center gap-1 rounded-full border border-[var(--fc-primary)] bg-[var(--fc-primary-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-primary-text)]" title={t('jobs.alumniWorkAtCompany', { count: job.alumni_colleague_count })}>
              <UsersIcon className="h-3 w-3" /> {t('jobs.alumniHere', { count: job.alumni_colleague_count })}
            </span>
          )}
        </div>
        <div className="flex flex-wrap items-center gap-3 text-sm text-[var(--fc-text-body)] mt-2">
          {formatSalary(job, t) && (
            <span className="inline-flex items-center gap-1">
              <CurrencyDollarIcon className="w-4 h-4" />
              {formatSalary(job, t)}
            </span>
          )}
          {coalescedDeadline && (
            <span className="inline-flex items-center gap-1">
              <CalendarIcon className="w-4 h-4" />
              {t('jobs.deadline', { date: formatKolkata(coalescedDeadline) })}
            </span>
          )}
        </div>
        {(() => {
          const raw = job.skills;
          const arr = Array.isArray(raw)
            ? raw
            : typeof raw === 'string'
              ? raw.split(',').map((s) => s.trim()).filter(Boolean)
              : [];
          if (!arr.length) return null;
          return (
            <div className="mt-2">
              <p className="text-xs font-medium text-[var(--fc-text-muted)] mb-1">{t("jobs.skillsRequired")}</p>
              <div className="flex flex-wrap gap-1">
                {arr.slice(0, 5).map((skill, idx) => (
                  <button
                    key={idx}
                    type="button"
                    onClick={() => onSkillClick && onSkillClick(skill)}
                    className="inline-flex items-center rounded-full border border-[var(--fc-border-strong)] bg-[var(--fc-border-soft)] px-2 py-0.5 text-[11px] font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-border-strong)] focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-[var(--fc-text-heading)]"
                  >
                    {skill}
                  </button>
                ))}
              </div>
            </div>
          );
        })()}
      </div>
      <div className="flex flex-col items-end justify-between self-stretch pt-2 sm:pt-0">
        <div className="flex flex-col items-end gap-1">
          <div className="flex items-center">
            <button onClick={() => shareJob(job)} className="p-2 rounded-full hover:bg-[var(--fc-border-soft)]" aria-label={t("jobs.shareJob")}>
              <ShareIcon className="w-5 h-5 text-[var(--fc-text-muted)]" />
            </button>
            <BookmarkButton jobId={job.id} isBookmarked={isBookmarked} handleBookmark={handleBookmark} />
          </div>
          {canToggleVisibility && (
            <button
              onClick={() =>
                setVisibilityDialog2({
                  open: true,
                  mode: isPaused ? 'resume' : 'pause',
                })
              }
              className="mt-0.5 inline-flex items-center justify-center h-8 px-2 rounded-full border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] text-[11px] font-medium text-[var(--fc-text-body)] hover:bg-[var(--fc-border-soft)] hover:border-[var(--fc-border-strong)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-border-strong)] focus-visible:ring-offset-2"
              title={isPaused ? t("jobs.resumeListing") : t("jobs.pauseListing")}
            >
              {isPaused ? t("jobs.resumeListing") : t("jobs.pauseListing")}
            </button>
          )}
        </div>
        <div className="flex flex-col sm:flex-row gap-2 mt-4">
          {employerId && !isOwner && (
            <button
              className="btn-secondary-outline px-4 py-2 rounded-lg text-sm"
              onClick={async () => {
                try { await requestConnectionForJob(job.id, employerId, user?.id); } catch (error) { logger.error('Failed to request connection:', error); }
                navigate(`/messages?peer=${employerId}&job=${job.id}`);
              }}
            >{t("jobs.askEmployer")}</button>
          )}
          <Link to={`/jobs/${job.id}`} className="inline-flex min-h-[44px] items-center justify-center rounded-lg border border-[var(--fc-border-strong)] px-4 py-2 text-sm font-medium text-[var(--fc-text-body)] hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)]">{t("jobs.viewDetails")}</Link>
          {(isOwner || ['admin', 'super_admin'].includes(userRole)) ? (
            <Link to={`/jobs/${job.id}/manage`} className="inline-flex min-h-[44px] items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2">{t("jobs.manageApplications")}{(() => { const count = getApplicantsCount(job); return count !== null && count > 0 ? (
                <span className="ml-2 rounded-full bg-[var(--fc-surface)] px-2 py-0.5 text-xs text-[var(--fc-text-heading)]">{count}</span>
              ) : null; })()}
            </Link>
          ) : (userRole === 'employer' && !isOwner) ? (
            !isClosed ? (
              <button
                type="button"
                className="inline-flex min-h-[44px] items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
                aria-label={t("jobs.acceptingApplications")}
                aria-disabled="true"
              >{t("jobs.acceptingApplications")}</button>
            ) : (
              <button
                type="button"
                className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed"
                aria-label={t("jobs.applicationsClosed")}
                aria-disabled="true"
              >{t("jobs.applicationsClosed")}</button>
            )
          ) : quick ? (
            canApplyExternally ? (
              <button
                className="inline-flex min-h-[44px] items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
                onClick={() => { const url = coalesceAppUrl(job); if (!url) return; window.open(url, '_blank', 'noopener'); }}
                aria-label={t("jobs.applyOnEmployerSite")}
              >{t("jobs.applyOnEmployerSite")}</button>
            ) : (
              <button disabled className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed">{t("jobs.applicationsClosed")}</button>
            )
          ) : hasApplied ? (
            <button disabled className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed">{t("jobs.applicationSubmitted")}</button>
          ) : canApplyInApp ? (
            <button
              className="inline-flex min-h-[44px] items-center justify-center rounded-lg bg-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-on-primary)] transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
              onClick={() => setApplyOpen(true)}
            >{t("jobs.applyNow")}</button>
          ) : (
            <button disabled className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg border-2 border-[var(--fc-border)] text-[var(--fc-text-muted)] text-sm cursor-not-allowed">{t("jobs.applicationsClosed")}</button>
          )}
          {!quick && (
            <ApplyDialog
              open={applyOpen}
              onClose={() => setApplyOpen(false)}
              jobId={job.id}
              deadline={coalescedDeadline}
              onSuccess={() => { if (onApplied) onApplied(job.id); }}
            />
          )}
        </div>
      </div>
    </div>
  );
};

const JobListingsPage = () => {
  const { user, loading: authLoading, userRole, profile } = useAuth();
  const { loading: apprLoading, isApprovedEmployer } = useApproval();
  const { t } = useTranslation();
  const navigateJob = useNavigate();
  // Whitelist of allowed sort columns to prevent column enumeration
  const ALLOWED_SORT_COLUMNS = ['created_at', 'title', 'deadline', 'location', 'company_name', 'updated_at', 'salary_min', 'salary_max'];
  const validateSortColumn = (col) => ALLOWED_SORT_COLUMNS.includes(col) ? col : 'created_at';
  const goPostJob = () => {
    const isAdminLocal = ['admin', 'super_admin'].includes(userRole);
    if (!isApprovedEmployer && !isAdminLocal) {
      toast.error(t("jobs.employerNotApproved"));
      return;
    }
    navigateJob('/jobs/post');
  };

  const [searchParams, setSearchParams] = useSearchParams();
  const notification = useNotification();
  const jobListSLO = useSLOTracker('job_listings_fetch', 3000);
  const [viewMode, setViewMode] = useState(searchParams.get('view') || 'grid');
  const [loading, setLoading] = useState(true);
  const [jobs, setJobs] = useState([]);
  const [totalJobs, setTotalJobs] = useState(0);
  const [searchTerm, setSearchTerm] = useState(searchParams.get('q') || '');
  const [searchQuery, setSearchQuery] = useState(searchParams.get('q') || '');
  const [skillsFilter, setSkillsFilter] = useState(searchParams.get('skills') || '');
  const [filters, setFilters] = useState({
    jobType: searchParams.get('jobType') || 'all',
    experience: searchParams.get('experience') || 'all',
    salaryRange: searchParams.get('salaryRange') || 'all',
    postedWithin: searchParams.get('postedWithin') || 'all',
  });
  const [currentPage, setCurrentPage] = useState(parseInt(searchParams.get('page') || '1', 10));
  const [pageSize] = useState(12);
  const [totalPages, setTotalPages] = useState(0);
  const [sortBy, setSortBy] = useState(searchParams.get('sort') || 'created_at,desc');
  const [bookmarkedJobs, setBookmarkedJobs] = useState([]);
  const [appliedJobIds, setAppliedJobIds] = useState([]);
  const rawSourceQS = searchParams.get('source') || 'all';
  const canonicalSource = rawSourceQS === 'quick' ? 'quick_link' : rawSourceQS === 'internal' ? 'in_app' : rawSourceQS;
  // FC-UI-10: Support opportunity source filters (campus/employer/alumni) alongside legacy source_type filters
  // FC-014 P2: Derived from searchParams (not useState) so sidebar navigation updates the filter reactively
  const sourceFilter = ['quick_link', 'in_app', 'campus', 'employer', 'alumni'].includes(canonicalSource) ? canonicalSource : 'all';
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [statusFilter, setStatusFilter] = useState(() => {
    const statusParam = (searchParams.get('status') || '').toLowerCase();
    return ['admin', 'super_admin', 'employer'].includes(userRole) && statusParam ? statusParam : 'all';
  }); // all | live | paused
  const [approvalFilter, setApprovalFilter] = useState(searchParams.get('approval') || 'all');
  const [matchMyEducation, setMatchMyEducation] = useState(searchParams.get('matchEducation') === 'true');

  const fetchController = useRef(null);
  const filtersRef = useRef(null);
  const [filtersOpen, setFiltersOpen] = useState(false);

  const bookmarkedSet = useMemo(() => new Set(bookmarkedJobs || []), [bookmarkedJobs]);
  const appliedSet = useMemo(() => new Set(appliedJobIds || []), [appliedJobIds]);

  useEffect(() => {
    if (!user?.id) {
      setBookmarkedJobs([]);
      return;
    }
    let cancelled = false;
    (async () => {
      const { data: ids, error: idsErr } = await supabase
        .from('job_bookmarks')
        .select('job_id')
        .eq('user_id', user.id);
      if (!cancelled && !idsErr) {
        setBookmarkedJobs((ids || []).map(r => r.job_id));
      }
    })();
    return () => { cancelled = true; };
  }, [user?.id]);

  const toggleFilters = useCallback(() => {
    setFiltersOpen((prev) => {
      const next = !prev;
      if (next) {
        // Opening: scroll and focus the first filter control
        setTimeout(() => {
          try {
            if (filtersRef.current) {
              filtersRef.current.scrollIntoView({ behavior: 'smooth', block: 'start' });
              const firstSelect = filtersRef.current.querySelector('select');
              if (firstSelect) firstSelect.focus();
            }
          } catch (_) { /* noop */ }
        }, 0);
      }
      return next;
    });
  }, []);

  const statusFilterAllowed = useMemo(() => ['employer', 'admin', 'super_admin'].includes(userRole), [userRole]);
  const statusFilterOptions = useMemo(() => {
    if (!statusFilterAllowed) {
      return [
        { value: 'all', label: "jobs.statusAll" },
        { value: 'live', label: "jobs.statusLive" },
        { value: 'paused', label: "jobs.statusPaused" },
      ];
    }
    if (['admin', 'super_admin'].includes(userRole)) {
      return [
        { value: 'all', label: "jobs.statusAll" },
        { value: 'live', label: "jobs.statusLive" },
        { value: 'paused', label: "jobs.statusPaused" },
        { value: 'pending', label: "jobs.statusPendingApproval" },
        { value: 'disabled', label: "jobs.statusDisabled" },
        { value: 'rejected', label: "jobs.statusRejected" },
      ];
    }
    return [
      { value: 'all', label: "jobs.statusAll" },
      { value: 'live', label: "jobs.statusLive" },
      { value: 'paused', label: "jobs.statusPaused" },
    ];
  }, [statusFilterAllowed, userRole]);

  useEffect(() => {
    if (!statusFilterAllowed) {
      if (statusFilter !== 'all') setStatusFilter('all');
      return;
    }
    const qsStatus = (searchParams.get('status') || 'all').toLowerCase();
    if (qsStatus !== statusFilter) {
      setStatusFilter(qsStatus);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilterAllowed, searchParams]);

  const fetchJobs = useCallback(async () => {
    if (fetchController.current) fetchController.current.abort();
    fetchController.current = new AbortController();

    setLoading(true);
    jobListSLO.start();
    if (process.env.NODE_ENV !== 'production') {
      logger.log('Fetching jobs with filters:', { searchQuery, sortBy, currentPage });
    }

    const [sortCol, sortDir] = (sortBy || 'created_at,desc').split(',');
    const isEmployer = userRole === 'employer';
    const isAdmin = ['admin', 'super_admin'].includes(userRole);
    // eslint-disable-next-line no-unused-vars
    const effectiveStatus = statusFilterAllowed ? statusFilter : 'all';

    let data = null; let error = null;

    if (isAdmin) {
      // Admins query the jobs table directly; RLS already grants them full visibility.
      let q = supabase
        .from('jobs')
        .select('*, companies(name, logo_url)', { count: 'exact' });

      if (searchQuery && String(searchQuery).trim()) {
        const s = String(searchQuery).trim();
        q = q.or(`title.ilike.%${s}%,location.ilike.%${s}%,company_name.ilike.%${s}%`);
      }

      // Skills filter: uses GIN index for fast array-contains query
      if (skillsFilter && String(skillsFilter).trim()) {
        const skills = String(skillsFilter).trim().split(',').map(s => s.trim()).filter(Boolean);
        if (skills.length > 0) {
          q = q.contains('skills', skills);
        }
      }

      const ascending = (sortDir || 'desc').toLowerCase() === 'asc';
      q = q.order(validateSortColumn(sortCol), { ascending });
      q = q.range((currentPage - 1) * pageSize, currentPage * pageSize - 1);

      const resp = await q;
      if (resp.error) {
        error = resp.error;
      } else {
        data = { items: resp.data || [], total_count: resp.count || 0 };
      }
    } else if (isEmployer) {
      if (approvalFilter && approvalFilter !== 'all') {
        // Employer wants specific status: fetch from base table with ownership + approval predicates
        let q = supabase
          .from('jobs')
          .select('*, companies(name, logo_url)', { count: 'exact' })
          .or(`posted_by.eq.${user?.id},user_id.eq.${user?.id},created_by.eq.${user?.id}`);

        if (approvalFilter === 'approved') {
          // Explicitly approved and active
          q = q.eq('is_approved', true).eq('is_active', true).neq('is_rejected', true);
        }
        if (approvalFilter === 'pending') {
          // Not approved, not rejected, and active (awaiting review)
          q = q
            .neq('is_approved', true)
            .or('is_rejected.is.null,is_rejected.eq.false')
            .eq('is_active', true);
        }
        if (approvalFilter === 'disabled') {
          // Manually disabled by owner/admin (inactive but not rejected)
          q = q
            .eq('is_active', false)
            .or('is_rejected.is.null,is_rejected.eq.false');
        }
        if (approvalFilter === 'rejected') {
          // Explicitly rejected by admin
          q = q.eq('is_rejected', true);
        }

        if (filters.jobType && filters.jobType !== 'all') q = q.eq('job_type', filters.jobType);
        if (filters.experience && filters.experience !== 'all') q = q.eq('experience_level', filters.experience);

        if (filters.salaryRange && filters.salaryRange !== 'all') {
          const [minStr, maxStr] = String(filters.salaryRange).split('-');
          const sMin = minStr ? parseInt(minStr, 10) : null;
          const sMax = maxStr ? (maxStr === '' ? null : parseInt(maxStr, 10)) : null;
          if (sMin !== null) q = q.gte('salary_max', sMin);
          if (sMax !== null) q = q.lte('salary_min', sMax);
        }

        if (filters.postedWithin && filters.postedWithin !== 'all') {
          const days = parseInt(filters.postedWithin, 10);
          if (!Number.isNaN(days)) q = q.gte('created_at', new Date(Date.now() - days * 86400000).toISOString());
        }

        if (searchQuery && String(searchQuery).trim()) {
          const s = String(searchQuery).trim();
          q = q.or(`title.ilike.%${s}%,location.ilike.%${s}%`);
        }

        // Skills filter: uses GIN index for fast array-contains query
        if (skillsFilter && String(skillsFilter).trim()) {
          const skills = String(skillsFilter).trim().split(',').map(s => s.trim()).filter(Boolean);
          if (skills.length > 0) {
            q = q.contains('skills', skills);
          }
        }

        const ascending = (sortDir || 'desc').toLowerCase() === 'asc';
        q = q.order(validateSortColumn(sortCol), { ascending });
        q = q.range((currentPage - 1) * pageSize, currentPage * pageSize - 1);

        const resp = await q;
        if (resp.error) {
          error = resp.error;
        } else {
          data = { items: resp.data || [], total_count: resp.count || 0 };
        }
      } else {
        ({ data, error } = await supabase.rpc('get_my_posted_jobs', {
          p_search_query: searchQuery || null,
          p_sort_by: sortCol || 'created_at',
          p_sort_order: (sortDir || 'desc').toLowerCase(),
          p_limit: pageSize,
          p_offset: (currentPage - 1) * pageSize,
        }));
        // Backfill description if RPC omits it
        if (!error && Array.isArray(data) && data.length > 0) {
          try {
            const ids = data.map(r => r.id).filter(Boolean);
            if (ids.length > 0) {
              const { data: descRows, error: descErr } = await supabase
                .from('jobs')
                .select('id, description, skills')
                .in('id', ids);
              if (!descErr && Array.isArray(descRows)) {
                const descMap = new Map(descRows.map(r => [r.id, (r.description ?? null)]));
                const skillsMap = new Map(descRows.map(r => [r.id, (r.skills ?? null)]));
                data = data.map(r => ({
                  ...r,
                  description: r.description ?? descMap.get(r.id) ?? null,
                  skills: r.skills ?? skillsMap.get(r.id) ?? null,
                }));
              }
            }
          } catch (_) { /* noop */ }
        }
      }
    } else {
      // Public/non-employer: prefer server-side v5 for accurate counts and paging
      const jobTypeParam = (filters.jobType && filters.jobType !== 'all') ? filters.jobType : null;
      const expParam = (filters.experience && filters.experience !== 'all') ? filters.experience : null;
      const industryParam = null;
      let salaryMin = null, salaryMax = null;
      if (filters.salaryRange && filters.salaryRange !== 'all') {
        const [minStr, maxStr] = String(filters.salaryRange).split('-');
        salaryMin = minStr ? parseInt(minStr, 10) : null;
        salaryMax = maxStr ? (maxStr === '' ? null : parseInt(maxStr, 10)) : null;
      }
      const postedSince = (filters.postedWithin && filters.postedWithin !== 'all') ? parseInt(filters.postedWithin, 10) : null;

      // Use education-matching RPC if matchMyEducation is enabled
      if (matchMyEducation && ['alumni', 'student'].includes(userRole)) {
        ({ data, error } = await supabase.rpc('search_jobs_with_education', {
          p_search_query: searchQuery || null,
          p_sort_by: sortCol || 'created_at',
          p_sort_order: (sortDir || 'desc').toLowerCase(),
          p_limit: pageSize,
          p_offset: (currentPage - 1) * pageSize,
          p_job_type: jobTypeParam,
          p_experience_level: expParam,
          p_salary_min: salaryMin,
          p_salary_max: salaryMax,
          p_posted_since_days: postedSince,
          p_match_my_education: true,
          p_source_filter: ['campus', 'employer', 'alumni'].includes(sourceFilter) ? sourceFilter : null,
        }));
        // The RPC returns either array or {items,total_count}; normalize
        if (!error && Array.isArray(data)) {
          data = { items: data, total_count: data.length };
        }
      } else {
        ({ data, error } = await supabase.rpc('get_jobs_public_v5', {
          p_search_query: searchQuery || null,
          p_sort_by: sortCol || 'created_at',
          p_sort_order: (sortDir || 'desc').toLowerCase(),
          p_limit: pageSize,
          p_offset: (currentPage - 1) * pageSize,
          p_job_type: jobTypeParam,
          p_experience_level: expParam,
          p_industry: industryParam,
          p_salary_min: salaryMin,
          p_salary_max: salaryMax,
          p_posted_since_days: postedSince,
          p_source_filter: ['campus', 'employer', 'alumni'].includes(sourceFilter) ? sourceFilter : null,
        }));
      }
      // Fallback ONLY if RPC errors; allow empty results to reflect strict filters (e.g., Pending/Rejected)
      if (error) {
        logger.warn('RPC get_jobs_public_v5 failed, falling back to v_jobs_feed_inr view');
        const { data: viewData, error: viewError } = await supabase
          .from('v_jobs_feed_inr')
          .select('id, title, created_at, updated_at, location, job_type, experience_level, salary_min, salary_max, application_deadline, is_active, is_approved, application_url, company_id, company_name, company_logo_url, applicant_count, salary_range, salary_display, salary_display_inr, description')
          .order(sortCol, { ascending: sortDir === 'asc' })
          .range((currentPage - 1) * pageSize, currentPage * pageSize - 1);
        if (viewError) {
          error = viewError;
        } else {
          data = { items: viewData, total_count: viewData.length };
          error = null;
        }
      }
    }

    if (error) {
      logger.error('Error fetching jobs via RPC:', error);
      toast.error(t("jobs.failedToFetchJobs"));
      setJobs([]);
      setTotalJobs(0);
      setLoading(false);
      jobListSLO.end(false);
      return;
    }

    // Normalize rows (support RPC returning array or {items,total_count})
    let rows = [];
    let totalCount = 0;
    if (!isEmployer) {
      const rawItems = Array.isArray(data) ? data : (data?.items ?? []);
      rows = rawItems.map(j => {
        // Force job-level only: do not inherit company fallbacks
        const explicitCompanyName = j?.company_name ? String(j.company_name).trim() : '';
        const explicitLogo = resolveJobLogo(j);
        const appUrl = coalesceAppUrl(j);
        const computedSource = getSourceType({ ...j, application_url: appUrl });
        const normalized = {
          ...j,
          company_name: explicitCompanyName || null,
          companies: { name: null, logo_url: null }, // prevent any company fallback
          logo_url: explicitLogo || null,
          company_logo_url: explicitLogo || null,
          application_url: appUrl,
          source_type: j?.source_type ?? computedSource,
          description: (
            j?.description ?? j?.job_description ?? j?.summary ?? j?.content_summary ??
            j?.details ?? j?.full_description ?? j?.description_text ?? j?.content ?? null
          ),
        };
        if (!normalized.description && process.env.NODE_ENV !== 'production') {
          try { logger.debug('[Jobs] Missing description keys:', Object.keys(j).slice(0, 12)); } catch (_) { void 0; }
        }
        return normalized;
      });
      totalCount = (Array.isArray(data) ? (data?.[0]?.total_count ?? rawItems.length) : (data?.total_count ?? 0));
    } else {
      rows = (data || []).map(j => {
        const explicitCompanyName = j?.company_name ? String(j.company_name).trim() : '';
        const explicitLogo = resolveJobLogo(j);
        const appUrl = coalesceAppUrl(j);
        const computedSource = getSourceType({ ...j, application_url: appUrl });
        return {
          ...j,
          company_name: explicitCompanyName || null,
          companies: { name: null, logo_url: null }, // prevent any company fallback
          company_logo_url: explicitLogo || null,
          logo_url: explicitLogo || null,
          application_url: appUrl,
          source_type: j?.source_type ?? computedSource,
          description: j?.description ?? j?.job_description ?? j?.summary ?? j?.content_summary ?? null,
        };
      });
      // eslint-disable-next-line no-unused-vars
      const showingCount = jobs.length;
      totalCount = rows.length;
    }

    // Annotate ownership for toggle controls
    const authId = user?.id || null;
    rows = rows.map((job) => ({
      ...job,
      __auth_user_id: job.__auth_user_id ?? authId ?? null,
      is_owner: !!(authId && [job.created_by, job.posted_by, job.user_id, job.employer_id, job.__auth_user_id].some((v) => v === authId)),
    }));

    // Unique/safety
    let uniqueRows = Array.from(new Map(rows.map(job => [job.id, job])).values());
    // eslint-disable-next-line no-unused-vars
    const serverFilteredByDepartment = false;

    // Client filters (until server supports all)
    const matchesFilters = (j) => {
      const approved = j.is_approved === true;
      const rejected = j.is_rejected === true;
      const activeFlag = j.is_active !== false;
      const statusActive = (j.status || '').toLowerCase() === 'active';

      // Apply approval / moderation filter for all users
      if (approvalFilter === 'approved') {
        if (!(approved && activeFlag && !rejected)) return false;
      }
      if (approvalFilter === 'pending') {
        if (!(activeFlag && !approved && !rejected)) return false;
      }
      if (approvalFilter === 'disabled') {
        if (!(j.is_active === false && !rejected)) return false;
      }
      if (approvalFilter === 'rejected') {
        if (!rejected) return false;
      }

      // For non-employers, only show jobs whose status is 'active' and approved/active flags
      if (!isEmployer && !isAdmin && approvalFilter === 'all') {
        if (!(approved && activeFlag && statusActive)) return false;
      }
      // Hide expired jobs (deadline passed) for alumni/students (non-employer, non-admin)
      if (!isEmployer && !(['admin', 'super_admin'].includes(userRole))) {
        if (j.application_deadline && new Date(j.application_deadline) < new Date()) return false;
      }

      // Apply source filter
      if (sourceFilter !== 'all') {
        // FC-UI-10: Opportunity source filters (campus/employer/alumni)
        if (sourceFilter === 'campus' || sourceFilter === 'employer' || sourceFilter === 'alumni') {
          // FC-014 P1: Already filtered server-side via p_source_filter RPC param — skip client-side filter
          // (RPC returns only jobs matching the source, so no additional filtering needed)
        } else {
          // Legacy source_type filters (quick_link/in_app)
          const st = getSourceType(j);
          if (sourceFilter === 'quick_link' && st !== 'quick_link') return false;
          if (sourceFilter === 'in_app' && st !== 'in_app') return false;
        }
      }
      if (filters.jobType !== 'all' && (j.job_type || '').toLowerCase() !== filters.jobType) return false;
      if (filters.experience !== 'all' && (j.experience_level || '').toLowerCase() !== filters.experience) return false;
      if (filters.salaryRange !== 'all') {
        const [minStr, maxStr] = filters.salaryRange.split('-');
        const min = minStr ? parseInt(minStr, 10) : 0;
        const max = maxStr ? parseInt(maxStr, 10) : Infinity;
        const smin = j.salary_min || 0;
        const smax = j.salary_max || 0;
        const anyInRange = (smin >= min && smin <= max) || (smax >= min && smax <= max) || (smin <= min && smax >= max);
        if (!anyInRange) return false;
      }
      if (filters.postedWithin !== 'all') {
        const days = parseInt(filters.postedWithin, 10);
        const created = j.created_at ? new Date(j.created_at) : null;
        if (!created) return false;
        const diffDays = (Date.now() - created.getTime()) / (1000 * 60 * 60 * 24);
        if (diffDays > days) return false;
      }
      return true;
    };
    uniqueRows = uniqueRows.filter(matchesFilters);

    // Set counts
    setTotalJobs(totalCount);
    setTotalPages(Math.max(1, Math.ceil(totalCount / pageSize)));

    setJobs(uniqueRows);
    setLoading(false);
    jobListSLO.end(true);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [searchQuery, sortBy, currentPage, user, userRole, pageSize, filters.experience, filters.jobType, filters.postedWithin, filters.salaryRange, sourceFilter, approvalFilter, matchMyEducation, statusFilter, statusFilterAllowed, skillsFilter]);

  useEffect(() => {
    if (!user?.id || !jobs.length || !bookmarkedJobs.length) return;
    const idSet = new Set(bookmarkedJobs);
    setJobs(prev => {
      if (!prev.length) return prev;
      return [...prev].sort((a, b) => {
        const aB = idSet.has(a.id), bB = idSet.has(b.id);
        if (aB && !bB) return -1;
        if (!aB && bB) return 1;
        return 0;
      });
    });
  }, [user?.id, jobs.length, bookmarkedJobs]);

  useEffect(() => {
    if (!user?.id || !['alumni', 'student'].includes(userRole)) {
      setAppliedJobIds([]);
      return;
    }
    if (!jobs.length) {
      setAppliedJobIds([]);
      return;
    }
    let cancelled = false;
    (async () => {
      try {
        const ids = jobs.map(j => j.id).filter(Boolean);
        if (!ids.length) {
          if (!cancelled) setAppliedJobIds([]);
          return;
        }
        const appliedIds = await getAppliedJobIdsForCurrentUser(ids);
        if (!cancelled) setAppliedJobIds(appliedIds || []);
      } catch (_) {
        if (!cancelled) setAppliedJobIds([]);
      }
    })();
    return () => { cancelled = true; };
  }, [user?.id, userRole, jobs]);

  // Realtime
  const handleRealtimeJobChange = useCallback((payload) => {
    const { eventType } = payload;
    // To keep paging, filters, and counts consistent, only auto-refresh on first page.
    // For other pages, just show a toast and let the user refresh manually.
    if (currentPage !== 1) {
      if (eventType === 'INSERT') {
        toast(t("jobs.newJobPosted"), { icon: 'ℹ️' });
      } else if (eventType === 'UPDATE') {
        toast(t("jobs.jobListingUpdated"), { icon: 'ℹ️' });
      } else if (eventType === 'DELETE') {
        toast(t("jobs.jobListingRemoved"), { icon: 'ℹ️' });
      }
      return;
    }

    // On first page, re-run the main fetch so results stay aligned with filters/sort.
    fetchJobs();
    try { sessionStorage.removeItem('jobsNeedsRefresh'); } catch (_) { /* noop */ }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id]);

  useJobsRealtime({
    userId: user?.id,
    tenantId: profile?.tenant_id,
    onJobs: handleRealtimeJobChange,
    onBookmarks: (data) => {
      // No-op placeholder to satisfy signature; bookmark realtime not used here
      return data;
    },
  });

  // Sync URL
  useEffect(() => {
    const params = new URLSearchParams(searchParams);
    if (searchQuery) params.set('q', searchQuery); else params.delete('q');
    if (skillsFilter) params.set('skills', skillsFilter); else params.delete('skills');
    Object.entries(filters).forEach(([k, v]) => { if (v && v !== 'all') params.set(k, v); else params.delete(k); });
    if (sourceFilter && sourceFilter !== 'all') params.set('source', sourceFilter); else params.delete('source');
    if (matchMyEducation) params.set('matchEducation', 'true'); else params.delete('matchEducation');
    params.set('page', String(currentPage));
    params.set('sort', sortBy);
    if (['admin', 'super_admin', 'employer'].includes(userRole)) {
      if (approvalFilter && approvalFilter !== 'all') params.set('approval', approvalFilter); else params.delete('approval');
    } else {
      params.delete('approval');
    }
    if (statusFilterAllowed) {
      if (statusFilter && statusFilter !== 'all') params.set('status', statusFilter); else params.delete('status');
    } else {
      params.delete('status');
    }
    if (viewMode) params.set('view', viewMode);
    setSearchParams(params, { replace: true });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [searchQuery, skillsFilter, filters, currentPage, sortBy, approvalFilter, viewMode, sourceFilter, matchMyEducation, statusFilter, statusFilterAllowed]);

  useEffect(() => { fetchJobs(); }, [fetchJobs]);

  // Debounce search input
  useEffect(() => {
    const t = setTimeout(() => { setSearchQuery(searchTerm); setCurrentPage(1); }, 300);
    return () => clearTimeout(t);
  }, [searchTerm]);

  // If an edit set the refresh flag, refetch once on mount and clear it
  useEffect(() => {
    const needs = (() => {
      try { return sessionStorage.getItem('jobsNeedsRefresh'); } catch (_) { return null; }
    })();
    if (needs) {
      fetchJobs();
      try { sessionStorage.removeItem('jobsNeedsRefresh'); } catch (_) { /* noop */ }
    }
  }, [fetchJobs]);

  // Refresh when window/tab regains focus or visibility (helps after editing a job)
  useEffect(() => {
    const handleFocus = () => fetchJobs();
    const handleVisibility = () => { if (document.visibilityState === 'visible') fetchJobs(); };
    window.addEventListener('focus', handleFocus);
    document.addEventListener('visibilitychange', handleVisibility);
    return () => {
      window.removeEventListener('focus', handleFocus);
      document.removeEventListener('visibilitychange', handleVisibility);
    };
  }, [fetchJobs]);

  // FC-UI-10: Source-aware page heading (must be before early returns)
  const sourceHeading = useMemo(() => {
    switch (sourceFilter) {
      case 'campus': return "jobs.campusPlacement";
      case 'employer': return "jobs.employerJobs";
      case 'alumni': return "jobs.alumniReferrals";
      default: return "jobs.findYourNextOpportunity";
    }
  }, [sourceFilter]);
  const sourceSubheading = useMemo(() => {
    switch (sourceFilter) {
      case 'campus': return "jobs.campusSubheading";
      case 'employer': return "jobs.employerSubheading";
      case 'alumni': return "jobs.alumniSubheading";
      default: return null;
    }
  }, [sourceFilter]);
  const sourcePresentation = useMemo(() => {
    if (sourceFilter === 'alumni') {
      return {
        Icon: UserGroupIcon,
        eyebrow: "jobs.eyebrowAlumni",
        badge: "jobs.badgeCommunity",
        accent: 'bg-[var(--fc-text-heading)]',
        panel: 'border-[var(--fc-border)] bg-[var(--fc-surface)]',
        icon: 'bg-white/15 text-[var(--fc-text-on-primary)] ring-1 ring-white/25',
        muted: 'text-[var(--fc-text-muted)]',
      };
    }

    return {
      Icon: BriefcaseIcon,
      eyebrow: sourceFilter === 'campus' ? "jobs.eyebrowPlacement" : sourceFilter === 'employer' ? "jobs.eyebrowVerified" : "jobs.eyebrowSearch",
      badge: null,
      accent: 'bg-[var(--fc-text-heading)]',
      panel: 'border-[var(--fc-border)] bg-[var(--fc-surface)]',
      icon: 'bg-white/15 text-[var(--fc-text-on-primary)] ring-1 ring-white/25',
      muted: 'text-[var(--fc-text-muted)]',
    };
  }, [sourceFilter]);

  /* ---------- FIXED: Optimistic toggle that doesn’t rely on feed flags ---------- */
  const handleBookmark = async (jobId) => {
    if (!user) {
      notification.showWarning(t("jobs.loginToBookmark"));
      return;
    }

    const wasBookmarked = bookmarkedJobs.includes(jobId);

    // Cap before adding
    if (!wasBookmarked && bookmarkedJobs.length >= 3) {
      toast.error(t("jobs.bookmarkLimitReached"));
      return;
    }

    // Optimistic update
    setBookmarkedJobs(prev => (wasBookmarked ? prev.filter(id => id !== jobId) : [...prev, jobId]));

    try {
      const nowBookmarked = await toggleBookmarkRPC(supabase, jobId);
      // Ensure state matches server outcome
      setBookmarkedJobs(prev => (nowBookmarked ? Array.from(new Set([...prev, jobId])) : prev.filter(id => id !== jobId)));
      toast.success(nowBookmarked ? t("jobs.bookmarkSaved") : t("jobs.bookmarkRemoved"));
    } catch (e) {
      logger.error('Error bookmarking job:', e);
      // Revert optimistic change
      setBookmarkedJobs(prev => (wasBookmarked ? Array.from(new Set([...prev, jobId])) : prev.filter(id => id !== jobId)));
      // Check for RPC-level bookmark cap error (P0003) or bookmark limit message
      const errMsg = e?.message || String(e);
      if (errMsg.includes('Bookmark limit reached') || errMsg.includes('bookmark up to')) {
        toast.error(t("jobs.bookmarkLimitReached"));
      } else {
        notification.showError(t('jobs.bookmarkUpdateFailed', { error: errMsg }));
      }
    }
  };

  const handleFilterChange = (filterType, value) => {
    jobAnalytics.filterUsed(filterType, value);
    const newFilters = { ...filters, [filterType]: value };
    setFilters(newFilters);
    setCurrentPage(1);

    // Update URL parameters
    const newSearchParams = new URLSearchParams(searchParams);

    // Update the specific filter in URL
    if (value === 'all') {
      newSearchParams.delete(filterType);
    } else {
      newSearchParams.set(filterType, value);
    }

    // Always reset to page 1 when filters change
    newSearchParams.set('page', '1');

    // Update URL without causing a page reload
    setSearchParams(newSearchParams);
  };
  const paginate = (pageNumber) => { setCurrentPage(pageNumber); };
  const handleRefresh = async () => { setIsRefreshing(true); await fetchJobs(); setIsRefreshing(false); toast.success(t("jobs.listingsRefreshed")); };

  const handleSkillClick = (skill) => {
    const s = (skill || '').trim();
    if (!s) return;
    jobAnalytics.searchUsed(s);
    setSearchTerm(s);
    setSearchQuery(s);
    setCurrentPage(1);
    fetchJobs(true);
  };

  const statusFilteredJobs = useMemo(() => {
    const effectiveStatus = statusFilterAllowed ? statusFilter : 'all';
    return jobs.filter((j) => {
      if (effectiveStatus === 'all') return true;
      const active = j?.is_active !== false;
      const approved = j?.is_approved === true;
      const rejected = j?.is_rejected === true;
      const pending = !approved && !rejected;
      if (effectiveStatus === 'live') return active && approved && !rejected;
      if (effectiveStatus === 'paused') return !active && !rejected;
      if (effectiveStatus === 'pending') return pending;
      if (effectiveStatus === 'disabled') return !active && !rejected;
      if (effectiveStatus === 'rejected') return rejected;
      return true;
    });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [jobs, statusFilter, statusFilterAllowed, userRole]);
  const displayedJobs = statusFilteredJobs;

  const canPostJob = ['employer', 'alumni', 'admin', 'super_admin'].includes(userRole);

  const handleApplied = useCallback((jobId) => {
    setAppliedJobIds(prev => (prev.includes(jobId) ? prev : [...prev, jobId]));
  }, []);

  if (authLoading) {
    return (<div className="flex h-screen items-center justify-center"><div className="h-10 w-10 animate-spin rounded-full border-4 border-[var(--fc-border)] border-t-[var(--fc-text-heading)]" /></div>);
  }

  // UX: only show the skeleton grid when we truly have no jobs yet.
  // If we already have jobs on screen and a fast refetch happens (filters/page/refresh),
  // keep the existing list visible instead of flashing the skeleton.
  const showSkeleton = loading && jobs.length === 0;

  return (
    <div className="min-h-screen bg-[var(--fc-surface-soft)] p-4 md:p-6 lg:p-8">
      <div className="max-w-7xl mx-auto">
      {/* Header */}
      <section className={`mb-6 overflow-hidden rounded-3xl border ${sourcePresentation.panel} shadow-sm`}>
        <div className={`${sourcePresentation.accent} px-5 py-6 sm:px-7`}>
          <div className="flex flex-col gap-5 lg:flex-row lg:items-center lg:justify-between">
            <div className="flex items-start gap-4">
              <div className={`flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl ${sourcePresentation.icon}`}>
                <sourcePresentation.Icon className="h-6 w-6" aria-hidden="true" />
              </div>
              <div>
                <div className={`text-sm font-semibold ${sourcePresentation.muted}`}>{t(sourcePresentation.eyebrow)}</div>
                <h1 className="mt-1 text-3xl font-bold tracking-tight text-[var(--fc-text-on-primary)]">{t(sourceHeading)}</h1>
                {sourceSubheading && <p className={`mt-2 text-sm ${sourcePresentation.muted}`}>{t(sourceSubheading)}</p>}
                <div className="mt-4 flex flex-wrap items-center gap-2 text-sm">
                  <span className="rounded-full bg-white/15 px-3 py-1 font-medium text-[var(--fc-text-on-primary)] ring-1 ring-inset ring-white/20">
                    {t('jobs.opportunityCount', { count: totalJobs })}
                  </span>
                  {sourcePresentation.badge && (
                    <span className="rounded-full bg-white/10 px-3 py-1 font-medium text-[var(--fc-text-on-primary)] ring-1 ring-inset ring-white/15">
                      {t(sourcePresentation.badge)}
                    </span>
                  )}
                </div>
                {matchMyEducation && ['alumni','student'].includes(userRole) && (
                  <p className="mt-3 flex items-center gap-1.5 text-xs font-medium text-[var(--fc-text-on-primary)]">
                    <AcademicCapIcon className="h-4 w-4" aria-hidden="true" />{t("jobs.matchingEducationAndExperience")}</p>
                )}
              </div>
            </div>
            <div className="text-sm font-medium text-white/90">{t('jobs.showingOnPage', { count: jobs.length })}</div>
          </div>
        </div>
        <div className="flex flex-wrap items-center gap-2 bg-white/90 px-5 py-3 sm:px-7">
          {['alumni','student'].includes(userRole) && (
            <Link to="/my-applications" className="btn-secondary-outline text-sm">
              <DocumentTextIcon className="w-4 h-4 mr-2" />{t("jobs.myApplications")}</Link>
          )}
          <Link to="/jobs/alerts" className="btn-secondary-outline text-sm">
            <BellIcon className="w-4 h-4 mr-2" />{t("jobs.myJobAlerts")}</Link>
          {['alumni','student'].includes(userRole) && (
            <Link to="/jobs/saved" className="btn-secondary-outline text-sm">
              <BookmarkIcon className="w-4 h-4 mr-2" />{t("jobs.savedJobs")}</Link>
          )}
          {canPostJob && (
            <div className="relative group">
              <button
                onClick={goPostJob}
                disabled={apprLoading || !isApprovedEmployer}
                aria-disabled={apprLoading || !isApprovedEmployer}
                className={"btn-primary text-sm inline-flex items-center " + ((apprLoading || !isApprovedEmployer) ? 'opacity-60 cursor-not-allowed' : '')}
              >
                <PlusIcon className="w-4 h-4 mr-2" />{t("jobs.postAJob")}</button>
              {!isApprovedEmployer && (
                <div className="absolute bottom-full left-1/2 transform -translate-x-1/2 mb-2 px-3 py-2 bg-[var(--fc-text-heading)] text-[var(--fc-text-on-primary)] text-xs rounded-lg whitespace-nowrap opacity-0 group-hover:opacity-100 transition-opacity pointer-events-none z-10">{t("jobs.employerNotApprovedTooltip")}<div className="absolute top-full left-1/2 transform -translate-x-1/2 border-4 border-transparent border-t-[var(--fc-text-heading)]"></div>
                </div>
              )}
            </div>
          )}
        </div>
      </section>

      {/* Search + Filters */}
      <div className="mb-6 rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-4 shadow-sm sm:p-5">
        <div className="flex flex-col md:flex-row gap-4">
          <div className="relative flex-grow">
            <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-[var(--fc-text-muted)]" />
            <input
              type="text"
              placeholder={t("jobs.searchPlaceholder")}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="min-h-11 w-full rounded-xl border border-[var(--fc-border-strong)] py-2 pl-10 pr-10 text-[var(--fc-text-heading)] placeholder:text-[var(--fc-text-muted)] focus:border-[var(--fc-text-heading)] focus:ring-2 focus:ring-[var(--fc-text-heading)]"
              aria-label={t("jobs.searchAria")}
            />
            {searchTerm && (
              <button
                type="button"
                onClick={() => setSearchTerm('')}
                className="absolute right-3 top-1/2 -translate-y-1/2 text-[var(--fc-text-muted)] hover:text-[var(--fc-text-body)] focus:outline-none"
                aria-label={t("jobs.clearSearch")}
              >
                <XMarkIcon className="w-4 h-4" />
              </button>
            )}
          </div>
          <button onClick={toggleFilters} aria-label={t("jobs.toggleFilters")} aria-expanded={filtersOpen} aria-controls="job-filters" className="min-h-11 w-full rounded-xl border border-[var(--fc-border-strong)] px-4 py-2 text-sm font-medium text-[var(--fc-text-body)] transition hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)] md:w-auto">
            <FunnelIcon className="w-4 h-4 mr-2" />
            {filtersOpen ? t("jobs.hideFilters") : t("jobs.filters")}
          </button>
        </div>
      </div>

      {filtersOpen && (
      <div id="job-filters" ref={filtersRef} className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-4 mb-6">
        {Object.entries(filterOptions).map(([key, options]) => (
          <select
            key={key}
            value={filters[key]}
            onChange={(e) => handleFilterChange(key, e.target.value)}
            className="rounded-lg border border-[var(--fc-border-strong)] px-3 py-2 text-sm text-[var(--fc-text-body)] focus:border-[var(--fc-text-heading)] focus:ring-2 focus:ring-[var(--fc-text-heading)]"
            aria-label={t('jobs.filterBy', { field: t(`jobs.${key}FilterLabel`) })}
          >
            {options.map(option => (<option key={option.value} value={option.value}>{t(option.label)}</option>))}
          </select>
        ))}
        {statusFilterAllowed && (
          <select
            value={statusFilter}
            onChange={(e) => { setStatusFilter(e.target.value); setCurrentPage(1); }}
            className="rounded-lg border border-[var(--fc-border-strong)] px-3 py-2 text-sm text-[var(--fc-text-body)] focus:border-[var(--fc-text-heading)] focus:ring-2 focus:ring-[var(--fc-text-heading)]"
            aria-label={t("jobs.statusFilterAria")}
          >
            {statusFilterOptions.map((opt) => (
              <option key={opt.value} value={opt.value}>{t(opt.label)}</option>
            ))}
          </select>
        )}
        <button
          onClick={() => {
            setSearchTerm('');
            setSearchQuery('');
            setSkillsFilter('');
            setFilters({ jobType: 'all', experience: 'all', salaryRange: 'all', postedWithin: 'all' });
            setApprovalFilter('all');
            setStatusFilter('all');
            setMatchMyEducation(false);
            setSortBy('created_at,desc');
            setCurrentPage(1);
          }}
          className="inline-flex min-h-[44px] items-center justify-center rounded-lg border-2 border-[var(--fc-text-heading)] px-4 text-sm text-[var(--fc-text-heading)] transition hover:bg-[var(--fc-text-heading)] hover:text-[var(--fc-text-on-primary)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
          aria-label={t("jobs.resetFilters")}
        >{t("jobs.resetFilters")}</button>
        {/* Match My Education toggle - only for alumni/students */}
        {['alumni', 'student'].includes(userRole) && (
          <label className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-[var(--fc-border-strong)] px-3 py-2 text-sm transition-colors hover:bg-[var(--fc-border-soft)]">
            <input
              type="checkbox"
              checked={matchMyEducation}
              onChange={(e) => { setMatchMyEducation(e.target.checked); setCurrentPage(1); }}
              className="h-4 w-4 rounded border-[var(--fc-border-strong)] text-[var(--fc-text-heading)] focus:ring-[var(--fc-text-heading)]"
              aria-label={t("jobs.matchMyEducation")}
            />
            <span className="text-[var(--fc-text-body)]">{t("jobs.matchMyEducation")}</span>
          </label>
        )}
        {/* Skills filter — uses GIN index for fast array-contains query */}
        <div className="col-span-full">
          <label htmlFor="skills-filter" className="mb-1 block text-xs font-medium text-[var(--fc-text-body)]">{t("jobs.skillsFilterLabel")}</label>
          <input
            id="skills-filter"
            type="text"
            value={skillsFilter}
            onChange={(e) => { setSkillsFilter(e.target.value); setCurrentPage(1); }}
            placeholder={t("jobs.skillsFilterPlaceholder")}
            className="min-h-11 w-full rounded-lg border border-[var(--fc-border-strong)] px-3 py-2 text-sm text-[var(--fc-text-heading)] placeholder:text-[var(--fc-text-muted)] focus:border-[var(--fc-text-heading)] focus:ring-2 focus:ring-[var(--fc-text-heading)]"
            aria-label={t("jobs.filterBySkills")}
          />
        </div>
        {['admin', 'super_admin', 'employer'].includes(userRole) && (
          <div className="col-span-full mt-1 text-xs text-[var(--fc-text-muted)]">
            <span className="font-semibold">{t("jobs.statusLegend")}</span>{' '}
            <span className="font-medium text-[var(--fc-text-heading)]">{t("jobs.statusLive")}</span>{t("jobs.statusLiveDesc")}{' '}
            <span className="font-medium text-[var(--fc-text-heading)]">{t("jobs.statusPendingApproval")}</span>{t("jobs.statusPendingApprovalDesc")}{' '}
            <span className="font-medium text-[var(--fc-text-body)]">{t("jobs.statusPaused")}</span>{t("jobs.statusPausedDesc")}{' '}
            <span className="font-medium text-[var(--fc-text-heading)]">{t("jobs.statusRejected")}</span>{t("jobs.statusRejectedDesc")}</div>
        )}
      </div>
      )}

      {/* View + Sort */}
      <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center mb-4">
        <div className="flex items-center space-x-1 bg-[var(--fc-border-strong)] p-1 rounded-lg">
          <button onClick={() => setViewMode('grid')} aria-label={t("jobs.gridView")} className={`inline-flex h-[44px] w-[44px] items-center justify-center rounded-lg p-0 text-sm ${viewMode === 'grid' ? 'bg-[var(--fc-surface)] shadow text-[var(--fc-text-heading)]' : 'text-[var(--fc-text-body)]'} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2`}>
            <Squares2X2Icon className="w-5 h-5" />
          </button>
          <button onClick={() => setViewMode('list')} aria-label={t("jobs.listView")} className={`inline-flex h-[44px] w-[44px] items-center justify-center rounded-lg p-0 text-sm ${viewMode === 'list' ? 'bg-[var(--fc-surface)] shadow text-[var(--fc-text-heading)]' : 'text-[var(--fc-text-body)]'} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2`}>
            <ListBulletIcon className="w-5 h-5" />
          </button>
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            aria-label={t("jobs.refreshJobListings")}
            className={`inline-flex h-[44px] w-[44px] items-center justify-center rounded-lg p-0 text-sm ${isRefreshing ? 'cursor-not-allowed opacity-50' : 'text-[var(--fc-text-body)] hover:bg-[var(--fc-surface)] hover:shadow'} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2`}
            title={t("jobs.refreshJobListings")}
          >
            <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className={`w-5 h-5 ${isRefreshing ? 'animate-spin' : ''}`}>
              <path strokeLinecap="round" strokeLinejoin="round" d="M16.023 9.348h4.992v-.001M2.985 19.644v-4.992m0 0h4.992m-4.993 0l3.181 3.183a8.25 8.25 0 0011.664 0M2.985 19.644L6.166 16.46m11.668-11.668h-4.992v.001M21.015 4.356v4.992m0 0h-4.992m4.992 0l-3.181-3.183a8.25 8.25 0 00-11.664 0M21.015 4.356L17.834 7.54z" />
            </svg>
          </button>
        </div>
        <select value={sortBy} onChange={(e) => setSortBy(e.target.value)} className="min-h-11 rounded-xl border border-[var(--fc-border-strong)] bg-[var(--fc-surface)] px-3 py-2 text-sm text-[var(--fc-text-body)] focus:border-[var(--fc-text-heading)] focus:ring-2 focus:ring-[var(--fc-text-heading)]" aria-label={t("jobs.sortJobsAria")}>
          <option value="created_at,desc">{t("jobs.sortByNewest")}</option>
          <option value="created_at,asc">{t("jobs.sortByOldest")}</option>
          <option value="deadline,asc">{t("jobs.deadlineSoonest")}</option>
          <option value="deadline,desc">{t("jobs.deadlineLatest")}</option>
          <option value="title,asc">{t("jobs.titleAZ")}</option>
          <option value="title,desc">{t("jobs.titleZA")}</option>
        </select>
      </div>

      {/* Apply state legend */}
      <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-[var(--fc-text-muted)] mb-3">
        <span><strong>{t("jobs.applyLabel")}</strong>{t("jobs.applyWithin")}</span>
        <span><strong>{t("jobs.applyExternally")}</strong>{t("jobs.applyExternallyDesc")}</span>
        <span><strong>{t("jobs.quickLinkLabel")}</strong>{t("jobs.quickLinkDesc")}</span>
        <span><strong>{t("jobs.closedLabel")}</strong>{t("jobs.closedDesc")}</span>
      </div>

      {/* Jobs */}
      {showSkeleton ? (
        <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-8 items-stretch">
          {[...Array(6)].map((_, i) => (
            <div key={i} className="bg-[var(--fc-surface)] rounded-2xl border border-gray-200/80 p-5 space-y-4 min-h-[520px] flex flex-col">
              <div className="flex items-start justify-between mb-3">
                <div className="flex items-center flex-1 gap-3">
                  <div className="h-12 w-12 rounded-full bg-[var(--fc-border-soft)] shrink-0"></div>
                  <div className="flex-1 space-y-2">
                    <div className="h-5 bg-[var(--fc-border-soft)] rounded-lg w-3/4"></div>
                    <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-1/2"></div>
                  </div>
                </div>
                <div className="h-6 w-16 bg-[var(--fc-border-soft)] rounded-full"></div>
              </div>
              <div className="min-h-[88px] space-y-2">
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-5/6"></div>
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-4/5"></div>
              </div>
              <div className="min-h-[72px] grid grid-cols-2 gap-3">
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
                <div className="h-4 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
              </div>
              <div className="min-h-[48px] flex gap-2">
                <div className="h-6 bg-[var(--fc-border-soft)] rounded-full w-16"></div>
                <div className="h-6 bg-[var(--fc-border-soft)] rounded-full w-20"></div>
              </div>
              <div className="mt-auto border-t border-[var(--fc-border-soft)] pt-4 space-y-2">
                <div className="h-10 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
                <div className="h-10 bg-[var(--fc-border-soft)] rounded-lg w-full"></div>
              </div>
            </div>
          ))}
        </div>
      ) : displayedJobs.length > 0 ? (
        <div className={viewMode === 'grid' ? 'grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-8 items-stretch page-enter' : 'space-y-4'}>
          {displayedJobs.map((job, index) => (
            viewMode === 'grid' ? (
              <div key={`wrap-${job.id}`} className={`card-enter stagger-${Math.min(index + 1, 8)}`} style={{ animationFillMode: 'forwards', opacity: 0 }}>
                <JobCard
                  job={job}
                  handleBookmark={handleBookmark}
                  isBookmarked={bookmarkedSet.has(job.id)}
                  onSkillClick={handleSkillClick}
                  hasApplied={appliedSet.has(job.id)}
                  onApplied={handleApplied}
                  showMatchExplanation={matchMyEducation}
                />
              </div>
            ) : (
              <JobListItem
                key={job.id}
                job={job}
                handleBookmark={handleBookmark}
                isBookmarked={bookmarkedSet.has(job.id)}
                onSkillClick={handleSkillClick}
                hasApplied={appliedSet.has(job.id)}
                onApplied={handleApplied}
                showMatchExplanation={matchMyEducation}
              />
            )
          ))}
        </div>
      ) : (
        <div className="text-center py-12 glass-card rounded-lg">
          <div className="mx-auto mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-[var(--fc-border-soft)]">
            <MagnifyingGlassIcon className="h-8 w-8 text-[var(--fc-text-body)]" />
          </div>
          <h3 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-2">{t("jobs.noJobsFoundTitle")}</h3>
          <p className="text-[var(--fc-text-body)] mb-6">
            {matchMyEducation
              ? t("jobs.noJobsMatchEducation")
              : t("jobs.adjustSearchFilters")}
          </p>
          <div className="flex flex-wrap justify-center gap-4">
            <button
              onClick={() => {
                setSearchTerm('');
                setSearchQuery('');
                setSkillsFilter('');
                setFilters({ jobType: 'all', experience: 'all', salaryRange: 'all', postedWithin: 'all' });
                setCurrentPage(1);
                notification.showInfo(t("jobs.allFiltersCleared"));
              }}
              className="rounded-lg border border-[var(--fc-border-strong)] px-4 py-2 text-sm font-medium text-[var(--fc-text-body)] hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)]"
            >{t("jobs.clearAllFilters")}</button>
            <Link to="/jobs/alerts" className="flex items-center rounded-lg bg-[var(--fc-text-heading)] px-4 py-2 text-sm text-[var(--fc-text-on-primary)] hover:bg-black">
              <BellIcon className="w-4 h-4 mr-2" />{t("jobs.createJobAlert")}</Link>
            {/* FC-UI-10: Campus placement fallback — link to placement drives */}
            {sourceFilter === 'campus' && ['student', 'alumni'].includes(userRole) && (
              <Link to="/placement/drives" className="flex items-center rounded-lg bg-[var(--fc-text-heading)] px-4 py-2 text-sm text-[var(--fc-text-on-primary)] hover:bg-black">
                <AcademicCapIcon className="w-4 h-4 mr-2" />{t("jobs.browsePlacementDrives")}</Link>
            )}
          </div>
        </div>
      )}

      {/* Pagination */}
      {totalPages > 1 && (
        <nav aria-label={t("jobs.paginationAria")} className="flex items-center justify-center gap-4 mt-8">
          <button
            onClick={() => paginate(currentPage - 1)}
            disabled={currentPage === 1}
            aria-label={t("jobs.previousPage")}
            className="inline-flex min-h-[44px] min-w-[44px] items-center rounded-lg border-2 border-[var(--fc-border-strong)] px-4 py-2 text-[var(--fc-text-body)] transition-colors hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)] disabled:cursor-not-allowed disabled:opacity-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
          >
            {t('common.previous')}
          </button>

          <span aria-current="page" className="flex min-h-[44px] items-center rounded-lg bg-[var(--fc-text-heading)] px-4 py-2 font-medium text-[var(--fc-text-on-primary)]">
            {t('jobs.pagination', { current: currentPage, total: totalPages })}
          </span>

          <button
            onClick={() => paginate(currentPage + 1)}
            disabled={currentPage === totalPages}
            aria-label={t("jobs.nextPage")}
            className="inline-flex min-h-[44px] min-w-[44px] items-center rounded-lg border-2 border-[var(--fc-border-strong)] px-4 py-2 text-[var(--fc-text-body)] transition-colors hover:border-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)] disabled:cursor-not-allowed disabled:opacity-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-text-heading)] focus-visible:ring-offset-2"
          >
            {t('common.next')}
          </button>
        </nav>
      )}
      </div>
    </div>
  );
};

export { JobCard };
export default JobListingsPage;
