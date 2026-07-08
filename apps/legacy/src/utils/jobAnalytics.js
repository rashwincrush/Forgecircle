/**
 * @fileoverview Job Portal analytics tracking utility
 * Wraps Vercel Analytics and provides structured event tracking for key job workflows.
 * All events are keyed under the 'jobs' namespace for clean segmentation.
 */

import logger from './logger';

const NAMESPACE = 'jobs';

/**
 * Track a structured event in the Job Portal module.
 * In development, logs to console via logger. In production, sends to analytics backend.
 *
 * @param {string} event - Event name (e.g. 'job_applied', 'alert_created')
 * @param {object} [properties] - Additional event properties (jobId, role, etc.)
 */
export function trackJobEvent(event, properties = {}) {
  const payload = { namespace: NAMESPACE, event, properties, timestamp: Date.now() };

  // Development: log via logger (respects production lockdown)
  logger.log(`[Analytics:jobs] ${event}`, properties);

  // Production extension point: send to Vercel Analytics, Mixpanel, Segment, etc.
  if (typeof window !== 'undefined' && window.va) {
    try {
      window.va('event', { name: `${NAMESPACE}:${event}`, ...properties });
    } catch (e) {
      logger.error('[Analytics] Vercel Analytics event failed:', e);
    }
  }

  return payload;
}

/** Convenience trackers for common job lifecycle events */
export const jobAnalytics = {
  viewedListing: (jobId) => trackJobEvent('listing_viewed', { jobId }),
  applied: (jobId, applicationId) => trackJobEvent('applied', { jobId, applicationId }),
  bookmarked: (jobId, action) => trackJobEvent('bookmark', { jobId, action }),
  alertCreated: (alertId) => trackJobEvent('alert_created', { alertId }),
  alertDeleted: (alertId) => trackJobEvent('alert_deleted', { alertId }),
  offerSent: (jobId, applicationId) => trackJobEvent('offer_sent', { jobId, applicationId }),
  offerResponded: (jobId, applicationId, response) =>
    trackJobEvent('offer_responded', { jobId, applicationId, response }),
  statusChanged: (applicationId, from, to) =>
    trackJobEvent('status_changed', { applicationId, from, to }),
  fitScoreChecked: (jobId, score) => trackJobEvent('fit_score_checked', { jobId, score }),
  filterUsed: (filterType, value) => trackJobEvent('filter_used', { filterType, value }),
  searchUsed: (query) => trackJobEvent('search_used', { query: query?.slice(0, 100) }),
};
