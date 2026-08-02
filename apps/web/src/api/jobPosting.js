import { supabase } from '../utils/supabase';

/**
 * Return the current Supabase session's access token, or null if unauthenticated.
 * Throws if the underlying session lookup fails.
 */
export async function getAuthToken() {
  const { data: { session }, error } = await supabase.auth.getSession();
  if (error) throw error;
  return session?.access_token || null;
}

/**
 * Return the current Supabase auth session.
 * Throws if the underlying session lookup fails.
 */
export async function getAuthSession() {
  const { data: { session }, error } = await supabase.auth.getSession();
  if (error) throw error;
  return { session };
}

/**
 * Check the server-side job posting rate limit.
 * Returns the RPC result, or true on any error (fail open).
 */
export async function checkJobPostingRateLimit() {
  const { data, error } = await supabase.rpc('check_job_posting_rate_limit');
  if (error) return true;
  return data;
}

/**
 * Ensure the current employer has a company profile and return its id.
 * Throws if the RPC fails or no company id is returned.
 */
export async function ensureEmployerCompany() {
  const { data, error } = await supabase.rpc('ensure_employer_company');
  if (error || !data) {
    const err = new Error('Company profile required');
    err.code = 'NO_COMPANY';
    throw err;
  }
  return data;
}

/**
 * Look up a company by exact name and return the row.
 * Throws if the lookup fails.
 */
export async function lookupCompanyByName(companyName) {
  const { data, error } = await supabase
    .from('companies')
    .select('id')
    .eq('name', companyName)
    .single();
  if (error) throw error;
  return data;
}

/**
 * Check whether an identical job post already exists for the current user.
 * Returns the matching row or null. Throws on query error.
 */
export async function findExistingJob({ createdBy, title, companyName, deadline }) {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, company_name, application_deadline')
    .eq('created_by', createdBy)
    .eq('title', title)
    .eq('company_name', companyName)
    .eq('application_deadline', deadline)
    .maybeSingle();
  if (error) throw error;
  return data;
}

/**
 * Upload a company logo to storage and return its public URL.
 * Throws if the upload or URL resolution fails.
 */
export async function uploadCompanyLogo(file, fileName) {
  const { error: uploadError } = await supabase.storage
    .from('company-logos')
    .upload(fileName, file, { cacheControl: '3600' });
  if (uploadError) throw uploadError;

  const { data: urlData } = supabase.storage
    .from('company-logos')
    .getPublicUrl(fileName);
  if (!urlData?.publicUrl) {
    throw new Error('Failed to resolve public logo URL');
  }
  return { publicUrl: urlData.publicUrl };
}

/**
 * Insert a Quick Link job and return the created row.
 * Throws on insert error.
 */
export async function insertQuickLinkJob(insertPayload) {
  const { data, error } = await supabase
    .from('jobs')
    .insert(insertPayload, { returning: 'representation' });
  if (error) throw error;
  return data;
}

/**
 * Create a job via the create_job_safe RPC.
 * Throws on RPC error.
 */
export async function createJobSafe(insertPayload) {
  const { data, error } = await supabase.rpc('create_job_validated', { p_job_data: insertPayload });
  if (error) throw error;
  return data;
}
