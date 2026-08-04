import { parseDeadline, isDeadlinePassed } from './deadlines.ts';

export const coalesceAppUrl = (j) => {
  if (!j) return '';
  const a = (j.application_url && String(j.application_url).trim()) || '';
  const b = (j.external_url && String(j.external_url).trim()) || '';
  const c = (j.apply_url && String(j.apply_url).trim()) || '';
  return a || b || c || '';
};

/**
 * Validate that a URL is safe for external navigation.
 * Only http: and https: schemes are allowed.
 * Blocks javascript:, data:, vbscript:, file:, etc.
 */
export const isSafeExternalUrl = (url) => {
  if (!url || typeof url !== 'string') return false;
  const trimmed = url.trim();
  if (!trimmed) return false;
  try {
    const u = new URL(trimmed);
    return u.protocol === 'http:' || u.protocol === 'https:';
  } catch (_) {
    return false;
  }
};

export const getSourceType = (j) => {
  const st = j?.source_type;
  if (st === 'quick_link' || st === 'in_app') return st;
  const hasExternal = !!(j?.application_url || j?.external_url);
  return hasExternal ? 'quick_link' : 'in_app';
};

export const isQuickLink = (j) => !!(j?.application_url || j?.external_url);
export const isInternal = (j) => getSourceType(j) === 'in_app';

/**
 * FC-UI-10R: Opportunity source classification.
 * Classifies a job into one of four student-facing opportunity sources:
 *   - 'campus'       → linked to a placement drive (placement_drive_id present)
 *   - 'alumni'       → alumni-shared lead (job_origin === 'alumni_shared' or shared_by_profile_id present)
 *   - 'employer'     → reliably proven employer-posted (job_origin === 'employer_posted' or employer_owner_id present)
 *   - 'unknown'      → ambiguous/legacy record with no proven source metadata
 *
 * NEVER classifies an ambiguous job as 'employer'. Unknown records are kept
 * in the parent All Opportunities view with a neutral label and excluded
 * from the Employer Jobs filtered view.
 *
 * @param {object} j — job record
 * @returns {'campus' | 'alumni' | 'employer' | 'unknown'}
 */
export const getOpportunitySource = (j) => {
  if (!j) return 'unknown';
  // Campus Placement: linked to a placement drive
  if (j.placement_drive_id) return 'campus';
  // Alumni / Referral: explicit alumni-shared metadata
  if (j.job_origin === 'alumni_shared' || j.shared_by_profile_id) return 'alumni';
  // Employer: reliably proven via explicit employer origin or employer_owner_id
  if (j.job_origin === 'employer_posted' || j.employer_owner_id) return 'employer';
  // Ambiguous / legacy: do not guess
  return 'unknown';
};

/**
 * FC-UI-10R: Source badge metadata for display.
 * @param {object} j — job record
 * @returns {{ label: string, className: string } | null}
 */
export const getOpportunitySourceBadge = (j) => {
  const source = getOpportunitySource(j);
  switch (source) {
    case 'campus':
      return {
        label: 'Campus Placements',
        className: 'bg-purple-50 text-purple-700 border-purple-200',
      };
    case 'alumni':
      return {
        label: 'Shared by Alumni',
        className: 'bg-teal-50 text-teal-700 border-teal-200',
      };
    case 'employer':
      return {
        label: 'Verified Employer',
        className: 'bg-blue-50 text-blue-700 border-blue-200',
      };
    case 'unknown':
      return {
        label: 'Source pending verification',
        className: 'bg-gray-50 text-gray-600 border-gray-200',
      };
    default:
      return null;
  }
};

/**
 * FC-UI-10R: Check if a job has positive proof of referral availability.
 * Only returns true when existing referral data positively proves that
 * a referral is available. Does not imply a referral merely because a
 * job was shared by alumni.
 * @param {object} j — job record
 * @returns {boolean}
 */
