// Unified Reports API — wraps report RPCs for both user and admin use
// All calls go through SECURITY DEFINER RPCs with RLS enforcement.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { withRetry } from '../utils/withRetry';

const REPORT_RETRY_OPTS = { maxRetries: 2, delayMs: 800, timeoutMs: 15000 };

const VALID_SOURCES = ['dm', 'group_post', 'profile'];
const VALID_REASONS = [
  'Harassment or bullying',
  'Spam or scam',
  'Inappropriate content',
  'Hate speech',
  'Misinformation',
  'Other',
];

/**
 * Create a unified report (user-facing).
 * Works for DM messages, group posts, and user profiles.
 *
 * @param {Object} params
 * @param {string} params.source — 'dm' | 'group_post' | 'profile'
 * @param {string} params.targetUserId — UUID of the user being reported
 * @param {string} params.reason — report reason
 * @param {string} [params.details] — optional additional details
 * @param {string} [params.dmMessageId] — required if source='dm'
 * @param {string} [params.groupPostId] — required if source='group_post'
 * @param {string} [params.groupId] — required if source='group_post'
 * @param {string} [params.screenshotPath] — optional screenshot path
 * @returns {Promise<string>} report ID
 */
export async function createReport({
  source,
  targetUserId,
  reason,
  details = null,
  dmMessageId = null,
  groupPostId = null,
  groupId = null,
  screenshotPath = null,
}) {
  if (!VALID_SOURCES.includes(source)) throw new Error(`Invalid source: ${source}`);
  if (!targetUserId) throw new Error('targetUserId required');
  if (!reason || !reason.trim()) throw new Error('reason required');
  if (reason.length > 500) throw new Error('Reason must be 500 characters or fewer');
  if (details && details.length > 2000) throw new Error('Details must be 2000 characters or fewer');
  if (source === 'dm' && !dmMessageId) throw new Error('dmMessageId required for dm reports');
  if (source === 'group_post' && !groupPostId) throw new Error('groupPostId required for group_post reports');
  if (source === 'group_post' && !groupId) throw new Error('groupId required for group_post reports');

  return withRetry(async () => {
    const { data, error } = await supabase.rpc('create_report', {
      p_source: source,
      p_target_user_id: targetUserId,
      p_reason: reason.trim(),
      p_details: details?.trim() || null,
      p_dm_message_id: dmMessageId,
      p_group_post_id: groupPostId,
      p_group_id: groupId,
      p_screenshot_path: screenshotPath,
    });
    if (error) throw error;
    return data;
  }, REPORT_RETRY_OPTS);
}

/**
 * Admin: List reports with filters.
 *
 * @param {Object} params
 * @param {string} [params.status] — 'open' | 'reviewing' | 'actioned' | 'dismissed'
 * @param {string} [params.source] — 'dm' | 'group_post' | 'profile'
 * @param {string} [params.groupId] — filter by group
 * @param {string} [params.targetUserId] — filter by reported user
 * @param {number} [params.page=1] — 1-based page
 * @param {number} [params.pageSize=50]
 * @returns {Promise<{ reports: Array, total: number }>}
 */
export async function adminListReports({
  status = null,
  source = null,
  groupId = null,
  targetUserId = null,
  page = 1,
  pageSize = 50,
} = {}) {
  const limit = pageSize;
  const offset = (page - 1) * pageSize;

  return withRetry(async () => {
    const { data, error } = await supabase.rpc('admin_list_reports', {
      p_status: status,
      p_source: source,
      p_group_id: groupId,
      p_target_user_id: targetUserId,
      p_limit: limit,
      p_offset: offset,
    });
    if (error) {
      logger.error('adminListReports error:', error);
      throw error;
    }
    return { reports: data || [], total: data?.length || 0 };
  }, REPORT_RETRY_OPTS);
}

/**
 * Admin: Resolve a report (mark as actioned or dismissed).
 *
 * @param {string} reportId — UUID
 * @param {string} resolution — 'warning' | 'blocked' | 'dismissed'
 * @param {string} [notes] — optional resolution notes
 */
export async function adminResolveReport(reportId, resolution, notes = null) {
  if (!reportId) throw new Error('reportId required');
  if (!['warning', 'blocked', 'dismissed'].includes(resolution)) {
    throw new Error('Invalid resolution');
  }

  return withRetry(async () => {
    const { error } = await supabase.rpc('admin_resolve_report', {
      p_report_id: reportId,
      p_resolution: resolution,
      p_notes: notes,
    });
    if (error) {
      logger.error('adminResolveReport error:', error);
      throw error;
    }
  }, REPORT_RETRY_OPTS);
}

/**
 * Get report stats for admin dashboard.
 * Uses direct table query (RLS enforces admin access).
 */
export async function adminReportStats() {
  return withRetry(async () => {
    const { data, error } = await supabase
      .from('reports')
      .select('status, source')
      .order('created_at', { ascending: false })
      .limit(1000);

    if (error) {
      logger.error('adminReportStats error:', error);
      throw error;
    }

    const stats = {
      total: data?.length || 0,
      open: 0,
      reviewing: 0,
      actioned: 0,
      dismissed: 0,
      dm: 0,
      group_post: 0,
      profile: 0,
    };

    for (const row of data || []) {
      if (stats[row.status] !== undefined) stats[row.status]++;
      if (stats[row.source] !== undefined) stats[row.source]++;
    }

    return stats;
  }, REPORT_RETRY_OPTS);
}

export { VALID_REASONS };
