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
