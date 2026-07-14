// frontend/src/services/directoryApi.js
// Centralized API layer for Directory feature
// All directory data access goes through this file.

import { supabase } from '../utils/supabase';
import { withRetry, withTimeout } from '../utils/withRetry';

/**
 * Fetch directory profiles via the secure backend RPC.
 * This is the primary data source for directory listings.
 */
export async function fetchDirectorySecure({
  search = '',
  page = 1,
  pageSize = 24,
  sortBy = 'full_name,asc',
} = {}) {
  const trimmedSearch = (search || '').trim();
  const p_search = trimmedSearch.length ? trimmedSearch : null;
  const p_limit = pageSize;
  const p_offset = (page - 1) * pageSize;
  const [field, dir] = (sortBy || 'full_name,asc').split(',');
  const p_sort_field = field === 'graduation_year' ? 'graduation_year' : 'name';
  const p_sort_dir = (dir || 'asc').toLowerCase() === 'desc' ? 'desc' : 'asc';

  try {
    const { data, error } = await withRetry(
      () => withTimeout(
        supabase.rpc('get_directory_profiles_secure', {
          p_search,
          p_limit,
          p_offset,
          p_sort_field,
          p_sort_dir,
        }),
        25000
      ),
      { maxRetries: 3, delayMs: 800 }
    );
    if (error) throw error;
    return { data, error: null };
  } catch (primaryErr) {
    // Fallback: legacy 3-arg signature
    const { data, error } = await withRetry(
      () => withTimeout(
        supabase.rpc('get_directory_profiles_secure', {
          p_search,
          p_limit,
          p_offset,
        }),
        25000
      ),
      { maxRetries: 2, delayMs: 800 }
    );
    if (error) throw error;
    return { data, error: null };
  }
}

/**
 * Advanced directory search with extra filters (skills, industry, etc.)
 */
export async function fetchDirectoryAdvanced({
  search = '',
  graduationYear = null,
  department = null,
  degreeProgram = null,
  currentJobTitle = null,
  companyName = null,
  location = null,
  skills = null,
  industry = null,
  page = 1,
  pageSize = 24,
  sortBy = 'full_name,asc',
} = {}) {
  const [field, dir] = (sortBy || 'full_name,asc').split(',');
  const p_sort_field = field === 'graduation_year' ? 'graduation_year' : 'name';
  const p_sort_dir = (dir || 'asc').toLowerCase() === 'desc' ? 'desc' : 'asc';

  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('get_directory_profiles_advanced', {
        p_search: (search || '').trim() || null,
        p_graduation_year: graduationYear,
        p_department: department,
        p_degree_program: degreeProgram,
        p_current_job_title: currentJobTitle,
        p_company_name: companyName,
        p_location: location,
        p_skills: skills,
        p_industry: industry,
        p_limit: pageSize,
        p_offset: (page - 1) * pageSize,
        p_sort_field,
        p_sort_dir,
      }),
      25000
    ),
    { maxRetries: 3, delayMs: 800 }
  );
  if (error) throw error;
  return { data, error: null };
}

/**
 * Fetch a single profile's public details.
 */
export async function fetchProfile(profileId) {
  // P0 fix: directory_profiles_public no longer exposes email/phone/phone_number.
  // select('*') is safe — contact details must go through fetchProfileContact() RPC.
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.from('directory_profiles_public').select('*').eq('id', profileId).maybeSingle(),
      20000
    ),
    { maxRetries: 3, delayMs: 800 }
  );
  if (error) throw error;
  return { data, error: null };
}

/**
 * Fetch contact details for a profile (gated by connection status).
 */
export async function fetchProfileContact(profileId) {
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('get_profile_contact_details', { target_user_id: profileId }),
      20000
    ),
    { maxRetries: 3, delayMs: 800 }
  );
  if (error) throw error;
  return { data, error: null };
}

/**
 * Log a directory action for audit trail.
 */
