// frontend/src/api/mentorshipApi.js
// Runtime JS wrapper around canonical mentorship RPCs.
// JS components should import from this module.
import { supabase } from '../utils/supabase';

export async function createMentorshipRequest(mentorId, message, goals) {
  const { error } = await supabase.rpc('mentorship_request_create', {
    p_mentor_id: mentorId,
    p_message: message ?? null,
    p_goals: goals ?? null,
  });
  if (error) throw error;
}

// End all active mentorship relationships between the current user and another user.
// RPC: mentorship_end_all_between(p_other_user_id uuid, p_reason text)
export async function endAllMentorshipsWithUser(otherUserId, reason) {
  const { error } = await supabase.rpc('mentorship_end_all_between', {
    p_other_user_id: otherUserId,
    p_reason: reason ?? null,
  });
  if (error) throw error;
}

// End all mentorships with a user AND disconnect from them at the connections layer.
// RPC: mentorship_full_disconnect(p_other_user_id uuid, p_reason text)
export async function fullDisconnectFromUser(otherUserId, reason) {
  const { error } = await supabase.rpc('mentorship_full_disconnect', {
    p_other_user_id: otherUserId,
    p_reason: reason ?? null,
  });
  if (error) throw error;
}

export async function cancelMentorshipRequest(requestId) {
  const { error } = await supabase.rpc('mentorship_request_cancel', {
    p_request_id: requestId,
  });
  if (error) throw error;
}

export async function respondToMentorshipRequest(requestId, status, reason) {
  const { data, error } = await supabase.rpc('mentorship_request_respond_v2', {
    p_request_id: requestId,
    p_action: status,
    p_reason: reason ?? null,
  });
  if (error) throw error;

  const relationshipId =
    (data && data.relationship_id) ||
    (typeof data === 'string' ? data : null) ||
    null;

  return { relationshipId };
}

export async function endMentorshipRelationship(relationshipId, reason) {
  const { error } = await supabase.rpc('mentorship_relationship_end', {
    p_relationship_id: relationshipId,
    p_reason: reason ?? null,
  });
  if (error) throw error;
}

export async function openMentorshipChat(relationshipId) {
  const { data, error } = await supabase.rpc('mentorship_open_chat', {
    p_relationship_id: relationshipId,
  });
  if (error) throw error;

  // The RPC may return the thread identifier in different shapes depending
  // on how it is implemented (plain text, object, or array of objects).
  // Normalize the value here so callers always get a usable ID.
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
  const { error } = await supabase.rpc('user_block', {
    p_other_user_id: otherUserId,
    p_reason: reason ?? null,
  });
  if (error) throw error;
}

// Schedule a video session for a mentorship request
// RPC: schedule_mentorship_video_session(p_mentorship_request_id, p_scheduled_start_time, p_scheduled_end_time, p_timezone, p_meeting_url, p_session_notes, p_duration_minutes)
export async function scheduleMentorshipSession(requestId, startTime, endTime, timezone = 'Asia/Kolkata', meetingUrl = null, sessionNotes = null, durationMinutes = 30) {
  const { data, error } = await supabase.rpc('schedule_mentorship_video_session', {
    p_mentorship_request_id: requestId,
    p_scheduled_start_time: startTime,
    p_scheduled_end_time: endTime,
    p_timezone: timezone,
    p_meeting_url: meetingUrl,
    p_session_notes: sessionNotes,
    p_duration_minutes: durationMinutes,
  });
  if (error) throw error;
  return data;
}

// Cancel a scheduled mentorship video session
// RPC: cancel_mentorship_session(p_request_id uuid, p_reason text)
export async function cancelMentorshipSession(requestId, reason) {
  const { data, error } = await supabase.rpc('cancel_mentorship_session', {
    p_request_id: requestId,
    p_reason: reason,
  });
  if (error) throw error;
  return data;
}

// Update the meeting link for a mentorship session
// RPC: update_mentorship_meeting_link(p_mentorship_request_id, p_meeting_url, p_session_notes)
export async function updateMeetingLink(requestId, meetingUrl, sessionNotes = null) {
  const { data, error } = await supabase.rpc('update_mentorship_meeting_link', {
    p_mentorship_request_id: requestId,
    p_meeting_url: meetingUrl,
    p_session_notes: sessionNotes,
  });
  if (error) throw error;
  return data;
}

// Check for scheduling conflicts for a user
export async function checkSchedulingConflicts(userId, startTime, endTime) {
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
