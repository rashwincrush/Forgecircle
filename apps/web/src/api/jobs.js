import { supabase } from '../utils/supabase';
import { normalizeJob } from '../utils/jobs';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';
import { withErrorHandler } from './apiHelpers';
import { API_VERSION } from '../config/apiVersion';

export const fetchJobsFeed = withErrorHandler(async ({ limit = 50, offset = 0, sortBy = 'created_at', sortOrder = 'desc' } = {}) => {
  const { data, error } = await supabase.schema('public').rpc('get_jobs_public_v5', {
    p_search_query: null,
    p_sort_by: sortBy,
    p_sort_order: sortOrder,
    p_limit: limit,
    p_offset: offset,
    p_department: null,
    p_job_type: null,
    p_experience_level: null,
    p_location: null,
    p_industry: null,
    p_salary_min: null,
    p_salary_max: null,
    p_posted_since_days: null,
  });
  if (error) throw error;
  return (data || []).map(normalizeJob);
});

export async function fetchJobRow(jobId) {
  return supabase
    .from('jobs')
    .select('id, posted_by, user_id, created_by, company_id')
    .eq('id', jobId)
    .single();
}

export const getJobForEdit = withErrorHandler(async (jobId, userId) => {
  let data = null;
  let err = null;
  let status = null;
  for (let attempt = 0; attempt < 3; attempt++) {
    const resp = await supabase
      .from('jobs')
      .select(`
        id, title, company_name, location, job_type,
        description, requirements, skills, salary_range, application_url,
        contact_name, contact_email, contact_phone,
        external_url, apply_url, company_id, logo_url,
        education_requirements,
        posted_by, user_id, created_by, deadline, application_deadline,
        is_active, is_approved, allow_students,
        company:companies(name, logo_url)
      `)
      .eq('id', jobId)
      .or(`posted_by.eq.${userId},user_id.eq.${userId},created_by.eq.${userId}`)
      .single();
    data = resp.data; err = resp.error; status = resp.status;
    if (!err && data) break;
    const st = err?.status ?? status ?? 0;
    if ([401, 403, 406].includes(st)) {
      await new Promise(r => setTimeout(r, 250));
      continue;
    }
    break;
  }
  if (err) throw err;
  return data;
});

export async function updateJob(jobId, updateData) {
  const { data, error } = await supabase
    .from('jobs')
    .update(updateData)
    .eq('id', jobId)
    .select()
    .single();
  if (error) throw error;
  return data;
}

export async function uploadCompanyLogo(file, fileName, upsert = false) {
  const { error } = await supabase.storage
    .from('company-logos')
    .upload(fileName, file, { cacheControl: '3600', upsert });
  if (error) throw error;
  const { data: urlData } = supabase.storage.from('company-logos').getPublicUrl(fileName);
  return urlData?.publicUrl || null;
}

export const fetchJobById = withErrorHandler(async (jobId) => {
  // Prefer canonical details RPC for single job
  const { data, error } = await supabase.schema('public').rpc('get_job_details', { p_id: jobId });
  if (error) throw error;
  const row = Array.isArray(data) ? data[0] : data;
  return row ? normalizeJob(row) : null;
});

// Expired jobs feeds (admin/employer)
export const fetchExpiredJobsAdmin = withErrorHandler(async ({ limit = 50, offset = 0, search = null }) => {
  const { data, error } = await supabase.schema('public').rpc('get_expired_jobs_admin', {
    p_limit: limit,
    p_offset: offset,
    p_search: search,
  });
  if (error) throw error;
  return (data ?? []).map(normalizeJob);
});

export const fetchMyExpiredJobs = withErrorHandler(async ({ limit = 50, offset = 0, search = null }) => {
  const { data, error } = await supabase.schema('public').rpc('get_my_expired_jobs', {
    p_limit: limit,
    p_offset: offset,
    p_search: search,
  });
  if (error) throw error;
  return (data ?? []).map(normalizeJob);
});

