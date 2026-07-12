import { supabase } from './supabase';
import logger from './logger';

/**
 * Email Service for Forgecircle
 * All email notifications are handled through this service
 */

// ─── Roleplay notification guard (P1) ───────────────────────────────────
// While a super_admin is roleplaying as a test persona, block outbound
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
 * Send a raw email (for custom cases)
 * @param {string|string[]} to - Recipient email(s)
 * @param {string} subject - Email subject
 * @param {string} html - HTML body
 * @returns {Promise<{data: any, error: any}>}
 */
export const sendRawEmail = async (to, subject, html) => {
  try {
    // Roleplay guard: block non-test recipients during roleplay
    const { filtered, blocked } = filterRecipientsForRoleplay(to);
    if (filtered.length === 0) {
      logger.info('[EmailService] All recipients blocked during roleplay — skipping send');
      return { data: null, error: null, blocked: blocked.length };
    }

    const { data, error } = await supabase.functions.invoke('send-resend-email', {
      body: {
        to: filtered.length === 1 ? filtered[0] : filtered,
        subject,
        html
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

/**
 * Get email templates (admin only)
 * @returns {Promise<{data: any[], error: any}>}
 */
export const getEmailTemplates = async () => {
  const { data, error } = await supabase
    .from('email_templates')
    .select('*')
    .order('template_key');

  return { data, error };
};

/**
 * Update email template (admin only)
 * @param {string} templateKey - Template key
 * @param {Object} updates - Fields to update
 */
export const updateEmailTemplate = async (templateKey, updates) => {
  const { data, error } = await supabase
    .from('email_templates')
    .update({ ...updates, updated_at: new Date().toISOString() })
    .eq('template_key', templateKey)
    .select()
    .single();

  return { data, error };
};

/**
 * Get email logs (admin only)
 * @param {number} limit - Number of logs to fetch
 */
export const getEmailLogs = async (limit = 50) => {
  const { data, error } = await supabase
    .from('email_logs')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(limit);

  return { data, error };
};

// ============================================================================
// AUTH NOTIFICATIONS (8 functions)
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
 * Send password changed confirmation
 * @param {Object} user - User object
 * @param {string} changedAt - ISO timestamp
 */
export const sendPasswordChangedEmail = async (user, changedAt = new Date().toISOString()) => {
  try {
    const result = await sendTemplatedEmail('password_changed', user.email, {
      first_name: user.first_name || user.name,
      changed_at: new Date(changedAt).toLocaleString(),
      support_url: `${window.location.origin}/contact`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Password changed email failed:', err);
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
// JOBS NOTIFICATIONS (9 functions)
// ============================================================================

/**
 * Notify employer of new job application
 * @param {Object} data - Application data
 */
export const notifyEmployerNewApplication = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_application_submitted', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      company_name: data.company_name,
      applicant_name: data.applicant_name,
      applicant_email: data.applicant_email,
      applied_at: new Date(data.applied_at).toLocaleString(),
      application_url: `${window.location.origin}/jobs/${data.job_id}/applications/${data.application_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Employer notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Confirm job application to applicant
 * @param {Object} data - Application data
 */
export const confirmJobApplicationToApplicant = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_application_confirmation', data.applicant_email, {
      applicant_name: data.applicant_name,
      job_title: data.job_title,
      company_name: data.company_name,
      job_location: data.job_location,
      applied_at: new Date(data.applied_at).toLocaleString(),
      application_url: `${window.location.origin}/my-applications`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Applicant confirmation failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify applicant of application status change
 * @param {Object} data - Status update data
 */
export const notifyApplicantStatusChange = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_application_status_changed', data.applicant_email, {
      applicant_name: data.applicant_name,
      job_title: data.job_title,
      company_name: data.company_name,
      application_status: data.status,
      status_message: data.message || '',
      application_url: `${window.location.origin}/my-applications`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Status change notification failed:', err);
    return { success: false, error: err.message };
  }
};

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

/**
 * Notify employer job is pending review
 * @param {Object} data - Job data
 */
export const notifyJobPendingReview = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_pending_review', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      job_url: `${window.location.origin}/jobs/${data.job_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Pending review notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Alert admins of new job pending approval
 * @param {Object} data - Job data with admin emails
 */
export const alertAdminsNewJobPending = async (data) => {
  try {
    // Send to all admin emails
    const promises = data.admin_emails.map(email =>
      sendTemplatedEmail('jobs_admin_new_pending', email, {
        job_title: data.job_title,
        company_name: data.company_name,
        employer_name: data.employer_name,
        employer_email: data.employer_email,
        posted_at: new Date(data.posted_at).toLocaleString(),
        admin_url: `${window.location.origin}/admin/jobs?status=pending`
      })
    );
    const results = await Promise.allSettled(promises);
    return { success: true, results };
  } catch (err) {
    logger.error('Admin alert failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify employer job was approved
 * @param {Object} data - Job data
 */
export const notifyJobApproved = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_approved', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      job_url: `${window.location.origin}/jobs/${data.job_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Job approved notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify employer job was rejected
 * @param {Object} data - Job data with rejection reason
 */
export const notifyJobRejected = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_rejected', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      rejection_reason: data.rejection_reason,
      edit_url: `${window.location.origin}/jobs/${data.job_id}/edit`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Job rejected notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify employer job was updated
 * @param {Object} data - Job update data
 */
export const notifyJobUpdated = async (data) => {
  try {
    const result = await sendTemplatedEmail('jobs_updated', data.employer_email, {
      employer_name: data.employer_name,
      job_title: data.job_title,
      changes_summary: data.changes_summary,
      job_url: `${window.location.origin}/jobs/${data.job_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Job updated notification failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// EVENTS NOTIFICATIONS (8 functions)
// ============================================================================

/**
 * Confirm event creation to organizer
 * @param {Object} data - Event data
 */
export const confirmEventCreated = async (data) => {
  try {
    const result = await sendTemplatedEmail('events_created_confirmation', data.organizer_email, {
      organizer_name: data.organizer_name,
      event_title: data.event_title,
      event_date: data.event_date,
      event_time: data.event_time,
      event_location: data.event_location,
      event_url: `${window.location.origin}/events/${data.event_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Event created confirmation failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Alert admins of new event pending approval
 * @param {Object} data - Event data with admin emails
 */
export const alertAdminsNewEventPending = async (data) => {
  try {
    const promises = data.admin_emails.map(email =>
      sendTemplatedEmail('events_admin_new_pending', email, {
        event_title: data.event_title,
        organizer_name: data.organizer_name,
        organizer_email: data.organizer_email,
        event_date: data.event_date,
        event_location: data.event_location,
        submitted_at: new Date(data.submitted_at).toLocaleString(),
        admin_url: `${window.location.origin}/admin/events?status=pending`
      })
    );
    const results = await Promise.allSettled(promises);
    return { success: true, results };
  } catch (err) {
    logger.error('Event admin alert failed:', err);
    return { success: false, error: err.message };
  }
};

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

/**
 * Send event reminder to registered attendees
 * @param {Object} data - Event data with attendee emails
 */
export const sendEventReminder = async (data) => {
  try {
    const promises = data.attendee_emails.map(email =>
      sendTemplatedEmail('events_reminder', email, {
        attendee_name: data.attendee_name,
        event_title: data.event_title,
        event_date: data.event_date,
        event_time: data.event_time,
        event_location: data.event_location,
        organizer_name: data.organizer_name,
        event_url: `${window.location.origin}/events/${data.event_id}`
      })
    );
    const results = await Promise.allSettled(promises);
    return { success: true, results };
  } catch (err) {
    logger.error('Event reminder failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify attendees of event changes
 * @param {Object} data - Event update data
 */
export const notifyAttendeesEventUpdated = async (data) => {
  try {
    const promises = data.attendee_emails.map(email =>
      sendTemplatedEmail('events_updated', email, {
        attendee_name: data.attendee_name,
        event_title: data.event_title,
        event_date: data.event_date,
        event_time: data.event_time,
        event_location: data.event_location,
        changes: data.changes,
        event_url: `${window.location.origin}/events/${data.event_id}`
      })
    );
    const results = await Promise.allSettled(promises);
    return { success: true, results };
  } catch (err) {
    logger.error('Event update notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify attendees of event cancellation
 * @param {Object} data - Event cancellation data
 */
export const notifyAttendeesEventCancelled = async (data) => {
  try {
    const promises = data.attendee_emails.map(email =>
      sendTemplatedEmail('events_cancelled', email, {
        attendee_name: data.attendee_name,
        event_title: data.event_title,
        cancellation_reason: data.cancellation_reason,
        events_list_url: `${window.location.origin}/events`
      })
    );
    const results = await Promise.allSettled(promises);
    return { success: true, results };
  } catch (err) {
    logger.error('Event cancellation notification failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// GROUPS NOTIFICATIONS (4 functions)
// ============================================================================

/**
 * Send group invitation (enhanced version with more variables)
 * @param {Object} data - Invite data with inviter info
 */
export const sendGroupInviteEmailEnhanced = async (data) => {
  try {
    const result = await sendTemplatedEmail('group_invite', data.invitee_email, {
      invitee_name: data.invitee_name,
      inviter_name: data.inviter_name,
      group_name: data.group_name,
      invite_message: data.invite_message || `You have been invited to join ${data.group_name}`,
      invite_url: `${window.location.origin}/groups/${data.group_id}?invite=${data.invite_token}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Group invite failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify group admin of join request
 * @param {Object} data - Join request data
 */
export const notifyGroupAdminJoinRequest = async (data) => {
  try {
    const result = await sendTemplatedEmail('groups_join_request', data.admin_email, {
      admin_name: data.admin_name,
      requester_name: data.requester_name,
      requester_email: data.requester_email,
      group_name: data.group_name,
      request_message: data.request_message || 'No message provided',
      manage_url: `${window.location.origin}/groups/${data.group_id}/members?tab=requests`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Join request notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify user of membership approval
 * @param {Object} data - Membership approval data
 */
export const notifyMembershipApproved = async (data) => {
  try {
    const result = await sendTemplatedEmail('groups_membership_approved', data.member_email, {
      member_name: data.member_name,
      group_name: data.group_name,
      group_url: `${window.location.origin}/groups/${data.group_id}`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Membership approval notification failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Notify user of membership rejection
 * @param {Object} data - Membership rejection data
 */
export const notifyMembershipRejected = async (data) => {
  try {
    const result = await sendTemplatedEmail('groups_membership_rejected', data.member_email, {
      member_name: data.member_name,
      group_name: data.group_name,
      rejection_reason: data.rejection_reason || 'Unable to approve at this time',
      groups_list_url: `${window.location.origin}/groups`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Membership rejection notification failed:', err);
    return { success: false, error: err.message };
  }
};

// ============================================================================
// MENTORSHIP NOTIFICATIONS (2 functions - enhanced)
// ============================================================================

/**
 * Send mentorship request notification (enhanced with full details)
 * @param {Object} data - Mentorship request data
 */
export const sendMentorshipRequestEmail = async (data) => {
  try {
    const result = await sendTemplatedEmail('mentorship_request', data.mentor_email, {
      mentor_name: data.mentor_name,
      mentee_name: data.mentee_name,
      mentee_bio: data.mentee_bio || 'No bio provided',
      mentee_goals: data.mentee_goals || 'Not specified',
      request_message: data.request_message || 'No message provided',
      requests_url: `${window.location.origin}/mentorship?tab=requests`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Mentorship request email failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Send mentorship response notification
 * @param {Object} data - Mentorship response data
 */
export const sendMentorshipResponseEmail = async (data) => {
  try {
    const result = await sendTemplatedEmail('mentorship_response', data.mentee_email, {
      mentee_name: data.mentee_name,
      mentor_name: data.mentor_name,
      response_status: data.status === 'accepted' ? 'Accepted' : 'Declined',
      is_accepted: data.status === 'accepted',
      response_message: data.response_message || '',
      mentorship_url: `${window.location.origin}/mentorship?tab=requests`
    });
    return { success: !result.error, ...result };
  } catch (err) {
    logger.error('Mentorship response email failed:', err);
    return { success: false, error: err.message };
  }
};

/**
 * Send mentorship session scheduled notification
 * @param {Object} data - Session scheduling data
 */
export const sendMentorshipSessionScheduledEmail = async (data) => {
  try {
    const startTime = new Date(data.scheduled_start_time).toLocaleString();
    const endTime = new Date(data.scheduled_end_time).toLocaleString();

    // Send to mentor
    const mentorResult = await sendTemplatedEmail('mentorship_session_scheduled', data.mentor_email, {
      recipient_name: data.mentor_name,
      other_party_name: data.mentee_name,
      session_start: startTime,
      session_end: endTime,
      meeting_link: data.meeting_url || 'To be provided',
      session_notes: data.session_notes || '',
      mentorship_url: `${window.location.origin}/mentorship?tab=requests`
    });

    // Send to mentee
    const menteeResult = await sendTemplatedEmail('mentorship_session_scheduled', data.mentee_email, {
      recipient_name: data.mentee_name,
      other_party_name: data.mentor_name,
      session_start: startTime,
      session_end: endTime,
      meeting_link: data.meeting_url || 'To be provided',
      session_notes: data.session_notes || '',
      mentorship_url: `${window.location.origin}/mentorship?tab=requests`
    });

    return {
      success: !mentorResult.error && !menteeResult.error,
      mentorResult,
      menteeResult
    };
  } catch (err) {
    logger.error('Mentorship session scheduled email failed:', err);
    return { success: false, error: err.message };
  }
};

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

