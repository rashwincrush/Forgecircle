// frontend/src/api/mentorshipApi.js
// Runtime JS wrapper around canonical mentorship RPCs.
// JS components should import from this module.
//
// Enterprise readiness features:
// - Input validation and sanitization
// - Retry with exponential backoff for network resilience
// - GDPR data export support

import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import { withErrorHandler } from './apiHelpers';

/* ---------- validation helpers ---------- */

const MAX_MESSAGE_LENGTH = 2000;
const MAX_GOALS_LENGTH = 2000;
const MAX_REASON_LENGTH = 500;
function trimToNull(value) {
  if (!value) return null;
  const trimmed = String(value).trim();
  return trimmed.length > 0 ? trimmed : null;
}

function validateUuid(label, value) {
  if (!value || !String(value).trim()) {
    throw new Error(`${label} is required`);
  }
}

function validateLength(label, value, max) {
  if (value && String(value).length > max) {
    throw new Error(`${label} must be ${max} characters or fewer`);
  }
}

/* ---------- retry wrapper ---------- */

async function mentorshipRpc(rpcName, params) {
  return withRetry(
    async () => {
      const { data, error } = await supabase.rpc(rpcName, params);
      if (error) throw error;
      return data;
    },
    { maxRetries: 3, delayMs: 800, timeoutMs: 15000 }
  );
}

/* ---------- exports ---------- */

export const createMentorshipRequest = withErrorHandler(async (mentorId, message, goals) => {
  validateUuid('mentorId', mentorId);
  validateLength('message', message, MAX_MESSAGE_LENGTH);
  validateLength('goals', goals, MAX_GOALS_LENGTH);

  await mentorshipRpc('mentorship_request_create', {
    p_mentor_id: mentorId,
    p_message: trimToNull(message),
    p_goals: trimToNull(goals),
  });
});