/**
 * Submit a job application via the canonical `job_apply` RPC.
 * Includes a client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary).
 * @param {string} jobId - Job ID to apply to
 * @param {{ resumePath?: string|null, coverLetter?: string|null }} [options] - Resume storage path and optional cover letter
 * @returns {Promise<{ data: void|null, error: { message: string, code: string|null }|null }>}
 */
export const submitJobApplication = withErrorHandler(async (jobId, { resumePath = null, coverLetter = null } = {}) => {
  if (!jobId) throw new Error('jobId required');

  // Client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary)
  const { data: userData } = await supabase.auth.getUser();
  const rl = checkRateLimit(rateLimitKey('job:apply', userData?.user?.id), 5, 60000); // 5 applications per minute
  if (!rl.allowed) {
    throw new Error(`Rate limit exceeded. Try again in ${Math.ceil(rl.retryAfterMs / 1000)} seconds.`);
  }

  const { error } = await supabase.schema('public').rpc('job_apply', {
    p_job_id: jobId,
    p_resume_path: resumePath,
    p_cover_letter: coverLetter || null,
  });
  if (error) throw error;
});

// ---------------------------------------------------------------------------
// TS-JOB-11 — Alumni Referrals (alumni_referrals table)
// ---------------------------------------------------------------------------

/**
 * Create alumni referral records for one or more students (by email) on a job.
 * Looks up student profile IDs by email, inserts alumni_referrals rows, and
 * sends notifications to each matched student with a link to the job.
 * @param {string} jobId - Job ID being referred
 * @param {string[]} studentEmails - Array of student email addresses
 * @param {string} [note] - Optional note from the alumni
 * @returns {Promise<{ referredCount: number, error: null }>}
 */
export const createAlumniReferral = withErrorHandler(async (jobId, studentEmails, note = '') => {
  if (!jobId) throw new Error('jobId required');
  const emails = (Array.isArray(studentEmails) ? studentEmails : String(studentEmails || '')
    .split(',').map((e) => e.trim()).filter(Boolean));
  if (emails.length === 0) throw new Error('At least one student email is required');

  const { data: userData } = await supabase.auth.getUser();
  const alumniProfileId = userData?.user?.id;
  if (!alumniProfileId) throw new Error('You must be logged in to refer students');

  // P0 CLS fix: email is sensitive under CLS — use SECURITY DEFINER RPC
  const { data: profiles, error: profileErr } = await supabase
    .schema('public').rpc('lookup_profiles_by_email', { p_emails: emails });
  if (profileErr) throw profileErr;
  if (!profiles || profiles.length === 0) {
    throw new Error('No matching student profiles found for those emails');
  }

  // FC-019 P1: Duplicate prevention — check existing referrals for (job_id, shared_by_profile_id, applicant_id)
  // Skip students who have already been referred to this job by this alumni
  const profileIds = profiles.map((p) => p.id);
  const { data: existingReferrals, error: existingErr } = await supabase
    .schema('public').from('alumni_referrals')
    .select('applicant_id')
    .eq('job_id', jobId)
    .eq('shared_by_profile_id', alumniProfileId)
    .in('applicant_id', profileIds);
  if (existingErr) throw existingErr;
  const existingApplicantIds = new Set((existingReferrals || []).map((r) => r.applicant_id));
  const newProfiles = profiles.filter((p) => !existingApplicantIds.has(p.id));
  const skippedCount = profiles.length - newProfiles.length;

  if (newProfiles.length === 0) {
    return { referredCount: 0, skippedCount, message: 'All students have already been referred to this job.' };
  }

  // Fetch the job for notification context (company_name is now in forge.companies)
  const { data: jobRow } = await supabase
    .schema('public').from('jobs')
    .select('id, title, company:company_id ( name )')
    .eq('id', jobId)
    .single();

  // Insert alumni_referrals rows for each NEW matched student (duplicates skipped)
  const referralInserts = newProfiles.map((p) => ({
    job_id: jobId,
    shared_by_profile_id: alumniProfileId,
    applicant_id: p.id,
    outcome_status: 'pending',
  }));
  const { error: referralErr } = await supabase.schema('public').from('alumni_referrals').insert(referralInserts);
  if (referralErr) throw referralErr;

  // Send notifications to each NEW student via notify_user RPC (SECURITY DEFINER,
  // bypasses RLS — direct inserts are blocked by notifications_insert_via_function
  // policy when recipient_id ≠ auth.uid()). Fire-and-forget per student.
  const jobLink = `/jobs/${jobId}`;
  const jobTitle = jobRow?.title || 'a job';
  const companyName = jobRow?.company?.name || '';
  const company = companyName ? ` at ${companyName}` : '';
  const noteText = note ? ` Note: ${note}` : '';
  const notifMessage = `An alumni has referred you to "${jobTitle}"${company}.${noteText}`;
  const notifMetadata = { entity_type: 'alumni_referral', job_id: jobId, shared_by: alumniProfileId };

  const notifResults = await Promise.all(
    newProfiles.map((p) =>
      supabase.schema('public').rpc('notify_user', {
        p_recipient_id: p.id,
        p_type: 'alumni_referral',
        p_title: 'New Job Referral',
        p_message: notifMessage,
        p_link: jobLink,
        p_metadata: notifMetadata,
      })
    )
  );
  const notifErr = notifResults.find((r) => r.error)?.error || null;
  if (notifErr) throw notifErr;

  return { referredCount: newProfiles.length, skippedCount };
});

