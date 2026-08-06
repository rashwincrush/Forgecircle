import { supabase, ensureValidSession, guardEmployers } from '../utils/supabase';
import { sanitizeText } from '../utils/sanitize';
import { withRetry } from '../utils/withRetry';
import logger from '../utils/logger';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';
import { buildGroupAvatarPath } from '../utils/storagePath';
import { withErrorHandler, requireAdmin, requireSuperAdmin } from './apiHelpers';

// Create (pending) via SECURITY DEFINER RPC
export const createGroup = withErrorHandler(async ({ name, description = '', isPrivate = false, tags = [], category = null, allowStudents = false }) => {
  await guardEmployers();
  await ensureValidSession();

  // Client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary)
  const { data: userData } = await supabase.auth.getUser();
  const rl = checkRateLimit(rateLimitKey('group:create', userData?.user?.id), 5, 60000); // 5 groups per minute
  if (!rl.allowed) {
    throw new Error(`Rate limit exceeded. Try again in ${Math.ceil(rl.retryAfterMs / 1000)} seconds.`);
  }

  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('create_group_and_add_admin', {
      group_name: name.trim(),
      group_description: (description || '').trim(),
      group_is_private: !!isPrivate,
      group_tags: Array.isArray(tags) ? tags :
        (tags || '').split(',').map(t => t.trim()).filter(Boolean),
      group_allow_students: allowStudents
    }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[createGroup] retrying...', err?.message) }
  );
  if (error) throw error;

  // Update category if provided (RPC doesn't accept it yet)
  if (category && data) {
    await supabase.schema('public').from('groups').update({ category }).eq('id', data);
  }

  return data; // group_id
});

// Load groups visible to the current user (RLS will filter)
export const fetchGroups = withErrorHandler(async () => {
  const { data, error } = await supabase
    .schema('public')
    .from('groups')
    .select('id,name,description,is_private,is_admin_only_posts,is_archived,is_approved,approval_status,created_by,group_avatar_url,tags,created_at')
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data;
});

// Role-aware listing via secure RPC (preferred for new code)
export async function fetchGroupsRpc() {
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('list_groups_for_current_user'),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[fetchGroupsRpc] retrying...', err?.message) }
  );
  if (error) throw error;
  return data || [];
}

// Paged listing via list_groups_for_current_user_paged. This preserves the
// same visibility rules but only returns a window of rows per call so that
// callers can implement server-side pagination.
export async function fetchGroupsPagedRpc({ limit = 20, offset = 0 } = {}) {
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('list_groups_for_current_user_paged', {
      p_limit: limit,
      p_offset: offset,
    }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[fetchGroupsPagedRpc] retrying...', err?.message) }
  );
  if (error) throw error;
  return data || [];
}

// One group + my membership (if any)
export async function fetchGroup(groupId, userId) {
  const [g, m] = await Promise.all([
    supabase.schema('public').from('groups').select('*').eq('id', groupId).single(),
    userId
      ? supabase.schema('public').from('group_members').select('role,status', { head: false }).eq('group_id', groupId).eq('user_id', userId).maybeSingle()
      : Promise.resolve({ data: null, error: null })
  ]);
  if (g.error) throw g.error;
  return { group: g.data, myMembership: m.data };
}

// NOTE: Legacy helpers below are kept for backward compatibility but should
// not be used for new code. All membership mutations must go through the
// RPC-based helpers further down (joinGroup, approveGroupMember, etc.).

// Public self-join (deprecated) – use joinGroup instead
export async function joinPublicGroup(groupId, userId) {
  return joinGroup(groupId);
}

// Private request to join (deprecated) – use joinGroup instead
export async function requestJoinPrivateGroup(groupId, userId) {
  return joinGroup(groupId);
}

// Admin: approve/deny a pending request (deprecated) – use approveGroupMember / rejectGroupMember
export async function decideJoinRequest(id, status) {
  throw new Error('decideJoinRequest is no longer supported. Use approveGroupMember / rejectGroupMember.');
}

// Admin/Group-admin: invite/add member directly (deprecated) – use inviteMemberByEmail or approveGroupMember
export async function addMember(groupId, userId, role = 'member') {
  return approveGroupMember(groupId, userId);
}