export async function logDirectoryAction(action, targetProfileId = null, meta = {}) {
  try {
    await supabase.rpc('log_directory_action', {
      p_action: action,
      p_target_profile_id: targetProfileId,
      p_meta: meta,
    });
  } catch (e) {
    // Best-effort: swallow audit log errors to not break UX
  }
}

/**
 * Fetch profile view analytics ("who viewed my profile").
 */
export async function fetchProfileViewStats(profileId) {
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('get_profile_view_stats', { p_profile_id: profileId }),
      15000
    ),
    { maxRetries: 2, delayMs: 800 }
  );
  if (error) throw error;
  return { data, error: null };
}

/**
 * Log a profile view (deduplicated: one per viewer per day).
 */
export async function logProfileView(viewedId, source = 'directory') {
  try {
    await supabase.rpc('log_profile_view', {
      p_viewed_id: viewedId,
      p_source: source,
    });
  } catch (e) {
    // Best-effort
  }
}

/**
 * Fetch directory plan/tier feature flags.
 */
export async function fetchDirectoryPlanFeatures() {
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('get_directory_plan_features'),
      15000
    ),
    { maxRetries: 2, delayMs: 800 }
  );
  if (error) throw error;
  return { data, error: null };
}

// Legacy exports (deprecated, kept for backward compatibility)
export async function fetchPublicDirectory({ search = '', limit = 20, offset = 0 } = {}) {
  // P0 fix: alumni_directory_public no longer exposes email. select('*') is PII-safe.
  let query = supabase
    .from('alumni_directory_public')
    .select('*', { count: 'exact' })
    .range(offset, offset + limit - 1);

  if (search) {
    query = query.or([
      `full_name.ilike.%${search}%`,
      `degree_program.ilike.%${search}%`,
      `company_name.ilike.%${search}%`,
      `location_city.ilike.%${search}%`,
      `location_country.ilike.%${search}%`,
      `current_job_title.ilike.%${search}%`,
    ].join(','));
  }

  const { data, error, count } = await query;
  if (error) throw error;
  return { data, count };
}

export async function fetchMentorContact(mentorId) {
  const { data, error } = await supabase.rpc('get_mentor_contact', { mentor_uuid: mentorId });
  if (error) throw error;
  return data || {};
}

// ============================================================================
// Bookmarks — Save Profiles (8.9)
// ============================================================================

/**
 * Toggle a profile bookmark (add if absent, remove if present).
 * @param {string} profileId - The profile to bookmark/unbookmark
 * @param {string|null} notes - Optional notes for the bookmark
 * @returns {Promise<{success: boolean, action: string, bookmarked: boolean}>}
 */
export async function toggleProfileBookmark(profileId, notes = null) {
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('toggle_profile_bookmark', { p_profile_id: profileId, p_notes: notes }),
      15000
    ),
    { maxRetries: 2, delayMs: 800 }
  );
  if (error) throw error;
  return data || { success: false, action: 'noop', bookmarked: false };
}

/**
 * Fetch the current user's bookmarked profiles.
 * @param {number} limit
 * @param {number} offset
 * @returns {Promise<Array>} Array of bookmark objects with profile info
 */
export async function fetchProfileBookmarks(limit = 50, offset = 0) {
  const { data, error } = await withRetry(
    () => withTimeout(
      supabase.rpc('get_profile_bookmarks', { p_limit: limit, p_offset: offset }),
      15000
    ),
    { maxRetries: 2, delayMs: 800 }
  );
  if (error) throw error;
  return data?.bookmarks || [];
}

/**
 * Check if the current user has bookmarked a specific profile.
 * @param {string} profileId
 * @returns {Promise<boolean>}
 */
export async function isProfileBookmarked(profileId) {
  const { data, error } = await withTimeout(
    supabase.rpc('is_profile_bookmarked', { p_profile_id: profileId }),
    10000
  );
  if (error) throw error;
  return Boolean(data);
}
