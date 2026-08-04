import { supabase } from '../utils/supabase';
import { applyPendingFilters } from '../utils/pendingFilters';

const JOBS_SELECT = '*, profiles:user_id(first_name, last_name, full_name), sharer:profiles!jobs_shared_by_profile_id_fkey(id, first_name, last_name, full_name)';
const EVENTS_SELECT = '*, profiles:user_id(first_name, last_name, full_name)';
const GROUPS_SELECT = '*, profiles!groups_created_by_fkey(first_name, last_name, full_name)';
const GROUPS_EMAIL_SELECT = '*, profiles!groups_created_by_fkey(first_name, last_name, email)';
const OTHER_SELECT = '*, profiles:creator_id(first_name, last_name, full_name)';

function applyStatusFilter(q, statusFilter, config) {
  if (statusFilter === 'pending') {
    if (config.table === 'events') return q.eq('approval_status', 'pending');
    if (config.table === 'content_approvals') return q.eq('status', 'pending');
    return applyPendingFilters(q);
  }
  if (statusFilter === 'approved') {
    if (config.table === 'events') return q.eq('approval_status', 'approved');
    if (config.table === 'content_approvals') return q.eq('status', 'approved');
    return q.eq('is_approved', true);
  }
  if (statusFilter === 'rejected') {
    if (config.table === 'events') return q.eq('approval_status', 'rejected');
    if (config.table === 'content_approvals') return q.eq('status', 'rejected');
    return q.eq('is_rejected', true);
  }
  return q;
}

export async function getAdminJobs(statusFilter, limit = 50) {
  let q = supabase.from('jobs').select(JOBS_SELECT);
  q = applyStatusFilter(q, statusFilter, { table: 'jobs' });
  const { data, error } = await q.order('created_at', { ascending: false }).limit(limit);
  if (error) throw error;
  return data || [];
}

export async function getAdminEvents(statusFilter, limit = 50) {
  let q = supabase.from('events').select(EVENTS_SELECT);
  q = applyStatusFilter(q, statusFilter, { table: 'events' });
  const { data, error } = await q.order('created_at', { ascending: false }).limit(limit);
  if (error) throw error;
  return data || [];
}

export async function getAdminGroups(statusFilter, limit = 50, offset = 0, includeEmail = false) {
  let q = supabase.schema('public').from('groups').select(includeEmail ? GROUPS_EMAIL_SELECT : GROUPS_SELECT);
  q = applyStatusFilter(q, statusFilter, { table: 'groups' });
  if (statusFilter === 'pending') q = q.eq('is_archived', false);
  const { data, error, count } = await q
    .order('created_at', { ascending: false })
    .range(offset, offset + limit - 1)
    .select('*', { count: 'exact', head: false });
  if (error) throw error;
  return { data: data || [], count };
}

export async function getAdminOtherContent(statusFilter, limit = 50) {
  let q = supabase.from('content_approvals').select(OTHER_SELECT);
  q = applyStatusFilter(q, statusFilter, { table: 'content_approvals' });
  const { data, error } = await q.order('created_at', { ascending: false }).limit(limit);
  if (error) throw error;
  return data || [];
}

export async function approveAdminContentItem(item, reviewerId) {
  const { id, content_type } = item;
  if (content_type === 'job') {
    const { error } = await supabase.rpc('admin_set_job_approval', {
      p_job_id: id,
      p_approved: true,
      p_rejected: false,
      p_reason: null,
    });
    if (error) throw error;
  } else if (content_type === 'group') {
    const { error } = await supabase.schema('public').rpc('admin_review_group', {
      p_group_id: id,
      p_action: 'approve',
    });
    if (error) throw error;
  } else if (content_type === 'event') {
    const { error } = await supabase.rpc('admin_approve_event', { p_event_id: id });
    if (error) throw error;
  } else {
    const { error } = await supabase.from('content_approvals')
      .update({
        status: 'approved',
        reviewer_id: reviewerId,
        reviewed_at: new Date().toISOString(),
      })
      .eq('id', id);
    if (error) throw error;
    // P1 fix: Log to admin_actions audit trail
    await supabase.rpc('log_admin_action', {
      p_action_type: 'approve_content',
      p_target_type: 'content',
      p_target_id: id,
      p_description: 'Admin approved content item',
      p_metadata: { content_type: item.content_type, title: item.title || item.name || 'Untitled' },
    }).then(() => {}).catch(() => {}); // fire-and-forget — don't block on audit log failure
  }
}

export async function rejectAdminContentItem(item, reviewerId, reason) {
  const { id, content_type } = item;
  if (content_type === 'job') {
    const { error } = await supabase.rpc('admin_set_job_approval', {
      p_job_id: id,
      p_approved: false,
      p_rejected: true,
      p_reason: reason || null,
    });
    if (error) throw error;
  } else if (content_type === 'group') {
    const { error } = await supabase.schema('public').rpc('admin_review_group', {
      p_group_id: id,
      p_action: 'reject',
      p_reason: reason || null,
    });
    if (error) throw error;
  } else if (content_type === 'event') {
    const { error } = await supabase.rpc('admin_reject_event', {
      p_event_id: id,
      p_reason: reason || null,
    });
    if (error) throw error;
  } else {
    const { error } = await supabase.from('content_approvals')
      .update({
        status: 'rejected',
        reviewer_id: reviewerId,
        reviewed_at: new Date().toISOString(),
        rejection_reason: reason || null,
      })
      .eq('id', id);
    if (error) throw error;
    // P1 fix: Log to admin_actions audit trail
    await supabase.rpc('log_admin_action', {
      p_action_type: 'reject_content',
      p_target_type: 'content',
      p_target_id: id,
      p_description: 'Admin rejected content item',
      p_metadata: { content_type: item.content_type, title: item.title || item.name || 'Untitled', reason: reason || null },
    }).then(() => {}).catch(() => {}); // fire-and-forget
  }
}

export async function deleteAdminContentItem(item) {
  const { id, content_type } = item;
  if (content_type === 'job') {
    const { error } = await supabase.rpc('admin_delete_job', { p_job_id: id });
    if (error) throw error;
  } else if (content_type === 'event') {
    const { error } = await supabase.rpc('delete_event_safe', { p_event_id: id });
    if (error) throw error;
  } else if (content_type === 'group') {
    // Handled by caller via deleteGroupRpc
    throw new Error('Use deleteGroupRpc for groups');
  } else {
    const { error } = await supabase.from('content_approvals').delete().eq('id', id);
    if (error) throw error;
    // P1 fix: Log to admin_actions audit trail
    await supabase.rpc('log_admin_action', {
      p_action_type: 'delete_content',
      p_target_type: 'content',
      p_target_id: id,
      p_description: 'Admin deleted content item',
      p_metadata: { content_type: item.content_type, title: item.title || item.name || 'Untitled' },
    }).then(() => {}).catch(() => {}); // fire-and-forget
  }
}
