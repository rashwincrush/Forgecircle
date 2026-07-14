import { supabase, ensureValidSession, guardEmployers } from '../utils/supabase';
import { sanitizeText } from '../utils/sanitize';
import { withRetry } from '../utils/withRetry';
import logger from '../utils/logger';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';
import { withErrorHandler } from './apiHelpers';

// Create (pending) via SECURITY DEFINER RPC
export const createGroup = withErrorHandler(async ({ name, description = '', isPrivate = false, tags = [], category = null }) => {
  await guardEmployers();
  await ensureValidSession();

  // Client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary)
  const { data: userData } = await supabase.auth.getUser();
  const rl = checkRateLimit(rateLimitKey('group:create', userData?.user?.id), 5, 60000); // 5 groups per minute
  if (!rl.allowed) {
    throw new Error(`Rate limit exceeded. Try again in ${Math.ceil(rl.retryAfterMs / 1000)} seconds.`);
  }

  const { data, error } = await withRetry(
    () => supabase.rpc('create_group_and_add_admin', {
      group_name: name.trim(),
      group_description: (description || '').trim(),
      group_is_private: !!isPrivate,
      group_tags: Array.isArray(tags) ? tags :
        (tags || '').split(',').map(t => t.trim()).filter(Boolean)
    }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[createGroup] retrying...', err?.message) }
  );
  if (error) throw error;

  // Update category if provided (RPC doesn't accept it yet)
  if (category && data) {
    await supabase.from('groups').update({ category }).eq('id', data);
  }

  return data; // group_id
});

// Load groups visible to the current user (RLS will filter)
export const fetchGroups = withErrorHandler(async () => {
  const { data, error } = await supabase
    .from('groups')
    .select('id,name,description,is_private,is_admin_only_posts,is_archived,is_approved,approval_status,created_by,group_avatar_url,tags,created_at')
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data;
});

// Role-aware listing via secure RPC (preferred for new code)
export async function fetchGroupsRpc() {
  const { data, error } = await withRetry(
    () => supabase.rpc('list_groups_for_current_user'),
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
    () => supabase.rpc('list_groups_for_current_user_paged', {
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
    supabase.from('groups').select('*').eq('id', groupId).single(),
    userId
      ? supabase.from('group_members').select('role,status', { head: false }).eq('group_id', groupId).eq('user_id', userId).maybeSingle()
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
	const { error } = await supabase.rpc('set_group_admin_only_posts', {
		p_group_id: groupId,
		p_on: !!on,
	});
	if (error) throw error;
}

// Archive/unarchive (site admin OR group admin)
export async function setArchived(groupId, on) {
  await guardEmployers();
  const { error } = await supabase.rpc('archive_group', { p_group_id: groupId });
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

  const { error } = await supabase.from('group_posts').insert({ group_id: groupId, user_id: userId, content: sanitizeText(content), status: 'approved' });
  if (error) throw error;
}
export async function updatePost(postId, content) {
  await guardEmployers();
  const { error } = await supabase.from('group_posts').update({ content: sanitizeText(content) }).eq('id', postId);
  if (error) throw error;
}
export async function deletePost(postId) {
  await guardEmployers();
  const { error } = await supabase.from('group_posts').delete().eq('id', postId);
  if (error) throw error;
}

// Comments: use group_comments (canonical) — table has (post_id, author_id, content, ...)
export async function createComment(postId, _groupId, content, userId) {
  await guardEmployers();
  const { error } = await supabase.from('group_comments').insert({ post_id: postId, author_id: userId, content: sanitizeText(content) });
  if (error) throw error;
}
export async function updateComment(id, content) {
  await guardEmployers();
  const { error } = await supabase.from('group_comments').update({ content: sanitizeText(content) }).eq('id', id);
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
    () => supabase.rpc('join_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[joinGroup] retrying...', err?.message) }
  );
  if (error) throw error;
  return data; // expected to be 'active' or 'pending'
});

// Alias matching the TypeScript helper name
export async function joinGroupRpc(groupId) {
  return joinGroup(groupId);
}

export async function inviteMemberByEmail(groupId, email) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('invite_member_by_email', { p_group_id: groupId, p_email: String(email || '').toLowerCase() }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[inviteMemberByEmail] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function listPendingMembers(groupId) {
  const { data, error } = await withRetry(
    () => supabase.rpc('list_pending_members', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[listPendingMembers] retrying...', err?.message) }
  );
  if (error) throw error;
  return data || [];
}

export async function approveGroupMember(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('approve_group_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[approveGroupMember] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function rejectGroupMember(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('reject_group_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupMember] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function setMemberRoleRpc(groupId, userId, role) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('set_member_role', { p_group_id: groupId, p_user_id: userId, p_role: role }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[setMemberRoleRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function removeMemberRpc(groupId, userId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('remove_member', { p_group_id: groupId, p_user_id: userId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[removeMemberRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function leaveGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('leave_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[leaveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

// Lifecycle RPC helpers matching TS API
export async function approveGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('approve_group', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[approveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function rejectGroupRpc(groupId, reason) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('reject_group', {
      p_group_id: groupId,
      p_reason: reason || null,
    }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function archiveGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('archive_group', { p_group_id: groupId, p_archived: true }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[archiveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

export async function unarchiveGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await withRetry(
    () => supabase.rpc('archive_group', { p_group_id: groupId, p_archived: false }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[unarchiveGroupRpc] retrying...', err?.message) }
  );
  if (error) throw error;
}

// ── Emoji Reactions ──

export async function saveReaction(postId, reaction) {
  await guardEmployers();
  const { error } = await supabase
    .from('group_post_reactions')
    .insert({ post_id: postId, reaction });
  if (error) throw error;
}

export async function deleteReaction(postId, reaction) {
  await guardEmployers();
  const { error } = await supabase
    .from('group_post_reactions')
    .delete()
    .eq('post_id', postId)
    .eq('reaction', reaction);
  if (error) throw error;
}

export async function fetchReactions(postIds) {
  if (!postIds?.length) return [];
  const { data, error } = await supabase
    .from('group_post_reactions')
    .select('post_id, reaction, user_id')
    .in('post_id', postIds);
  if (error) throw error;
  return data || [];
}

export async function setAlumniOnly(groupId, alumniOnly) {
	await guardEmployers();
	const { error } = await withRetry(
		() => supabase.rpc('set_group_alumni_only', {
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
		() => supabase.rpc('update_group_avatar', {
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
		() => supabase.rpc('cancel_group_join_request', { p_group_id: groupId }),
		{ maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[withdrawJoinRequest] retrying...', err?.message) }
	);
	if (error) throw error;
}

// Accept a pending group invite or join request for the current user.
export async function acceptGroupInvite(groupId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.rpc('accept_group_invite', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[acceptGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Reject/decline a pending group invite for the current user.
export async function rejectGroupInvite(groupId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.rpc('reject_group_invite', { p_group_id: groupId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[rejectGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Cancel a group invite (by inviter or group admin).
export async function cancelGroupInvite(inviteId) {
  await guardEmployers();
  const { data, error } = await withRetry(
    () => supabase.rpc('cancel_group_invite', { p_invite_id: inviteId }),
    { maxRetries: 3, delayMs: 800, onRetry: (err) => logger.warn('[cancelGroupInvite] retrying...', err?.message) }
  );
  if (error) throw error;
  return data;
}

// Delete a group permanently (super_admin only).
export async function deleteGroupRpc(groupId) {
  await guardEmployers();
  const { error } = await supabase.rpc('delete_group_secure', { p_group_id: groupId });
  if (error) throw error;
}

/**
 * P3 fix: Notify group creator when their group is approved or rejected.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {{ creatorId: string, groupName: string, approved: boolean, reason?: string }} params
 * @returns {Promise<{ error: any | null }>}
 */
export async function notifyGroupCreatorDecision({ creatorId, groupName, approved, reason }) {
  try {
    const { error } = await supabase.from('notifications').insert({
      recipient_id: creatorId,
      type: approved ? 'group_approved' : 'group_rejected',
      title: approved ? 'Group Approved' : 'Group Rejected',
      message: approved
        ? `Your group "${groupName}" has been approved and is now visible to members.`
        : `Your group "${groupName}" was not approved.${reason ? ` Reason: ${reason}` : ''}`,
      metadata: { group_name: groupName, approved, reason: reason || null, entity_type: 'group' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}
