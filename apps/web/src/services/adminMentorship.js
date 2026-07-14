import { supabase } from '../utils/supabase';

/**
 * Admin service for managing mentorship statuses via backend RPCs.
 * Never use direct .update() calls for mentee_status or mentor_status.
 */

export async function adminUpdateMenteeStatus(userId, status) {
  const { error } = await supabase.rpc('admin_update_mentee_status', {
    p_user_id: userId,
    p_status: status,
  });
  if (error) throw error;
}

export async function adminUpdateMentorStatus(userId, status, reason) {
  const { error } = await supabase.rpc('admin_update_mentor_status', {
    p_user_id: userId,
    p_status: status,
    p_reason: reason ?? null,
  });
  if (error) throw error;
}

/**
 * Bulk update mentor status for multiple users.
 * Returns per-row results so the UI can show partial failures.
 * RPC: admin_update_mentor_status_bulk(p_user_ids uuid[], p_status text, p_reason text)
 */
export async function adminUpdateMentorStatusBulk(userIds, status, reason) {
  const { data, error } = await supabase.rpc('admin_update_mentor_status_bulk', {
    p_user_ids: userIds,
    p_status: status,
    p_reason: reason ?? null,
  });
  if (error) throw error;
  return data || [];
}

/**
 * P3 fix: Notify mentor of approval or rejection.
 * Fire-and-forget — must not crash the parent workflow.
 * @param {{ mentorUserId: string, decision: string, reason?: string }} params
 * @returns {Promise<{ error: any | null }>}
 */
export async function notifyMentorApprovalDecision({ mentorUserId, decision, reason }) {
  try {
    const isApproved = decision === 'approved';
    const { error } = await supabase.from('notifications').insert({
      recipient_id: mentorUserId,
      type: isApproved ? 'mentor_approved' : 'mentor_rejected',
      title: isApproved ? 'Mentor Profile Approved' : 'Mentor Profile Rejected',
      message: isApproved
        ? 'Your mentor profile has been approved. You can now accept mentorship requests from students and alumni.'
        : `Your mentor profile was not approved.${reason ? ` Reason: ${reason}` : ''} You can update your profile and reapply.`,
      metadata: { decision, reason: reason || null, entity_type: 'mentorship' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}