// End all active mentorship relationships between the current user and another user.
// RPC: mentorship_end_all_between(p_other_user_id uuid, p_reason text)
export async function endAllMentorshipsWithUser(otherUserId, reason) {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_end_all_between', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

// End all mentorships with a user AND disconnect from them at the connections layer.
// RPC: mentorship_full_disconnect(p_other_user_id uuid, p_reason text)
export async function fullDisconnectFromUser(otherUserId, reason) {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_full_disconnect', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

export const cancelMentorshipRequest = withErrorHandler(async (requestId) => {
  validateUuid('requestId', requestId);

  await mentorshipRpc('mentorship_request_cancel', {
    p_request_id: requestId,
  });
});

export const respondToMentorshipRequest = withErrorHandler(async (requestId, status, reason) => {
  validateUuid('requestId', requestId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  const data = await mentorshipRpc('mentorship_request_respond_v2', {
    p_request_id: requestId,
    p_action: status,
    p_reason: trimToNull(reason),
  });

  const relationshipId =
    (data && data.relationship_id) ||
    (typeof data === 'string' ? data : null) ||
    null;

  return { relationshipId };
});

export async function endMentorshipRelationship(relationshipId, reason) {
  validateUuid('relationshipId', relationshipId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_relationship_end', {
    p_relationship_id: relationshipId,
    p_reason: trimToNull(reason),
  });
}

export async function openMentorshipChat(relationshipId) {
  validateUuid('relationshipId', relationshipId);

  const data = await mentorshipRpc('mentorship_open_chat', {
    p_relationship_id: relationshipId,
  });

  const row = Array.isArray(data) ? data[0] : data;

  const conversationId =
    (typeof row === 'string' ? row : null) ||
    (row && (row.conversation_id || row.thread_id || row.thread || row.id)) ||
    null;

  if (!conversationId) {
    throw new Error('DM thread creation failed – no conversation ID returned.');
  }

  return { conversationId };
}

// Block a user for safety. This will:
// - End all mentorships between the current user and the target
// - Disconnect them at the connections layer
// - Mark the connection as blocked for hard DM/relationship gating.
// RPC: user_block(p_other_user_id uuid, p_reason text)
export async function blockUser(otherUserId, reason) {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('user_block', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

// Schedule a video session for a mentorship request
// RPC: schedule_mentorship_video_session(p_mentorship_request_id, p_scheduled_start_time, p_scheduled_end_time, p_timezone, p_meeting_url, p_session_notes, p_duration_minutes)
export async function scheduleMentorshipSession(requestId, startTime, endTime, timezone = 'Asia/Kolkata', meetingUrl = null, sessionNotes = null, durationMinutes = 30) {
  validateUuid('requestId', requestId);

  const data = await mentorshipRpc('schedule_mentorship_video_session', {
    p_mentorship_request_id: requestId,
    p_scheduled_start_time: startTime,
    p_scheduled_end_time: endTime,
    p_timezone: timezone,
    p_meeting_url: meetingUrl,
    p_session_notes: sessionNotes,
    p_duration_minutes: durationMinutes,
  });
  return data;
}

// Cancel a scheduled mentorship video session
// RPC: cancel_mentorship_session(p_request_id uuid, p_reason text)
export async function cancelMentorshipSession(requestId, reason) {
  validateUuid('requestId', requestId);
  if (!reason || reason.trim().length < 3) {
    throw new Error('Cancellation reason must be at least 3 characters');
  }
  validateLength('reason', reason, MAX_REASON_LENGTH);

  const data = await mentorshipRpc('cancel_mentorship_session', {
    p_request_id: requestId,
    p_reason: reason.trim(),
  });
  return data;
}

// Update the meeting link for a mentorship session
// RPC: update_mentorship_meeting_link(p_mentorship_request_id, p_meeting_url, p_session_notes)
export async function updateMeetingLink(requestId, meetingUrl, sessionNotes = null) {
  validateUuid('requestId', requestId);

  const data = await mentorshipRpc('update_mentorship_meeting_link', {
    p_mentorship_request_id: requestId,
    p_meeting_url: meetingUrl,
    p_session_notes: sessionNotes,
  });
  return data;
}

// Check for scheduling conflicts for a user
export async function checkSchedulingConflicts(userId, startTime, endTime) {
  validateUuid('userId', userId);

  const { data, error } = await supabase
    .from('mentorship_requests')
    .select('id, scheduled_start_time, scheduled_end_time, mentor_id, mentee_id')
    .or(`mentor_id.eq.${userId},mentee_id.eq.${userId}`)
    .eq('status', 'accepted')
    .eq('is_video_session_scheduled', true)
    .gte('scheduled_start_time', startTime)
    .lte('scheduled_end_time', endTime);

  if (error) throw error;
  return data;
}

// GDPR Data Subject Access Request export for mentorship data.
// RPC: mentorship_export_user_data(p_user_id uuid)
export async function exportMentorshipData(userId) {
  const targetId = (userId || '').trim();
  if (targetId) {
    validateUuid('userId', targetId);
  }

  const data = await mentorshipRpc('mentorship_export_user_data', {
    p_user_id: targetId || null,
  });

  if (!data) {
    throw new Error('Export failed – no data returned.');
  }

  return data;
}

// ---------------------------------------------------------------------------
// MEN-02: Mentorship Notifications (wires to notifications table)
// ---------------------------------------------------------------------------

export async function notifyMentorshipRequestCreated(mentorId, menteeName) {
  try {
    const { error } = await supabase.from('notifications').insert({
      recipient_id: mentorId,
      type: 'mentorship_request',
      title: 'New Mentorship Request',
      message: `${menteeName || 'A student'} has requested you as a mentor. Review and respond in your mentorship dashboard.`,
      metadata: { entity_type: 'mentorship' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyMentorshipRequestResponded(menteeId, status, mentorName, reason) {
  try {
    const messages = {
      accepted: `${mentorName || 'Your mentor'} has accepted your mentorship request! You can now start scheduling sessions.`,
      rejected: `${mentorName || 'Your mentor'} was unable to accept your mentorship request${reason ? `: ${reason}` : ''}.`,
    };
    const message = messages[status];
    if (!message) return { error: null };
    const { error } = await supabase.from('notifications').insert({
      recipient_id: menteeId,
      type: status === 'accepted' ? 'mentorship_request_accepted' : 'mentorship_request_rejected',
      title: status === 'accepted' ? 'Mentorship Request Accepted' : 'Mentorship Request Declined',
      message,
      metadata: { entity_type: 'mentorship', status, reason: reason || null },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}
