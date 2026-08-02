import { supabase } from './supabase';
import logger from './logger';

/**
 * Email Service for Forgecircle
 * All email notifications are handled through this service
 */

// ─── Roleplay notification guard (P1) ───────────────────────────────────
// While a platform_owner is roleplaying as a test persona, block outbound
// emails to any address that isn't a test persona address.
// This prevents real emails from firing to real recipients during QA.
//
// The test persona domain is configurable via env var. Defaults to
// @forgecircle.in (the remaining test account domain after the
// @forgecircle.dev accounts were deleted on 2026-07-13).

const TEST_PERSONA_DOMAINS = (process.env.REACT_APP_TEST_PERSONA_DOMAINS || '@forgecircle.in')
  .split(',')
  .map((d) => d.trim().toLowerCase());

/**
 * Check if an email address is a test persona address.
 * @param {string} email
 * @returns {boolean}
 */
const isTestPersonaEmail = (email) => {
  if (!email || typeof email !== 'string') return false;
  const lower = email.toLowerCase();
  return TEST_PERSONA_DOMAINS.some((domain) => lower.endsWith(domain));
};

/**
 * Check if the current session is a roleplay session by looking for
 * the roleplay banner state. Since emailService runs outside React,
 * we check via a module-level flag set by RoleplayContext.
 */
let _roleplayActive = false;

export const setRoleplayActive = (active) => {
  _roleplayActive = active;
  if (active) {
    logger.info(`[EmailService] Roleplay active — outbound emails restricted to test domains: ${TEST_PERSONA_DOMAINS.join(', ')}`);
  }
};

/**
 * Filter recipient list to only test persona addresses during roleplay.
 * Returns { filtered: string[], blocked: string[] }.
 */
const filterRecipientsForRoleplay = (recipients) => {
  const toArray = Array.isArray(recipients) ? recipients : [recipients];
  if (!_roleplayActive) {
    return { filtered: toArray, blocked: [] };
  }
  const filtered = toArray.filter(isTestPersonaEmail);
  const blocked = toArray.filter((e) => !isTestPersonaEmail(e));
  if (blocked.length > 0) {
    logger.warn(`[EmailService] Blocked ${blocked.length} non-test recipient(s) during roleplay:`, blocked);
  }
  return { filtered, blocked };
};

/**
 * Send a templated email
 * @param {string} templateKey - The template key from email_templates table
 * @param {string|string[]} to - Recipient email(s)
 * @param {Object} variables - Template variables to replace {{variable_name}}
 * @returns {Promise<{data: any, error: any}>}
 */
export const sendTemplatedEmail = async (templateKey, to, variables = {}) => {
  try {
    // Roleplay guard: block non-test recipients during roleplay
    const { filtered, blocked } = filterRecipientsForRoleplay(to);
    if (filtered.length === 0) {
      logger.info('[EmailService] All recipients blocked during roleplay — skipping send');
      return { data: null, error: null, blocked: blocked.length };
    }

    const { data, error } = await supabase.functions.invoke('send-templated-email', {
      body: {
        template_key: templateKey,
        to: filtered.length === 1 ? filtered[0] : filtered,
        variables
      }
    });

    if (error) throw error;
    return { data, error: null };
  } catch (err) {
    logger.error('Email send failed:', err);
    return { data: null, error: err.message };
  }
};

/**
 * Broadcast event to all users (admin only)
 * @param {string} eventId - Event ID
 * @param {boolean} testMode - If true, only sends to first 5 users
 * @returns {Promise<{data: any, error: any}>}
 */
export const broadcastEventEmail = async (eventId, testMode = false) => {
  try {
    const { data, error } = await supabase.functions.invoke('send-event-broadcast', {
      body: {
        event_id: eventId,
        test_mode: testMode
      }
    });

    if (error) throw error;
    return { data, error: null };
  } catch (err) {
    logger.error('Event broadcast failed:', err);
    return { data: null, error: err.message };
  }
};

/**
 * Send group invitation email
 * @param {string} groupId - Group ID
 * @param {string} inviteeEmail - Email of person being invited
 * @param {string} groupName - Name of the group
 */
export const sendGroupInviteEmail = async (groupId, inviteeEmail, groupName) => {
  return sendTemplatedEmail('group_invite', inviteeEmail, {
    group_name: groupName,
    group_id: groupId
  });
};

/**
 * Send job notification to employer (automatic via DB trigger, but can be manual)
 * @param {string} jobId - Job ID
 * @param {string} applicationId - Application ID
 * @param {string} applicantId - Applicant user ID
 */
export const sendJobApplicationEmail = async (jobId, applicationId, applicantId) => {
  try {
    const { data, error } = await supabase.functions.invoke('send-job-notification', {
      body: {
        job_id: jobId,
        application_id: applicationId,
        applicant_id: applicantId
      }
    });

    if (error) throw error;
    return { data, error: null };
  } catch (err) {
    logger.error('Job notification failed:', err);
    return { data: null, error: err.message };
  }
};

