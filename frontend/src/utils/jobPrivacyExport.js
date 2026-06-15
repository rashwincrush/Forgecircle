/**
 * @fileoverview Job Portal privacy export / data portability utility
 * Generates a structured JSON export of a user's job-related personal data
 * for GDPR / DPDP compliance. No secrets or PII of other users are included.
 *
 * Covered data:
 * - Job applications submitted by the user
 * - Job alerts created by the user
 * - Bookmarks saved by the user
 * - Offer letters received by the user
 *
 * Usage:
 *   const blob = await exportJobData(userId);
 *   downloadJSON(blob, `job-data-${userId}.json`);
 */

import { supabase } from './supabase';
import logger from './logger';

/**
 * Fetches all job-related personal data for a user.
 * @param {string} userId
 * @returns {Promise<object|null>} structured data object or null on error
 */
export async function exportJobData(userId) {
  if (!userId) {
    logger.error('[jobPrivacyExport] userId required');
    return null;
  }

  try {
    const [applications, alerts, bookmarks, offers] = await Promise.all([
      supabase
        .from('job_applications')
        .select('id, job_id, status, cover_letter, resume_url, created_at, updated_at')
        .eq('applicant_id', userId)
        .order('created_at', { ascending: false }),
      supabase
        .from('job_alerts')
        .select('id, alert_name, keywords, location, job_type, experience_level, min_salary, max_salary, frequency, is_active, created_at')
        .eq('user_id', userId)
        .order('created_at', { ascending: false }),
      supabase
        .from('job_bookmarks')
        .select('id, job_id, created_at')
        .eq('user_id', userId)
        .order('created_at', { ascending: false }),
      supabase
        .from('offer_letters')
        .select('id, job_id, application_id, status, file_name, notes, expires_at, created_at')
        .eq('applicant_id', userId)
        .order('created_at', { ascending: false }),
    ]);

    const payload = {
      exported_at: new Date().toISOString(),
      user_id: userId,
      applications: applications.error ? [] : (applications.data || []),
      alerts: alerts.error ? [] : (alerts.data || []),
      bookmarks: bookmarks.error ? [] : (bookmarks.data || []),
      offers: offers.error ? [] : (offers.data || []),
    };

    return payload;
  } catch (err) {
    logger.error('[jobPrivacyExport] export failed:', err);
    return null;
  }
}

/**
 * Converts an object to a downloadable JSON Blob.
 * @param {object} data
 * @returns {Blob}
 */
export function toJSONBlob(data) {
  return new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
}

/**
 * Triggers browser download of a Blob.
 * @param {Blob} blob
 * @param {string} filename
 */
export function downloadBlob(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

/**
 * Convenience: export + download in one call.
 * @param {string} userId
 * @returns {Promise<boolean>} success
 */
export async function downloadJobDataExport(userId) {
  const data = await exportJobData(userId);
  if (!data) return false;
  const blob = toJSONBlob(data);
  const filename = `job-portal-data-export-${userId}-${Date.now()}.json`;
  downloadBlob(blob, filename);
  return true;
}