// Leave group (self) (deprecated) – use leaveGroupRpc
export async function leaveGroup(groupId, userId) {
  return leaveGroupRpc(groupId);
}

// Promote/Demote (admin or group-admin) (deprecated) – use setMemberRoleRpc
export async function setMemberRole(groupId, userId, role) {
  return setMemberRoleRpc(groupId, userId, role);
}

// Toggle admin-only posts (creator/group-admin/site-admin) via RPC
export async function setAdminOnlyPosts(groupId, on) {
	await guardEmployers();
	const { error } = await supabase.schema('public').rpc('set_group_admin_only_posts', {
		p_group_id: groupId,
		p_on: !!on,
	});
	if (error) throw error;
}

// Archive/unarchive (site admin OR group admin)
export async function setArchived(groupId, on) {
  await guardEmployers();
  const { error } = await supabase.schema('public').rpc('archive_group', { p_group_id: groupId });
  if (error) throw error;
}

// Posts (respect admin-only + archived in UI; RLS enforces anyway)
export async function createPost(groupId, content, userId) {
  await guardEmployers();

  // Client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary)
  const rl = checkRateLimit(rateLimitKey('group:post', userId), 5, 60000); // 5 posts per minute
  if (!rl.allowed) {
    throw new Error(`Rate limit exceeded. Try again in ${Math.ceil(rl.retryAfterMs / 1000)} seconds.`);
  }

  const { error } = await supabase
    .schema('public')
    .from('group_posts')
    .insert({ group_id: groupId, user_id: userId, content: sanitizeText(content), status: 'approved' });
  if (error) throw error;

  // TS-GRP-12: Notify all group members except the poster (capped at 50)
  notifyGroupMembersNewPost(groupId, userId).catch((e) => {
    logger.warn('[createPost] notifyGroupMembersNewPost: non-fatal failure', e?.message || e);
  });
}
export async function updatePost(postId, content) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_posts')
    .update({ content: sanitizeText(content) })
    .eq('id', postId);
  if (error) throw error;
}
export async function deletePost(postId) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_posts')
    .delete()
    .eq('id', postId);
  if (error) throw error;
}

// Comments: use group_comments (canonical) — table has (post_id, author_id, content, ...)
export async function createComment(postId, _groupId, content, userId) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_comments')
    .insert({ post_id: postId, author_id: userId, content: sanitizeText(content) });
  if (error) throw error;
}
export async function updateComment(id, content) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_comments')
    .update({ content: sanitizeText(content) })
    .eq('id', id);
  if (error) throw error;
}
// deleteComment is now canonical in api/comments.js — kept here for backward compat.
export { deleteComment } from './comments';

// Moderation RPCs (JS build uses this file by default when importing '../api/groups')
// Join a group using the hardened join_group RPC.
// Returns a membership state string: 'active' | 'pending'.
export const joinGroup = withErrorHandler(async (groupId) => {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('join_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[joinGroup] retrying...', err?.message) }
  );
  if (error) throw error;

  // TS-GRP-12: Notification now handled by trg_dispatch_group_memberships DB trigger
  // calling dispatch_notification(). Frontend call removed to prevent duplicates.
  // if (data === 'pending') {
  //   notifyGroupAdminsJoinRequest(groupId).catch((e) => {
  //     logger.warn('[joinGroup] notifyGroupAdminsJoinRequest: non-fatal failure', e?.message || e);
  //   });
  // }

  return data; // expected to be 'joined' or 'pending'
});

// Alias matching the TypeScript helper name
export async function joinGroupRpc(groupId) {
  return joinGroup(groupId);
}

