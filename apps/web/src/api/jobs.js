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

  // P0 CLS fix: email is sensitive under CLS — use SECURITY DEFINER RPC
  const { data: profiles, error: profileErr } = await supabase
    .schema('forge').rpc('lookup_profiles_by_email', { p_emails: emails });
  if (profileErr) throw profileErr;
  if (!profiles || profiles.length === 0) {
    throw new Error('No matching student profiles found for those emails');
  }

  // FC-019 P1: Duplicate prevention — check existing referrals for (job_id, shared_by_profile_id, applicant_id)
  // Skip students who have already been referred to this job by this alumni
  const profileIds = profiles.map((p) => p.id);
  const { data: existingReferrals, error: existingErr } = await supabase
    .from('alumni_referrals')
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

  // Fetch the job for notification context
  const { data: jobRow } = await supabase
    .from('jobs')
    .select('id, title, company_name')
    .eq('id', jobId)
    .single();

  // Insert alumni_referrals rows for each NEW matched student (duplicates skipped)
  const referralInserts = newProfiles.map((p) => ({
    job_id: jobId,
    shared_by_profile_id: alumniProfileId,
    applicant_id: p.id,
    outcome_status: 'pending',
  }));
  const { error: referralErr } = await supabase.from('alumni_referrals').insert(referralInserts);
  if (referralErr) throw referralErr;

  // Send notifications to each NEW student via notify_user RPC (SECURITY DEFINER,
  // bypasses RLS — direct inserts are blocked by notifications_insert_via_function
  // policy when recipient_id ≠ auth.uid()). Fire-and-forget per student.
  const jobLink = `/jobs/${jobId}`;
  const jobTitle = jobRow?.title || 'a job';
  const company = jobRow?.company_name ? ` at ${jobRow.company_name}` : '';
  const noteText = note ? ` Note: ${note}` : '';
  const notifMessage = `An alumni has referred you to "${jobTitle}"${company}.${noteText}`;
  const notifMetadata = { entity_type: 'alumni_referral', job_id: jobId, shared_by: alumniProfileId };

  const notifResults = await Promise.all(
    newProfiles.map((p) =>
      supabase.schema('forge').rpc('notify_user', {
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
