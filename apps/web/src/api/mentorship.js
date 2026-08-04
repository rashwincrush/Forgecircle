import { supabase } from '../utils/supabase';
import { API_VERSION } from '../config/apiVersion';

export async function getSessionHistoryByRequestId(requestId) {
  const { data, error } = await supabase
    .from('sessions_history')
    .select('id, mentorship_request_id, session_date, duration_minutes, notes, status, created_at')
    .eq('mentorship_request_id', requestId)
    .order('session_date', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getMentorshipSessionHistory(relationshipId, otherUserId) {
  // Try canonical RPC first
  try {
    const { data, error } = await supabase.rpc('get_mentorship_session_history', {
      p_relationship_id: relationshipId,
    });
    if (error) throw error;
    if (data) return data;
  } catch (e) {
    // Fallback to legacy table
  }

  const { data, error } = await supabase
    .from('sessions_history')
    .select('id, mentorship_request_id, session_date, duration_minutes, notes, status, created_at')
    .or(`mentorship_request_id.eq.${relationshipId},mentor_id.eq.${otherUserId}`)
    .order('session_date', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getMentorshipProgress(relationshipId) {
  const { data, error } = await supabase.rpc('get_mentorship_progress', {
    p_relationship_id: relationshipId,
  });
  if (error) throw error;
  return data;
}

export async function toggleGoalAchieved(relationshipId, goalId) {
  const { data, error } = await supabase.rpc('toggle_goal_achieved', {
    p_relationship_id: relationshipId,
    p_goal_id: goalId,
  });
  if (error) throw error;
  return data;
}

export async function updateMentorshipGoals(relationshipId, goals) {
  const { data, error } = await supabase.rpc('update_mentorship_goals', {
    p_relationship_id: relationshipId,
    p_goals: goals,
  });
  if (error) throw error;
  return data;
}

export async function getMenteeProfile(userId) {
  const { data, error } = await supabase
    .from('mentee_profiles')
    .select('id, user_id, goals, experience, preferred_mentor_domains, status, created_at, updated_at')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function upsertMenteeProfile(profileData) {
  const { error } = await supabase
    .from('mentee_profiles')
    .upsert(profileData, { onConflict: 'user_id' });
  if (error) throw error;
}

export async function submitMentorshipFeedback(relationshipId, feedback) {
  const { data, error } = await supabase.rpc('submit_mentorship_feedback', {
    p_relationship_id: relationshipId,
    p_feedback: feedback.trim(),
  });
  if (error) throw error;
  return data;
}

export async function createSessionHistoryFromRequest(mentorshipRequestId, sessionStatus = 'completed') {
  const { data, error } = await supabase.rpc('create_session_history_from_request', {
    p_mentorship_request_id: mentorshipRequestId,
    p_session_status: sessionStatus,
  });
  if (error) throw error;
  return data;
}

export async function updateSessionFeedback(sessionHistoryId, feedback, isMentor) {
  const { error } = await supabase.rpc('update_session_feedback', {
    p_session_history_id: sessionHistoryId,
    p_mentor_feedback: isMentor ? feedback.mentorFeedback : null,
    p_mentor_rating: isMentor ? feedback.mentorRating : null,
    p_mentor_feedback_topics: isMentor ? feedback.mentorTopics.split(',').map(t => t.trim()).filter(Boolean) : null,
    p_mentee_feedback: !isMentor ? feedback.menteeFeedback : null,
    p_mentee_rating: !isMentor ? feedback.menteeRating : null,
    p_mentee_feedback_topics: !isMentor ? feedback.menteeTopics.split(',').map(t => t.trim()).filter(Boolean) : null,
  });
  if (error) throw error;
}

export async function getPendingMentorshipRequest(mentorId, menteeId) {
  const { data, error } = await supabase
    .from('mentorship_requests')
    .select('id, status')
    .eq('mentor_id', mentorId)
    .eq('mentee_id', menteeId)
    .eq('status', 'pending')
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getMentorByUserId(userId) {
  const { data, error } = await supabase
    .from('mentors')
    .select('id, user_id, expertise, bio, availability, is_active, created_at')
    .eq('user_id', userId)
    .maybeSingle();
  if (error && error.code !== 'PGRST116') throw error;
  return data;
}

export async function getMentorById(id) {
  const { data, error } = await supabase
    .from('mentors')
    .select('id, user_id, expertise, bio, availability, is_active, created_at')
    .eq('id', id)
    .maybeSingle();
  if (error && error.code !== 'PGRST116') throw error;
  return data;
}

export async function getMentorshipRequestByMentorAndMentee(mentorId, menteeId) {
  const { data, error } = await supabase
    .from('mentorship_requests')
    .select('id, mentor_id, mentee_id, status, message, created_at, updated_at')
    .eq('mentor_id', mentorId)
    .eq('mentee_id', menteeId)
    .in('status', ['pending', 'accepted'])
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error && error.code !== 'PGRST116') throw error;
  return data;
}

export async function findMentorMatch(userId) {
  const { data, error } = await supabase.functions.invoke('find-mentor-match', {
    body: { userId },
    headers: { 'x-api-version': API_VERSION },
  });
  if (error) throw error;
  return data;
}

export async function getMentorsForCurrentMentee({ limit = 50, offset = 0 } = {}) {
  const { data, error } = await supabase.rpc('get_mentors_for_current_mentee', {
    p_limit: limit,
    p_offset: offset,
  });
  if (error) throw error;
  return data || [];
}

export async function getMentorshipSessionHistoryForRelationship(relationshipId) {
  try {
    const { data, error } = await supabase.rpc('get_mentorship_session_history', {
      p_relationship_id: relationshipId,
    });
    if (error) throw error;
    if (data) return data;
  } catch (e) {
    // Fallback to legacy table below
  }

  const { data, error } = await supabase
    .from('mentorship_sessions')
    .select('id, mentorship_request_id, scheduled_time, duration_minutes, status, notes, created_at')
    .eq('mentorship_request_id', relationshipId)
    .order('scheduled_time', { ascending: false });
  if (error) throw error;

  return (data || []).map((s) => ({
    session_id: s.id,
    scheduled_at: s.scheduled_time,
    started_at: s.start_time,
    ended_at: s.end_time,
    status: s.status,
    mentor_notes: s.mentor_notes,
    goals: s.goals,
    duration_minutes: s.start_time && s.end_time
      ? Math.round((new Date(s.end_time) - new Date(s.start_time)) / 60000)
      : null,
    rating: null,
    feedback_text: null,
  }));
}

export async function scheduleMentorshipVideoSession({
  mentorshipRequestId,
  scheduledStartTime,
  scheduledEndTime,
  timezone,
  meetingUrl,
  sessionNotes = null,
  durationMinutes,
}) {
  const { data, error } = await supabase.rpc('schedule_mentorship_video_session', {
    p_mentorship_request_id: mentorshipRequestId,
    p_scheduled_start_time: scheduledStartTime,
    p_scheduled_end_time: scheduledEndTime,
    p_timezone: timezone,
    p_meeting_url: meetingUrl,
    p_session_notes: sessionNotes,
    p_duration_minutes: durationMinutes,
  });
  if (error) throw error;
  return data;
}

/**
 * Create a Google Calendar event with Google Meet link via the
 * google-calendar-integration edge function. Requires the user to have
 * a Google OAuth identity linked to their Supabase account.
 *
 * @param {Object} params
 * @param {string} params.mentorshipRequestId - The mentorship request ID
 * @param {string} params.startTime - ISO start time
 * @param {string} params.endTime - ISO end time
 * @param {string} params.timezone - IANA timezone (e.g. 'Asia/Kolkata')
 * @param {string} params.summary - Event title/summary
 * @returns {Promise<{meetLink: string, eventId: string}>}
 */
export async function createGoogleCalendarEvent({
  mentorshipRequestId,
  startTime,
  endTime,
  timezone,
  summary,
}) {
  const { data, error } = await supabase.functions.invoke('google-calendar-integration', {
    body: {
      mentorshipRequestId,
      startTime,
      endTime,
      timezone,
      summary,
    },
  });
  if (error) throw error;
  if (data?.error) throw new Error(data.error);
  return data;
}

// ─── Relationship lookup helpers for the mentorship chat banner ───────────────

export async function getMentorshipRequestById(requestId) {
  if (!requestId) return null;
  const { data, error } = await supabase
    .from('mentorship_requests')
    .select('mentor_id, mentee_id')
    .eq('id', requestId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function findMentorshipRelationshipByMentorMentee(mentorId, menteeId) {
  if (!mentorId || !menteeId) return null;
  const { data, error } = await supabase
    .from('mentorship_relationships')
    .select('id')
    .eq('mentor_id', mentorId)
    .eq('mentee_id', menteeId)
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getMentorshipRelationshipById(relationshipId) {
  if (!relationshipId) return null;
  const { data, error } = await supabase
    .from('mentorship_relationships')
    .select('id, status, mentor_id, mentee_id, start_date, end_date')
    .eq('id', relationshipId)
    .maybeSingle();
  if (error) throw error;
  return data;
}