export async function inviteMemberByEmail(groupId, email) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('invite_member_by_email', { p_group_id: groupId, p_email: String(email || '').toLowerCase() }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[inviteMemberByEmail] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function listPendingMembers(groupId) {
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('list_pending_members', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[listPendingMembers] retrying...', err?.message) }
  );
  if (error) throw error;
  return data || [];
}

export async function approveGroupMember(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('approve_group_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[approveGroupMember] retrying...', err?.message) }
  );
  if (error) throw error;

  // TS-GRP-12: Notification now handled by trg_dispatch_group_memberships DB trigger
  // calling dispatch_notification(). Frontend call removed to prevent duplicates.
  // notifyUserJoinApproved(userId, groupId).catch((e) => {
  //   logger.warn('[approveGroupMember] notifyUserJoinApproved: non-fatal failure', e?.message || e);
  // });
}

export async function rejectGroupMember(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('reject_group_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupMember] retrying...', err?.message) }
  );
  if (error) throw error;

  // TS-GRP-12: Notification now handled by trg_dispatch_group_memberships DB trigger
  // calling dispatch_notification(). Frontend call removed to prevent duplicates.
  // notifyUserJoinRejected(userId, groupId).catch((e) => {
  //   logger.warn('[rejectGroupMember] notifyUserJoinRejected: non-fatal failure', e?.message || e);
  // });
}

