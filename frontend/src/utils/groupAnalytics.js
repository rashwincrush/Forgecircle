/**
 * @fileoverview Groups/Chapters analytics tracking utility
 * Wraps Vercel Analytics and provides structured event tracking for key group workflows.
 * All events are keyed under the 'groups' namespace for clean segmentation.
 */

import logger from './logger';

const NAMESPACE = 'groups';

/**
 * Track a structured event in the Groups/Chapters module.
 * In development, logs to console via logger. In production, sends to analytics backend.
 * Also emits Sentry breadcrumbs when Sentry is available.
 *
 * @param {string} event - Event name (e.g. 'group_created', 'post_commented')
 * @param {object} [properties] - Additional event properties (groupId, role, etc.)
 */
export function trackGroupEvent(event, properties = {}) {
  const payload = { namespace: NAMESPACE, event, properties, timestamp: Date.now() };

  logger.log(`[Analytics:groups] ${event}`, properties);

  // Emit Sentry breadcrumb for observability
  if (typeof window !== 'undefined' && window.Sentry) {
    try {
      window.Sentry.addBreadcrumb({
        category: 'group',
        message: event,
        level: 'info',
        data: properties,
      });
    } catch (e) {
      // Silently fail — Sentry is non-critical
    }
  }

  if (typeof window !== 'undefined' && window.va) {
    try {
      window.va('event', { name: `${NAMESPACE}:${event}`, ...properties });
    } catch (e) {
      logger.error('[Analytics] Vercel Analytics event failed:', e);
    }
  }

  return payload;
}

/** Convenience trackers for common group lifecycle events */
export const groupAnalytics = {
  viewedList: () => trackGroupEvent('list_viewed'),
  viewedDetail: (groupId) => trackGroupEvent('detail_viewed', { groupId }),
  created: (groupId, category) => trackGroupEvent('group_created', { groupId, category }),
  joined: (groupId, privacy) => trackGroupEvent('group_joined', { groupId, privacy }),
  left: (groupId) => trackGroupEvent('group_left', { groupId }),
  postCreated: (groupId, postId) => trackGroupEvent('post_created', { groupId, postId }),
  postCommented: (groupId, postId) => trackGroupEvent('post_commented', { groupId, postId }),
  pollCreated: (groupId, pollId) => trackGroupEvent('poll_created', { groupId, pollId }),
  pollVoted: (groupId, pollId) => trackGroupEvent('poll_voted', { groupId, pollId }),
  resourceAdded: (groupId, resourceId, type) => trackGroupEvent('resource_added', { groupId, resourceId, type }),
  memberInvited: (groupId) => trackGroupEvent('member_invited', { groupId }),
  memberApproved: (groupId, userId) => trackGroupEvent('member_approved', { groupId, userId }),
  memberRejected: (groupId, userId) => trackGroupEvent('member_rejected', { groupId, userId }),
  roleChanged: (groupId, userId, role) => trackGroupEvent('role_changed', { groupId, userId, role }),
  groupArchived: (groupId) => trackGroupEvent('group_archived', { groupId }),
  groupApproved: (groupId) => trackGroupEvent('group_approved', { groupId }),
  campaignCreated: (groupId, campaignId) => trackGroupEvent('campaign_created', { groupId, campaignId }),
  announcementCreated: (groupId, announcementId) => trackGroupEvent('announcement_created', { groupId, announcementId }),
};
