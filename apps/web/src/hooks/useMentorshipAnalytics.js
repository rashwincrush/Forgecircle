// frontend/src/hooks/useMentorshipAnalytics.js
// Lightweight analytics tracking for mentorship module operations.
// Emits to Sentry breadcrumbs (when available) and logger for local observability.

import logger from '../utils/logger';

const MODULE = 'mentorship';

function emit(event, payload = {}) {
  try {
    // Log to structured logger
    logger.info(`[Analytics:${MODULE}] ${event}`, payload);

    // If Sentry is loaded, add as breadcrumb for tracing
    if (window.Sentry) {
      window.Sentry.addBreadcrumb({
        category: MODULE,
        message: event,
        level: 'info',
        data: payload,
      });
    }
  } catch (_) {
    // Analytics must never break user flows
  }
}

export function useMentorshipAnalytics() {
  return {
    trackRequestCreated: (mentorId) =>
      emit('mentorship_request_created', { mentor_id: mentorId }),

    trackRequestResponded: (requestId, action) =>
      emit('mentorship_request_responded', { request_id: requestId, action }),

    trackRequestCancelled: (requestId) =>
      emit('mentorship_request_cancelled', { request_id: requestId }),

    trackRelationshipEnded: (relationshipId, reasonCategory) =>
      emit('mentorship_relationship_ended', {
        relationship_id: relationshipId,
        reason_category: reasonCategory,
      }),

    trackSessionScheduled: (relationshipId) =>
      emit('mentorship_session_scheduled', { relationship_id: relationshipId }),

    trackSessionCancelled: (sessionId) =>
      emit('mentorship_session_cancelled', { session_id: sessionId }),

    trackChatOpened: (relationshipId) =>
      emit('mentorship_chat_opened', { relationship_id: relationshipId }),

    trackMentorApplicationSubmitted: () =>
      emit('mentorship_mentor_application_submitted'),

    trackMentorApplicationReviewed: (userId, decision) =>
      emit('mentorship_mentor_application_reviewed', {
        target_user_id: userId,
        decision,
      }),

    trackAvailabilityToggled: (nextState) =>
      emit('mentorship_availability_toggled', { next_state: nextState }),

    trackUserBlocked: () =>
      emit('mentorship_user_blocked'),
  };
}