export const isReferralAvailable = (j) => {
  if (!j) return false;
  // Positive proof only: explicit referral_available flag, referral_contact_id, or referral_status === 'available'
  return j.referral_available === true || !!j.referral_contact_id || j.referral_status === 'available';
};

// Resolve the effective logo URL for a job.
// Only job-level logo fields are allowed (no profile/company fallbacks).
// Accept common aliases emitted by RPCs/views (job_logo_url) when they
// represent the job's own logo column.
const resolveJobLogoUrl = (job) => {
  if (!job) return '';
  // Accept common job-level aliases that might come from RPC/view formatting.
  return job.logo_url
    || job.logoUrl
    || job.job_logo_url
    || '';
};

export const normalizeJobCompany = (job) => {
  if (!job) return { name: '', logo_url: '' };

  const name = job.company_name || '';

  const logo_url = resolveJobLogoUrl(job);

  return { name, logo_url };
};

export const getJobLogoUrl = (job) => resolveJobLogoUrl(job);
const LEGACY_COMPANY_IDS = new Set([
  '4fab9806-ead1-4869-b7c4-5e9bb1a9cc19',
]);
const LEGACY_COMPANY_NAMES = ['oceanic tech solutions', 'oceanic tech solutions1'];

export const getJobCompanyName = (job) => {
  const { name } = normalizeJobCompany(job);
  const legacyId = job?.company_id && LEGACY_COMPANY_IDS.has(job.company_id);
  const legacyName =
    name &&
    LEGACY_COMPANY_NAMES.some((legacy) => name.trim().toLowerCase() === legacy);
  if (legacyId || legacyName) return '';
  return name;
};

export const companyDisplay = (j) => normalizeJobCompany(j);

// Overview guard: render overview only when we have meaningful data
export const hasOverviewData = (j) => {
  return Boolean(
    j?.location ||
    j?.job_type ||
    j?.experience_level ||
    j?.department ||
    j?.salary_display_inr ||
    (j?.salary_min != null) ||
    (j?.salary_max != null) ||
    j?.contact_name ||
    j?.contact_email ||
    j?.contact_phone
  );
};

// Deadline helpers for expired logic (centralized via IST-aware utilities)
export const getDeadline = (row) =>
  row?.deadline ?? row?.application_deadline ?? row?.expires_at ?? null;

export const isExpired = (row, now = new Date()) => {
  const d = getDeadline(row);
  return isDeadlinePassed(d, now);
};

// Minimal client-side sorting (three modes)
export const sortJobs = (rows, sort = 'newest') => {
  const byTitleAZ = (a, b) => (a.title || '').localeCompare(b.title || '', undefined, { sensitivity: 'base' });
  const dateOrNull = (d) => {
    const parsed = parseDeadline(d);
    return parsed ? parsed.getTime() : Number.POSITIVE_INFINITY;
  };

  switch (sort) {
    case 'alpha': // Title (A–Z)
      return [...rows].sort(byTitleAZ);
    case 'deadline': // Deadline (Soonest)
      return [...rows].sort((a, b) => dateOrNull(getDeadline(a)) - dateOrNull(getDeadline(b)));
    case 'newest': // Date Posted (Newest)
    default:
      return [...rows].sort((a, b) => new Date(b.created_at).getTime() - new Date(a.created_at).getTime());
  }
};

