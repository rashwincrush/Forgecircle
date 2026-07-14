import { supabase } from '../utils/supabase';
import { normalizeJob } from '../utils/jobs';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';
import { withErrorHandler } from './apiHelpers';

export const fetchJobsFeed = withErrorHandler(async ({ limit = 50, offset = 0, sortBy = 'created_at', sortOrder = 'desc' } = {}) => {
  const { data, error } = await supabase.rpc('get_jobs_public_v5', {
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

export const fetchJobById = withErrorHandler(async (jobId) => {
  // Prefer canonical details RPC for single job
  const { data, error } = await supabase.rpc('get_job_details', { p_id: jobId });
  if (error) throw error;
  const row = Array.isArray(data) ? data[0] : data;
  return row ? normalizeJob(row) : null;
});

// Expired jobs feeds (admin/employer)
export const fetchExpiredJobsAdmin = withErrorHandler(async ({ limit = 50, offset = 0, search = null }) => {
  const { data, error } = await supabase.rpc('get_expired_jobs_admin', {
    p_limit: limit,
    p_offset: offset,
    p_search: search,
  });
  if (error) throw error;
  return (data ?? []).map(normalizeJob);
});

export const fetchMyExpiredJobs = withErrorHandler(async ({ limit = 50, offset = 0, search = null }) => {
  const { data, error } = await supabase.rpc('get_my_expired_jobs', {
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

  const { error } = await supabase.rpc('job_apply', {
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

  // Look up student profile IDs by email
  const { data: profiles, error: profileErr } = await supabase
    .from('profiles')
    .select('id, email, full_name')
    .in('email', emails);
  if (profileErr) throw profileErr;
  if (!profiles || profiles.length === 0) {
    throw new Error('No matching student profiles found for those emails');
  }

  // Fetch the job for notification context
  const { data: jobRow } = await supabase
    .from('jobs')
    .select('id, title, company_name')
    .eq('id', jobId)
    .single();

  // Insert alumni_referrals rows for each matched student
  const referralInserts = profiles.map((p) => ({
    job_id: jobId,
    shared_by_profile_id: alumniProfileId,
    applicant_id: p.id,
    outcome_status: 'pending',
  }));
  const { error: referralErr } = await supabase.from('alumni_referrals').insert(referralInserts);
  if (referralErr) throw referralErr;

  // Send notifications to each student
  const jobLink = `${window.location.origin}/jobs/${jobId}`;
  const jobTitle = jobRow?.title || 'a job';
  const company = jobRow?.company_name ? ` at ${jobRow.company_name}` : '';
  const noteText = note ? ` Note: ${note}` : '';
  const notifInserts = profiles.map((p) => ({
    recipient_id: p.id,
    type: 'alumni_referral',
    title: 'New Job Referral',
    message: `An alumni has referred you to "${jobTitle}"${company}. View it here: ${jobLink}.${noteText}`,
    metadata: { entity_type: 'alumni_referral', job_id: jobId, shared_by: alumniProfileId },
  }));
  const { error: notifErr } = await supabase.from('notifications').insert(notifInserts);
  if (notifErr) throw notifErr;

  return { referredCount: profiles.length };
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
    .from('alumni_referrals')
    .select(`
      id, job_id, applicant_id, outcome_status, created_at,
      converted_to_application_at, converted_to_offer_at,
      jobs:job_id ( id, title, company_name ),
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
    .from('alumni_referrals')
    .select(`
      id, job_id, applicant_id, shared_by_profile_id, outcome_status, created_at,
      converted_to_application_at, converted_to_offer_at,
      applicant:applicant_id ( id, full_name, email ),
      sharer:shared_by_profile_id ( id, full_name, email )
    `)
    .eq('job_id', jobId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
});