/**
 * Send mentorship request notification
 * @param {string} mentorId - Mentor user ID
 * @param {string} menteeId - Mentee user ID
 * @param {string} type - 'request' or 'accepted' or 'rejected'
 */
export const sendMentorshipNotification = async (mentorId, menteeId, type = 'request') => {
  try {
    const { data, error } = await supabase.functions.invoke('send-mentorship-notification', {
      body: {
        mentor_id: mentorId,
        mentee_id: menteeId,
        type
      }
    });

    if (error) throw error;
    return { data, error: null };
  } catch (err) {
    logger.error('Mentorship notification failed:', err);
    return { data: null, error: err.message };
  }
};

// ============================================================================
// AUTH NOTIFICATIONS
// ============================================================================

/**
 * Send welcome email after account verification
 * @param {Object} user - User object with email, first_name
 */
export const sendWelcomeEmail = async (user) => {
  try {
    const result = await sendTemplatedEmail('welcome_email', user.email, {
      first_name: user.first_name || user.name || 'there',
      dashboard_url: `${window.location.origin}/dashboard`,
      login_url: `${window.location.origin}/login`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Welcome email failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Send account approved notification
 * @param {Object} user - User object
 */
export const sendAccountApprovedEmail = async (user) => {
  try {
    const result = await sendTemplatedEmail('account_approved', user.email, {
      first_name: user.first_name || user.name,
      dashboard_url: `${window.location.origin}/dashboard`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Account approved email failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Send account rejected notification
 * @param {Object} user - User object
 * @param {string} reason - Rejection reason
 */
export const sendAccountRejectedEmail = async (user, reason) => {
  try {
    const result = await sendTemplatedEmail('account_rejected', user.email, {
      first_name: user.first_name || user.name,
      rejection_reason: reason || 'Your application did not meet our requirements.',
      support_url: `${window.location.origin}/contact`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Account rejected email failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Send admin invite email
 * @param {Object} inviteData - { email, first_name, role, invite_token }
 */
export const sendAdminInviteEmail = async (inviteData) => {
  try {
    const result = await sendTemplatedEmail('admin_invite', inviteData.email, {
      first_name: inviteData.first_name,
      role: inviteData.role,
      invite_link: `${window.location.origin}/accept-invite?token=${inviteData.invite_token}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Admin invite email failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// JOBS NOTIFICATIONS
// ============================================================================

/**
 * Confirm job posting to employer
 * @param {Object} data - Job data
 */
export const confirmJobPosted = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_posted_confirmation', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      job_location: data.location,
      posted_at: new Date(data.posted_at).toLocaleString(),
      job_url: `${window.location.origin}/jobs/${data.job_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Job posted confirmation failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// EVENTS NOTIFICATIONS
// ============================================================================

/**
 * Notify organizer event was approved
 * @param {Object} data - Event data
 */
export const notifyEventApproved = async (data) => {
  try {
    const result = await sendTemplatedEmail('events_approved', data.organizer_email, {
      organizer_name: data.organizer_name,
      event_title: data.event_title,
      event_date: data.event_date,
      event_time: data.event_time,
      event_location: data.event_location,
      event_url: `${window.location.origin}/events/${data.event_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Event approved notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify organizer event was rejected
 * @param {Object} data - Event data with rejection reason
 */
export const notifyEventRejected = async (data) => {
  try {
    const result = await sendTemplatedEmail('events_rejected', data.organizer_email, {
      organizer_name: data.organizer_name,
      event_title: data.event_title,
      rejection_reason: data.rejection_reason,
      edit_url: `${window.location.origin}/events/${data.event_id}/edit`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Event rejected notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Confirm RSVP/registration to attendee
 * @param {Object} data - RSVP data
 */
export const confirmEventRsvp = async (data) => {
  try {
    const result = await sendTemplatedEmail('events_rsvp_confirmation', data.attendee_email, {
      attendee_name: data.attendee_name,
      event_title: data.event_title,
      event_date: data.event_date,
      event_time: data.event_time,
      event_location: data.event_location,
      organizer_name: data.organizer_name,
      event_url: `${window.location.origin}/events/${data.event_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('RSVP confirmation failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// EVENT FEEDBACK NOTIFICATION
// ============================================================================

/**
 * Notify event organizer when feedback is submitted
 * @param {Object} data - Feedback notification data
 */
export const notifyEventFeedbackSubmitted = async (data) => {
  try {
    const result = await sendTemplatedEmail('event_feedback_submitted', data.organizer_email, {
      organizer_name: data.organizer_name,
      attendee_name: data.attendee_name,
      event_title: data.event_title,
      event_date: data.event_date,
      feedback_url: `${window.location.origin}/events/${data.event_id}/feedback`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Event feedback notification failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// LEGACY COMPATIBILITY EXPORTS
// Keep old function names for backward compatibility
// ============================================================================

export { sendGroupInviteEmail as sendGroupInvite };
export { sendMentorshipNotification as sendMentorshipEmail };
export { broadcastEventEmail as broadcastEvent };
export { sendJobApplicationEmail as notifyJobApplication };