export async function setMemberRoleRpc(groupId, userId, role) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('set_member_role', { p_group_id: groupId, p_user_id: userId, p_role: role }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[setMemberRoleRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function removeMemberRpc(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('remove_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[removeMemberRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function leaveGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('leave_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[leaveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

// Lifecycle RPC helpers matching TS API
export async function approveGroupRpc(groupId) {
  await requireAdmin();
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('approve_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[approveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function rejectGroupRpc(groupId, reason) {
  await requireAdmin();
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('reject_group', {
      p_group_id: groupId,
      p_reason: reason || null,
    }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function archiveGroupRpc(groupId) {
  await requireAdmin();
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('archive_group', { p_group_id: groupId, p_archived: true }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[archiveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function unarchiveGroupRpc(groupId) {
  await requireAdmin();
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.schema('public').rpc('archive_group', { p_group_id: groupId, p_archived: false }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[unarchiveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

// ── Emoji Reactions ──

export async function saveReaction(postId, reaction) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_post_reactions')
    .insert({ post_id: postId, reaction });
  if (error) throw error;
}

export async function deleteReaction(postId, reaction) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .from('group_post_reactions')
    .delete()
    .eq('post_id', postId)
    .eq('reaction', reaction);
  if (error) throw error;
}

export async function fetchReactions(postIds) {
  if (!postIds?.length) return [];
  const { data, error } = await supabase
    .schema('public')
    .from('group_post_reactions')
    .select('post_id, reaction, user_id')
    .in('post_id', postIds);
  if (error) throw error;
  return data || [];
}

export async function setAlumniOnly(groupId, alumniOnly) {
	await guardEmployers();
	const { error } = await withRetry(
		() => supabase.schema('public').rpc('set_group_alumni_only', {
			p_group_id: groupId,
			p_on: !!alumniOnly,
		}),
		{ maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[setAlumniOnly] retrying...', err?.message) }
	);
	if (error) throw error;
}

// Update group avatar URL (used after uploading to storage)
export async function updateGroupAvatarRpc(groupId, url) {
	await guardEmployers();
	const { error } = await withRetry(
		() => supabase.schema('public').rpc('update_group_avatar', {
			p_group_id: groupId,
			p_url: url || null,
		}),
		{ maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[updateGroupAvatarRpc] retrying...', err?.message) }
	);
	if (error) throw error;
}

// Allow a user to withdraw their own pending join request for a group.
export async function withdrawJoinRequest(groupId) {
	await guardEmployers();
	const { error } = await withRetry(
		() => supabase.schema('public').rpc('cancel_group_join_request', { p_group_id: groupId }),
		{ maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[withdrawJoinRequest] retrying...', err?.message) }
	);
	if (error) throw error;
}

// Accept a pending group invite or join request for the current user.
export async function acceptGroupInvite(groupId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('accept_group_invite', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[acceptGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Reject/decline a pending group invite for the current user.
export async function rejectGroupInvite(groupId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('reject_group_invite', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Cancel a group invite (by inviter or group admin).
export async function cancelGroupInvite(inviteId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.schema('public').rpc('cancel_group_invite', { p_invite_id: inviteId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[cancelGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Delete a group permanently (platform_owner only).
export async function deleteGroupRpc(groupId) {
  await requireSuperAdmin();
  await guardEmployers();
  const { error } = await supabase.schema('public').rpc('delete_group_secure', { p_group_id: groupId });
  if (error) throw error;
}

// ─── Moderation: Reports + Audit Log ──────────────────────────────────────────

/**
 * Fetch reported content (posts) for a group with optional status filter.
 * Joins group_post_reports → group_posts → profiles to surface reason,
 * reporter, author, and post content.
 * @param {string} groupId
 * @param {string} [status] — 'open' | 'resolved' | 'removed' | 'approved' | 'archived'
 * @returns {Promise<Array>} Array of report rows
 */
export async function getGroupReports(groupId, status) {
  let query = supabase
    .schema('public')
    .from('group_post_reports')
    .select(`
      id,
      post_id,
      reporter_id,
      reason,
      status,
      created_at,
      group_posts!inner ( id, group_id, content, author_id, status, profiles!group_posts_author_id_fkey ( id, first_name, last_name, full_name ) ),
      profiles!group_post_reports_reporter_id_fkey ( id, first_name, last_name, full_name )
    `)
    .eq('group_posts.group_id', groupId)
    .order('created_at', { ascending: false });

  if (status && status !== 'all') {
    query = query.eq('status', status);
  }

  const { data, error } = await withRetry(
    () => query,
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[getGroupReports] retrying...', err?.message) }
  );
  if (error) throw error;
  return data || [];
}

/**
 * Resolve a group post report by updating its status and recording an audit
 * log entry. Group admins / site admins only (RLS enforces).
 * @param {string} reportId
 * @param {string} action — 'remove' | 'approve' | 'warn' | 'archive'
 * @param {string} [notes]
 * @returns {Promise<{ reportId: string, action: string }>}
 */
export async function resolveGroupReport(reportId, action, notes) {
  await guardEmployers();

  // Map UI action to report status
  const statusMap = {
    remove: 'removed',
    approve: 'approved',
    warn: 'resolved',
    archive: 'archived',
  };
  const newStatus = statusMap[action] || 'resolved';

  // 1. Update the report status
  const { data: report, error: updateErr } = await supabase
    .schema('public')
    .from('group_post_reports')
    .update({ status: newStatus })
    .eq('id', reportId)
    .select('id, post_id, reporter_id')
    .single();
  if (updateErr) throw updateErr;

  // 2. If removing, soft-delete the post (set status to 'removed')
  if (action === 'remove' && report?.post_id) {
    const { error: postErr } = await supabase
      .schema('public')
      .from('group_posts')
      .update({ status: 'removed' })
      .eq('id', report.post_id);
    if (postErr) logger.warn('[resolveGroupReport] failed to update post status', postErr?.message);
  }

  // 3. Record audit log entry (group_audit_log is service-role insert, but we
  //    attempt via RPC-friendly direct insert; RLS allows admin reads, inserts
  //    are service_role only so this may silently fail for client — that's OK,
  //    the report status update is the authoritative action).
  try {
    const { data: userData } = await supabase.auth.getUser();
    const actorId = userData?.user?.id;
    if (actorId && report?.post_id) {
      // Fetch group_id for the post
      const { data: postData } = await supabase
        .schema('public')
        .from('group_posts')
        .select('group_id')
        .eq('id', report.post_id)
        .single();
      if (postData?.group_id) {
        await supabase.schema('public').rpc('log_group_audit_event', {
          p_group_id: postData.group_id,
          p_actor_id: actorId,
          p_action: `report_${action}`,
          p_details: { report_id: reportId, post_id: report.post_id, notes: notes || null },
        });
      }
    }
  } catch (auditErr) {
    // Audit log is best-effort — don't fail the resolution
    logger.warn('[resolveGroupReport] audit log failed (non-fatal)', auditErr?.message);
  }

  return { reportId, action };
}

/**
 * Fetch the moderation audit log for a group.
 * Reads from group_audit_log (admin-readable via RLS).
 * @param {string} groupId
 * @returns {Promise<Array>} Array of audit log entries
 */
export async function getGroupModerationLog(groupId) {
  const { data, error } = await supabase
    .schema('public')
    .from('group_audit_log')
    .select(`
      id,
      group_id,
      actor_id,
      action,
      details,
      created_at,
      profiles!group_audit_log_actor_id_fkey ( id, first_name, last_name, full_name )
    `)
    .eq('group_id', groupId)
    .order('created_at', { ascending: false })
    .limit(100);
  if (error) throw error;
  return data || [];
}

// ─── Rate Limit Settings ──────────────────────────────────────────────────────

/**
 * Fetch rate-limit usage counters for members of a group.
 * Reads from group_rate_limits joined with group_members to show per-user
 * action counts within the current window.
 * @param {string} groupId
 * @returns {Promise<Array>} Array of { user_id, action_type, window_start, count, profile }
 */
export async function getGroupRateLimits(groupId) {
  // Get member user IDs for this group
  const { data: members, error: memberErr } = await supabase
    .schema('public')
    .from('group_members')
    .select('user_id, profiles ( id, first_name, last_name, full_name )')
    .eq('group_id', groupId)
    .eq('status', 'approved');
  if (memberErr) throw memberErr;

  const userIds = (members || []).map((m) => m.user_id);
  if (!userIds.length) return [];

  // Fetch rate limit counters for these users
  const { data: limits, error: limitsErr } = await supabase
    .schema('public')
    .from('group_rate_limits')
    .select('id, user_id, action_type, window_start, count')
    .in('user_id', userIds)
    .order('window_start', { ascending: false });
  if (limitsErr) throw limitsErr;

  // Attach profile info
  const profileMap = new Map();
  (members || []).forEach((m) => {
    if (m.profiles) profileMap.set(m.user_id, m.profiles);
  });

  return (limits || []).map((row) => ({
    ...row,
    profile: profileMap.get(row.user_id) || null,
  }));
}

/**
 * Update group rate-limit settings.
 * NOTE: The group_rate_limits table is a per-user counter table enforced by
 * increment_group_rate_limit() RPC with hardcoded max values. There is no
 * per-group settings table yet. This function stores the desired limits in
 * the group's metadata so admins can document intended limits; actual
 * enforcement requires a backend RPC update (tracked separately).
 * @param {string} groupId
 * @param {{ maxPostsPerHour?: number, maxCommentsPerHour?: number, maxReportsPerDay?: number }} settings
 * @returns {Promise<{ success: boolean }>}
 */
export async function updateGroupRateLimits(groupId, settings) {
  await guardEmployers();
  const { error } = await supabase
    .schema('public')
    .rpc('update_group_rate_limit_settings', {
      p_group_id: groupId,
      p_settings: {
        max_posts_per_hour: settings.maxPostsPerHour ?? null,
        max_comments_per_hour: settings.maxCommentsPerHour ?? null,
        max_reports_per_day: settings.maxReportsPerDay ?? null,
        updated_at: new Date().toISOString(),
      },
    });
  if (error) throw error;
  return { success: true };
}

/**
 * P3 fix: Notify group creator when their group is approved or rejected.
 * Uses notify_user RPC (SECURITY DEFINER) to bypass RLS — direct inserts
 * are blocked by notifications_insert_via_function policy when recipient_id ≠ auth.uid().
 * Fire-and-forget — must not crash the parent workflow.
 * @param {{ creatorId: string, groupName: string, approved: boolean, reason?: string }} params
 * @returns {Promise<{ error: any | null }>}
 */
export async function notifyGroupCreatorDecision({ creatorId, groupName, approved, reason }) {
  try {
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: creatorId,
      p_type: approved ? 'group_approved' : 'group_rejected',
      p_title: approved ? 'Group Approved' : 'Group Rejected',
      p_message: approved
        ? `Your group "${groupName}" has been approved and is now visible to members.`
        : `Your group "${groupName}" was not approved.${reason ? ` Reason: ${reason}` : ''}`,
      p_metadata: { group_name: groupName, approved, reason: reason || null, entity_type: 'group' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

// ─── TS-GRP-12: Group Activity Notifications ─────────────────────────────────
//
// Fire-and-forget notification helpers for group activity events. Each helper
// queries the data it needs (group name, admin/member IDs) and sends
// notifications via the notify_user RPC. All helpers are wrapped in try/catch
// and never throw — a notification failure must never block the parent
// operation.

/**
 * TS-GRP-12 — Fetch a group's name by ID. Returns null on error.
 * @param {string} groupId
 * @returns {Promise<string | null>}
 */
async function fetchGroupName(groupId) {
  try {
    const { data, error } = await supabase
      .schema('public')
      .from('groups')
      .select('name')
      .eq('id', groupId)
      .maybeSingle();
    if (error || !data) return null;
    return data.name;
  } catch {
    return null;
  }
}

/**
 * TS-GRP-12 — Fetch active admin user IDs for a group.
 * @param {string} groupId
 * @returns {Promise<string[]>}
 */
async function fetchGroupAdminIds(groupId) {
  try {
    const { data, error } = await supabase
      .schema('public')
      .from('group_members')
      .select('user_id')
      .eq('group_id', groupId)
      .eq('role', 'admin')
      .eq('status', 'approved');
    if (error || !data) return [];
    return data.map((m) => m.user_id).filter(Boolean);
  } catch {
    return [];
  }
}

/**
 * TS-GRP-12 — Fetch active member user IDs for a group, optionally excluding
 * a user. Capped at `cap` recipients (default 50) for performance with large
 * groups — notifying thousands of members synchronously would be too slow.
 * @param {string} groupId
 * @param {string} [excludeUserId] - user ID to exclude (e.g. the poster)
 * @param {number} [cap=50] - max number of member IDs to return
 * @returns {Promise<string[]>}
 */
async function fetchGroupMemberIds(groupId, excludeUserId, cap = 50) {
  try {
    const { data, error } = await supabase
      .schema('public')
      .from('group_members')
      .select('user_id')
      .eq('group_id', groupId)
      .eq('status', 'approved')
      .limit(cap);
    if (error || !data) return [];
    let ids = data.map((m) => m.user_id).filter(Boolean);
    if (excludeUserId) {
      ids = ids.filter((id) => id !== excludeUserId);
    }
    return ids;
  } catch {
    return [];
  }
}

/**
 * TS-GRP-12 — Notify all group admins that a user has requested to join.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} groupId
 */
async function notifyGroupAdminsJoinRequest(groupId) {
  try {
    const groupName = await fetchGroupName(groupId);
    if (!groupName) return;

    const adminIds = await fetchGroupAdminIds(groupId);
    if (!adminIds.length) return;

    await Promise.all(
      adminIds.map((adminId) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: adminId,
          p_type: 'group_join_request',
          p_title: 'New Join Request',
          p_message: `A new member has requested to join "${groupName}".`,
          p_link: `/groups/${groupId}`,
          p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
        })
      )
    );
  } catch (e) {
    logger.warn('notifyGroupAdminsJoinRequest: non-fatal failure', e?.message || e);
  }
}

/**
 * TS-GRP-12 — Notify a user that their join request was approved.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} userId
 * @param {string} groupId
 */
async function notifyUserJoinApproved(userId, groupId) {
  try {
    const groupName = await fetchGroupName(groupId);
    if (!groupName) return;

    await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: userId,
      p_type: 'group_join_approved',
      p_title: 'Join Request Approved',
      p_message: `Your request to join "${groupName}" has been approved.`,
      p_link: `/groups/${groupId}`,
      p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
    });
  } catch (e) {
    logger.warn('notifyUserJoinApproved: non-fatal failure', e?.message || e);
  }
}

/**
 * TS-GRP-12 — Notify a user that their join request was rejected.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} userId
 * @param {string} groupId
 */
async function notifyUserJoinRejected(userId, groupId) {
  try {
    const groupName = await fetchGroupName(groupId);
    if (!groupName) return;

    await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: userId,
      p_type: 'group_join_rejected',
      p_title: 'Join Request Not Approved',
      p_message: `Your request to join "${groupName}" was not approved.`,
      p_link: `/groups/${groupId}`,
      p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
    });
  } catch (e) {
    logger.warn('notifyUserJoinRejected: non-fatal failure', e?.message || e);
  }
}

/**
 * TS-GRP-12 — Notify group members (except the poster) about a new post.
 * Capped at 50 recipients for performance with large groups.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} groupId
 * @param {string} posterId - user ID of the poster (excluded from notifications)
 */
async function notifyGroupMembersNewPost(groupId, posterId) {
  try {
    const groupName = await fetchGroupName(groupId);
    if (!groupName) return;

    // Cap at 50 members to avoid performance issues with large groups
    const memberIds = await fetchGroupMemberIds(groupId, posterId, 50);
    if (!memberIds.length) return;

    await Promise.all(
      memberIds.map((memberId) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: memberId,
          p_type: 'group',
          p_title: 'New Group Post',
          p_message: `New post in "${groupName}".`,
          p_link: `/groups/${groupId}`,
          p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
        })
      )
    );
  } catch (e) {
    logger.warn('notifyGroupMembersNewPost: non-fatal failure', e?.message || e);
  }
}

/**
 * TS-GRP-12 — Notify group members about a new announcement.
 * Capped at 50 recipients for performance with large groups.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {string} groupId
 */
export async function notifyGroupMembersAnnouncement(groupId) {
  try {
    const groupName = await fetchGroupName(groupId);
    if (!groupName) return;

    // Cap at 50 members to avoid performance issues with large groups
    const memberIds = await fetchGroupMemberIds(groupId, null, 50);
    if (!memberIds.length) return;

    await Promise.all(
      memberIds.map((memberId) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: memberId,
          p_type: 'group',
          p_title: 'New Group Announcement',
          p_message: `New announcement in "${groupName}".`,
          p_link: `/groups/${groupId}`,
          p_metadata: { entity_type: 'group', group_id: groupId, group_name: groupName },
        })
      )
    );
  } catch (e) {
    logger.warn('notifyGroupMembersAnnouncement: non-fatal failure', e?.message || e);
  }
}

// Group resources
export async function fetchGroupResources(groupId) {
  const { data, error } = await supabase
    .schema('public')
    .from('group_resources')
    .select(`
      id, title, description, resource_type, url, storage_path, file_size, mime_type,
      is_pinned, pin_order, download_count, created_at,
      uploader:uploaded_by(id, full_name, avatar_url)
    `)
    .eq('group_id', groupId)
    .order('is_pinned', { ascending: false })
    .order('pin_order', { ascending: true })
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function toggleGroupResourcePin(id, currentPinned) {
  const { error } = await supabase
    .schema('public')
    .from('group_resources')
    .update({ is_pinned: !currentPinned, pin_order: !currentPinned ? 0 : null })
    .eq('id', id);
  if (error) throw error;
}

export async function deleteGroupResource(id) {
  const { error } = await supabase.schema('public').from('group_resources').delete().eq('id', id);
  if (error) throw error;
}

export async function incrementResourceDownloadCount(resourceId) {
  const { data, error } = await supabase.rpc('increment_resource_download_count', {
    p_resource_id: resourceId,
  });
  if (error) throw error;
  return data;
}

export async function createGroupResource({ groupId, userId, title, description = '', resourceType, url = '' }) {
  const { error } = await supabase.schema('public').from('group_resources').insert({
    group_id: groupId,
    uploaded_by: userId,
    title: title.trim(),
    description: description.trim() || null,
    resource_type: resourceType,
    url: url.trim() || null,
  });
  if (error) throw error;
}

// ─── Group Detail Helpers (moved/refactored from GroupDetail.js) ───────────────

export async function countGroupMembers(groupId, { status = 'approved' } = {}) {
  let q = supabase
    .schema('public')
    .from('group_members')
    .select('user_id', { count: 'exact', head: true })
    .eq('group_id', groupId);
  if (status) q = q.eq('status', status);
  const { count, error } = await q;
  return { count: count ?? 0, error };
}

export async function countGroupAdminsExcluding(groupId, userId) {
  const { count, error } = await supabase
    .schema('public')
    .from('group_members')
    .select('role', { count: 'exact', head: true })
    .eq('group_id', groupId)
    .eq('role', 'admin')
    .eq('status', 'approved')
    .neq('user_id', userId);
  return { count: count ?? 0, error };
}

export async function getMyGroupMembership(groupId, userId = null) {
  let targetUserId = userId;
  if (!targetUserId) {
    const { data: authData, error: authErr } = await supabase.auth.getUser();
    if (authErr || !authData?.user) return { data: null, error: authErr || new Error('Not authenticated') };
    targetUserId = authData.user.id;
  }
  const { data, error } = await supabase
    .schema('public')
    .from('group_members')
    .select('role, status')
    .eq('group_id', groupId)
    .eq('user_id', targetUserId)
    .maybeSingle();
  if (error && error.code === 'PGRST116') return { data: null, error: null };
  return { data, error };
}

export async function uploadGroupAvatar(file, tenantId, groupId) {
  const path = buildGroupAvatarPath(tenantId, groupId, 'avatar.jpg');
  const { error: uploadError } = await supabase.storage
    .from('group_avatars')
    .upload(path, file, { upsert: true, contentType: file.type || 'image/jpeg', cacheControl: '3600' });
  if (uploadError) throw uploadError;

  const { data: pub } = supabase.storage.from('group_avatars').getPublicUrl(path);
  return { publicUrl: pub?.publicUrl || '', path };
}

export async function fetchGroupDetails(groupId, options = {}) {
  const { includeMembers = false, memberLimit = 50 } = options;

  const { data: base, error: groupErr } = await supabase
    .schema('public')
    .from('groups')
    .select('*')
    .eq('id', groupId)
    .maybeSingle();

  if (groupErr) return { data: null, error: groupErr };
  if (!base) return { data: null, error: { message: 'Group not found', code: 'not_found' } };

  const promises = [];

  const creatorPromise = base?.created_by
    ? supabase
        .schema('public')
        .from('profiles')
        .select('id, full_name, avatar_url')
        .eq('id', base.created_by)
        .maybeSingle()
    : Promise.resolve({ data: null });
  promises.push(creatorPromise);

  const membersPromise = includeMembers
    ? fetchGroupMembers(groupId, memberLimit, 0)
    : Promise.resolve({ data: null, error: null });
  promises.push(membersPromise);

  const [creatorResult, membersResult] = await Promise.all(promises);

  const data = {
    ...base,
    creator: creatorResult.data || null,
  };

  if (includeMembers && !membersResult.error) {
    data.members = membersResult.data;
  }

  return { data, error: null };
}

export async function fetchGroupMembers(groupId, limit = 50, offset = 0) {
  const { data, error } = await supabase
    .schema('public')
    .from('group_members')
    .select(`
      role,
      joined_at,
      created_at,
      user_id,
      profiles!group_members_user_id_fkey ( id, full_name, avatar_url, headline )
    `)
    .eq('group_id', groupId)
    .eq('status', 'approved')
    .order('joined_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (error) return { data: null, error };
  const rows = Array.isArray(data) ? data : [];
  const mapped = rows.map((r) => ({
    role: r.role,
    created_at: r.joined_at || r.created_at,
    user: {
      id: r.user_id,
      full_name: r.profiles?.full_name,
      avatar_url: r.profiles?.avatar_url,
      headline: r.profiles?.headline,
    },
  }));
  return { data: mapped, error: null };
}

export async function acceptGroupInvitation(groupId) {
  try {
    const data = await acceptGroupInvite(groupId);
    return { data, error: null };
  } catch (error) {
    return { data: null, error };
  }
}

export async function rejectGroupInvitation(groupId) {
  try {
    const data = await rejectGroupInvite(groupId);
    return { data, error: null };
  } catch (error) {
    return { data: null, error };
  }
}

// Legacy group helpers still defined in utils/supabase.js; exposed here so
// GroupDetail can import all group API from a single module.
export {
  fetchGroupPosts,
  createGroupPost,
  deleteGroupPost,
  updateGroupPost,
  removeGroupMember,
  updateGroupDetails,
  uploadPostImage,
} from '../utils/supabase';
