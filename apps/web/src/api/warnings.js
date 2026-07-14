// Warnings API — wraps admin_warn_user RPC and related functions
// All calls go through SECURITY DEFINER RPCs with RLS enforcement.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { withRetry } from '../utils/withRetry';

const WARN_RETRY_OPTS = { maxRetries: 2, delayMs: 800, timeoutMs: 15000 };

/**
 * Client-side role guard for admin-only warning/block operations.
 * RLS remains the source of truth, but this prevents non-admins from
 * accidentally calling admin-only operations and gives a clear error.
 */
async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const { data: prof } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();
  const role = prof?.role;
  if (role !== 'admin' && role !== 'super_admin') {
    const err = new Error('Admin access required for this operation.');
    err.code = 'ADMIN_REQUIRED';
    throw err;
  }
}

/**
 * Admin/Group Admin: Issue a 7-day warning to a user.
 * This suspends their messaging and group posting access for 7 days.
 *
 * @param {Object} params
 * @param {string} params.targetUserId — UUID of user to warn
 * @param {string} params.reason — reason for warning
 * @param {string} [params.reportId] — linked report ID (optional)
 * @param {string} [params.groupId] — group context (required for group admin warnings)
 * @returns {Promise<Object>} { success, warning_id, warned_until, warning_count, escalated }
 */
export async function adminWarnUser({ targetUserId, reason, reportId = null, groupId = null }) {
  await requireAdmin();
  if (!targetUserId) throw new Error('targetUserId required');
  if (!reason || !reason.trim()) throw new Error('reason required');
  if (reason.length > 500) throw new Error('Reason must be 500 characters or fewer');

  return withRetry(async () => {
    const { data, error } = await supabase.rpc('admin_warn_user', {
      p_target_user_id: targetUserId,
      p_reason: reason.trim(),
      p_report_id: reportId,
      p_group_id: groupId,
    });
    if (error) {
      logger.error('adminWarnUser error:', error);
      throw error;
    }
    return data;
  }, WARN_RETRY_OPTS);
}

/**
 * Admin: Block a user (uses existing admin_block_user RPC).
 * This fully blocks the user — they cannot log in.
 * Only platform admins and super admins can block.
 *
 * @param {Object} params
 * @param {string} params.targetUserId — UUID of user to block
 * @param {string} params.reason — reason for blocking
 * @param {string} [params.reportId] — linked report ID (optional)
 * @returns {Promise<Object>} block result
 */
export async function adminBlockUser({ targetUserId, reason, reportId = null }) {
  await requireAdmin();
  if (!targetUserId) throw new Error('targetUserId required');
  if (!reason || !reason.trim()) throw new Error('reason required');

  return withRetry(async () => {
    const { data, error } = await supabase.rpc('admin_block_user', {
      target_user_id: targetUserId,
      reason: reason.trim(),
    });
    if (error) {
      logger.error('adminBlockUser error:', error);
      throw error;
    }

    // If reportId provided, resolve the report as 'blocked'
    if (reportId) {
      try {
        await supabase.rpc('admin_resolve_report', {
          p_report_id: reportId,
          p_resolution: 'blocked',
          p_notes: 'User blocked: ' + reason.trim(),
        });
      } catch (resolveErr) {
        logger.error('Failed to resolve report after block:', resolveErr);
        // Don't fail the whole operation — user is already blocked
      }
    }

    return data;
  }, WARN_RETRY_OPTS);
}