/**
 * Fetch all referrals made by the current alumni user.
 * Joins job and applicant profile data for display.
 * @returns {Promise<Array<{ id, job_id, applicant_id, outcome_status, created_at, jobs, applicant }>>}
 */
export const getMyAlumniReferrals = withErrorHandler(async () => {
  const { data: userData } = await supabase.auth.getUser();
  const profileId = userData?.user?.id;
  if (!profileId) throw new Error('You must be logged in');

  const { data, error } = await supabase
    .schema('public').from('alumni_referrals')
    .select(`
      id, job_id, applicant_id, outcome_status, created_at,
      converted_to_application_at, converted_to_offer_at,
      jobs:job_id ( id, title, company:company_id ( name ) ),
      applicant:applicant_id ( id, full_name, email )
    `)
    .eq('shared_by_profile_id', profileId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
});

/**
 * Fetch all referrals for a specific job (visible to the job referrer or admins).
 * @param {string} jobId - Job ID
 * @returns {Promise<Array>}
 */
export const getReferralsForJob = withErrorHandler(async (jobId) => {
  if (!jobId) throw new Error('jobId required');

  const { data, error } = await supabase
    .schema('public').rpc('get_referrals_for_job', { p_job_id: jobId });
  if (error) throw error;
  return data || [];
});

export async function getEmployerJobs(employerId) {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, location, job_type, status')
    .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId}`)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getApplicantProfileForJob(jobId, applicantId) {
  return supabase.rpc('get_applicant_profile_for_job', {
    p_job_id: jobId,
    p_applicant_id: applicantId,
  });
}

/**
 * Upload a resume file to the resumes storage bucket.
 * @param {File} file
 * @param {string} filePath - Storage path, including tenant/user/job folders
 * @param {string} [contentType='application/pdf']
 * @returns {Promise<{ data: { path: string }|null, error: object|null }>}
 */
export async function uploadResume(file, filePath, contentType = 'application/pdf') {
  return supabase.storage.from('resumes').upload(filePath, file, {
    upsert: true,
    cacheControl: '3600',
    contentType,
  });
}

/**
 * Submit a job application via the canonical job_apply RPC.
 * Returns the raw Supabase result so the caller can map specific error codes.
 * @param {string} jobId
 * @param {{ resumePath?: string|null, coverLetter?: string|null }} [options]
 * @returns {Promise<{ data: any|null, error: object|null }>}
 */
export async function applyToJob(jobId, { resumePath = null, coverLetter = null } = {}) {
  return supabase.rpc('job_apply', {
    p_job_id: jobId,
    p_resume_path: resumePath,
    p_cover_letter: coverLetter || null,
  });
}

export async function withdrawApplication(applicationId, reason = null) {
  const { data, error } = await supabase.rpc('withdraw_application', {
    p_application_id: applicationId,
    p_reason: (reason || '').trim() || null,
  });
  if (error) throw error;
  return data;
}

export async function checkJobFit(jobId, userId) {
  return supabase.functions.invoke('check-job-fit', {
    body: { jobId, userId },
    headers: { 'x-api-version': API_VERSION },
  });
}

export async function getEmployerPipelineJobs(employerId) {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, company_id, co_owner_id')
    .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId},co_owner_id.eq.${employerId}`)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getEmployerPipelineStages(companyId) {
  const { data, error } = await supabase
    .from('employer_pipeline_stages')
    .select('stage_key, stage_label, stage_color, stage_bg, sort_order, is_terminal')
    .eq('company_id', companyId)
    .eq('is_active', true)
    .order('sort_order', { ascending: true });
  if (error) throw error;
  return data || [];
}