// Central helper for apply/closed/quick-link state
export const computeJobApplyState = (job, now = new Date()) => {
  if (!job) {
    return {
      isQuickLink: false,
      canApplyInApp: false,
      canApplyExternally: false,
      isClosed: true,
      canApply: false,
      disabled: true,
      reason: 'no-job',
      disabledReason: 'This job is not available.',
    };
  }

  const isQuickLink = Boolean(job.application_url || job.external_url);
  const statusLower = job.status ? String(job.status).toLowerCase() : 'active';
  const statusActive = statusLower === 'active' || statusLower === 'published';
  const activeFlag = job.is_active !== false; // treat null/undefined as active
  const isApproved = job.is_approved !== false; // treat null/undefined as approved
  const isRejected = job.is_rejected === true;

  const deadline =
    job.deadline ||
    job.application_deadline ||
    job.expires_at ||
    null;

  const deadlinePassed = isDeadlinePassed(deadline, now);

  const baseOpen =
    isApproved &&
    !isRejected &&
    activeFlag &&
    statusActive &&
    !deadlinePassed;

  const canApplyExternally = isQuickLink && baseOpen;
  const canApplyInApp = !isQuickLink && baseOpen;
  const isClosed = !baseOpen;

  const canApply = canApplyInApp || canApplyExternally;
  const disabled = !canApply;

  let reasonCode = 'open';
  if (!baseOpen) {
    reasonCode = deadlinePassed ? 'deadline-passed' : 'not-open';
  }

  let disabledReason = null;
  if (!baseOpen) {
    if (deadlinePassed) {
      disabledReason = 'Applications are closed because the deadline has passed.';
    } else if (isRejected) {
      disabledReason = 'This job has been rejected by an administrator.';
    } else if (!isApproved) {
      disabledReason = 'This job is waiting for admin approval.';
    } else if (!activeFlag || !statusActive) {
      disabledReason = 'This job is currently paused or closed.';
    } else {
      disabledReason = 'Applications are currently closed for this job.';
    }
  }

  return {
    isQuickLink,
    canApplyInApp,
    canApplyExternally,
    isClosed,
    canApply,
    disabled,
    reason: reasonCode,
    disabledReason,
  };
};

// Derive a consolidated status string for display and moderation UIs
// based on the same semantics used in computeJobApplyState and
// Jobs listings (is_approved, is_active, status, deadlines, rejections).
export const deriveJobStatus = (job, now = new Date()) => {
  if (!job) return 'unknown';

  const isRejected = job.is_rejected === true;
  const isApproved = job.is_approved !== false; // treat null/undefined as approved
  const activeFlag = job.is_active !== false; // treat null/undefined as active
  const statusLower = job.status ? String(job.status).toLowerCase() : 'active';
  const statusActive = statusLower === 'active' || statusLower === 'published';

  const applyState = computeJobApplyState(job, now);

  if (isRejected) return 'rejected';

  // Not approved yet: distinguish between pending-but-visible vs pending-and-paused
  if (!isApproved) {
    return activeFlag && statusActive ? 'pending_approval' : 'pending_inactive';
  }

  // Approved jobs: mirror apply state + flags
  if (applyState.reason === 'deadline-passed') return 'expired';

  const baseOpen = !applyState.isClosed;

  if (!baseOpen) {
    // Approved but effectively not open – treat as paused/disabled
    if (!activeFlag || !statusActive) return 'paused';
    return 'closed';
  }

  return 'open';
};

// Normalize a job location string for display and filters.
// Today the schema primarily uses a single `location` field; fall back
// to optional label-style fields if present.
export const getJobLocation = (job) => {
  if (!job) return '';
  return (
    job.location ||
    job.location_label ||
    ''
  );
};

// Normalize a raw job row into a consistent frontend shape while
// preserving all original fields. This is used by API helpers and
// can be safely applied to rows coming from views or RPCs.
export const normalizeJob = (raw, now = new Date()) => {
  if (!raw) return raw;

  const company = normalizeJobCompany(raw);
  const logoUrl = resolveJobLogoUrl(raw);
  const location = getJobLocation(raw);
  const computedStatus = deriveJobStatus(raw, now);

  return {
    ...raw,
    company,
    // Keep both normalized and legacy fields for compatibility
    company_name: company.name || raw.company_name || '',
    companyName: company.name || raw.company_name || '',
    company_logo_url: logoUrl || '',
    logoUrl: logoUrl || null,
    companyLogoUrl: logoUrl || null,
    location,
    computed_status: computedStatus,
  };
};