export async function getApplicationsForJobIds(jobIds) {
  const { data, error } = await supabase
    .from('job_applications')
    .select(`
      id,
      job_id,
      applicant_id,
      status,
      created_at,
      profiles:applicant_id(full_name, first_name, last_name, experience, headline),
      jobs:job_id(title)
    `)
    .in('job_id', jobIds)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function setApplicationStatus(applicationId, status, notes = null) {
  const { data, error } = await supabase.rpc('set_application_status', {
    p_application_id: applicationId,
    p_status: status,
    p_notes: notes,
  });
  if (error) throw error;
  return data;
}

export async function saveEmployerPipelineStages(companyId, stages) {
  const stagePayload = stages.map((s, idx) => ({
    stage_key: s.key,
    stage_label: s.label,
    stage_color: s.color,
    stage_bg: s.bg,
    sort_order: idx,
    is_terminal: false,
  }));

  const { data, error } = await supabase.rpc('save_employer_pipeline_stages', {
    p_company_id: companyId,
    p_stages: stagePayload,
  });
  if (error) throw error;
  return data;
}

export async function respondToJobOffer(applicationId, response) {
  const { data, error } = await supabase.rpc('respond_to_offer', {
    p_offer_id: applicationId,
    p_response: response,
  });
  if (error) throw error;
  return data;
}

export async function getOfferLetterSignedUrl(filePath) {
  const { data, error } = await supabase.rpc('get_offer_letter_signed_url', {
    p_file_path: filePath,
  });
  if (error) throw error;
  return data;
}

// ---------------------------------------------------------------------------
// Job listing search + bookmarks
// ---------------------------------------------------------------------------

const LISTING_ALLOWED_SORT_COLUMNS = ['created_at', 'title', 'deadline', 'location', 'company_name', 'updated_at', 'salary_min', 'salary_max'];

function validateListingSortColumn(col) {
  return LISTING_ALLOWED_SORT_COLUMNS.includes(col) ? col : 'created_at';
}

function parseSalaryRange(salaryRange) {
  if (!salaryRange || salaryRange === 'all') return { salaryMin: null, salaryMax: null };
  const [minStr, maxStr] = String(salaryRange).split('-');
  return {
    salaryMin: minStr ? parseInt(minStr, 10) : null,
    salaryMax: maxStr ? (maxStr === '' ? null : parseInt(maxStr, 10)) : null,
  };
}

function parsePostedWithin(postedWithin) {
  if (!postedWithin || postedWithin === 'all') return null;
  const days = parseInt(postedWithin, 10);
  return Number.isNaN(days) ? null : days;
}

function parseSkillsFilter(skillsFilter) {
  return String(skillsFilter || '').trim().split(',').map(s => s.trim()).filter(Boolean);
}

async function backfillJobDescriptions(jobRows) {
  if (!Array.isArray(jobRows) || jobRows.length === 0) return jobRows;
  const ids = jobRows.map(r => r.id).filter(Boolean);
  if (ids.length === 0) return jobRows;
  const { data: descRows, error: descErr } = await supabase
    .from('jobs')
    .select('id, description, skills')
    .in('id', ids);
  if (descErr || !Array.isArray(descRows)) return jobRows;
  const descMap = new Map(descRows.map(r => [r.id, r.description ?? null]));
  const skillsMap = new Map(descRows.map(r => [r.id, r.skills ?? null]));
  return jobRows.map(r => ({
    ...r,
    description: r.description ?? descMap.get(r.id) ?? null,
    skills: r.skills ?? skillsMap.get(r.id) ?? null,
  }));
}

/**
 * Fetch bookmarked job IDs for a user.
 * @param {string} userId
 * @returns {Promise<string[]>}
 */
export async function getBookmarkedJobIds(userId) {
  const { data, error } = await supabase
    .from('job_bookmarks')
    .select('job_id')
    .eq('user_id', userId);
  if (error) throw error;
  return (data || []).map(r => r.job_id);
}

/**
 * Toggle a job bookmark for the current user.
 * @param {string} jobId
 * @returns {Promise<boolean>}
 */
export async function toggleJobBookmark(jobId) {
  const { data, error } = await supabase.rpc('toggle_job_bookmark', { p_job_id: jobId });
  if (error) throw error;
  return data === true;
}

/**
 * Search and list jobs across admin, employer, and public feeds.
 * Mirrors the query-building logic from JobListingsPage.
 * @param {object} options
 * @returns {Promise<{ data: any|null, error: any|null }>}
 */
export async function searchJobListings({
  userId,
  userRole,
  isAdmin = false,
  searchQuery = '',
  sortBy = 'created_at,desc',
  currentPage = 1,
  pageSize = 12,
  filters = {},
  skillsFilter = '',
  sourceFilter = 'all',
  approvalFilter = 'all',
  matchMyEducation = false,
}) {
  let data = null;
  let error = null;

  const [rawSortCol, rawSortDir] = (sortBy || 'created_at,desc').split(',');
  const sortCol = validateListingSortColumn(rawSortCol);
  const sortDir = (rawSortDir || 'desc').toLowerCase();
  const ascending = sortDir === 'asc';
  const offset = (currentPage - 1) * pageSize;
  const end = offset + pageSize - 1;
  const isEmployer = userRole === 'employer';

  if (isAdmin) {
    let q = supabase
      .from('jobs')
      .select('*, companies(name, logo_url)', { count: 'exact' });

    if (searchQuery && String(searchQuery).trim()) {
      const s = String(searchQuery).trim();
      q = q.or(`title.ilike.%${s}%,location.ilike.%${s}%,company_name.ilike.%${s}%`);
    }

    const skills = parseSkillsFilter(skillsFilter);
    if (skills.length > 0) {
      q = q.contains('skills', skills);
    }

    q = q.order(sortCol, { ascending });
    q = q.range(offset, end);

    const { data: respData, error: respError, count } = await q;
    if (respError) {
      error = respError;
    } else {
      data = { items: respData || [], total_count: count || 0 };
    }
  } else if (isEmployer) {
    if (approvalFilter && approvalFilter !== 'all') {
      let q = supabase
        .from('jobs')
        .select('*, companies(name, logo_url)', { count: 'exact' })
        .or(`posted_by.eq.${userId},user_id.eq.${userId},created_by.eq.${userId}`);

      if (approvalFilter === 'approved') {
        q = q.eq('is_approved', true).eq('is_active', true).neq('is_rejected', true);
      }
      if (approvalFilter === 'pending') {
        q = q
          .neq('is_approved', true)
          .or('is_rejected.is.null,is_rejected.eq.false')
          .eq('is_active', true);
      }
      if (approvalFilter === 'disabled') {
        q = q
          .eq('is_active', false)
          .or('is_rejected.is.null,is_rejected.eq.false');
      }
      if (approvalFilter === 'rejected') {
        q = q.eq('is_rejected', true);
      }

      if (filters.jobType && filters.jobType !== 'all') q = q.eq('job_type', filters.jobType);
      if (filters.experience && filters.experience !== 'all') q = q.eq('experience_level', filters.experience);

      if (filters.salaryRange && filters.salaryRange !== 'all') {
        const { salaryMin, salaryMax } = parseSalaryRange(filters.salaryRange);
        if (salaryMin !== null) q = q.gte('salary_max', salaryMin);
        if (salaryMax !== null) q = q.lte('salary_min', salaryMax);
      }

      if (filters.postedWithin && filters.postedWithin !== 'all') {
        const days = parsePostedWithin(filters.postedWithin);
        if (days !== null) {
          q = q.gte('created_at', new Date(Date.now() - days * 86400000).toISOString());
        }
      }

      if (searchQuery && String(searchQuery).trim()) {
        const s = String(searchQuery).trim();
        q = q.or(`title.ilike.%${s}%,location.ilike.%${s}%`);
      }

      const skills = parseSkillsFilter(skillsFilter);
      if (skills.length > 0) {
        q = q.contains('skills', skills);
      }

      q = q.order(sortCol, { ascending });
      q = q.range(offset, end);

      const { data: respData, error: respError, count } = await q;
      if (respError) {
        error = respError;
      } else {
        data = { items: respData || [], total_count: count || 0 };
      }
    } else {
      ({ data, error } = await supabase.rpc('get_my_posted_jobs', {
        p_search_query: searchQuery || null,
        p_sort_by: sortCol,
        p_sort_order: sortDir,
        p_limit: pageSize,
        p_offset: offset,
      }));

      if (!error && Array.isArray(data) && data.length > 0) {
        try {
          data = await backfillJobDescriptions(data);
        } catch (_) { /* noop */ }
      }
    }
  } else {
    const jobTypeParam = (filters.jobType && filters.jobType !== 'all') ? filters.jobType : null;
    const expParam = (filters.experience && filters.experience !== 'all') ? filters.experience : null;
    const { salaryMin, salaryMax } = parseSalaryRange(filters.salaryRange);
    const postedSince = parsePostedWithin(filters.postedWithin);
    const sourceFilterParam = ['campus', 'employer', 'alumni'].includes(sourceFilter) ? sourceFilter : null;

    const baseParams = {
      p_search_query: searchQuery || null,
      p_sort_by: sortCol,
      p_sort_order: sortDir,
      p_limit: pageSize,
      p_offset: offset,
      p_job_type: jobTypeParam,
      p_experience_level: expParam,
      p_salary_min: salaryMin,
      p_salary_max: salaryMax,
      p_posted_since_days: postedSince,
      p_source_filter: sourceFilterParam,
    };

    if (matchMyEducation && ['alumni', 'student'].includes(userRole)) {
      ({ data, error } = await supabase.rpc('search_jobs_with_education', {
        ...baseParams,
        p_match_my_education: true,
      }));
      if (!error && Array.isArray(data)) {
        data = { items: data, total_count: data.length };
      }
    } else {
      ({ data, error } = await supabase.rpc('get_jobs_public_v5', {
        ...baseParams,
        p_industry: null,
      }));
    }

    if (error) {
      const { data: viewData, error: viewError } = await supabase
        .from('v_jobs_feed_inr')
        .select('id, title, created_at, updated_at, location, job_type, experience_level, salary_min, salary_max, application_deadline, is_active, is_approved, application_url, company_id, company_name, company_logo_url, applicant_count, salary_range, salary_display, salary_display_inr, description')
        .order(sortCol, { ascending })
        .range(offset, end);
      if (viewError) {
        error = viewError;
      } else {
        data = { items: viewData, total_count: viewData.length };
        error = null;
      }
    }
  }

  return { data, error };
}
