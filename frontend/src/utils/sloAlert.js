/**
 * @fileoverview SLO Alerting Utility
 * Fires webhook notifications when SLO violations are detected.
 * Supports PagerDuty, Opsgenie, Slack, or any generic webhook.
 *
 * Configuration (set in environment):
 *   REACT_APP_SLO_ALERT_WEBHOOK_URL - Webhook endpoint
 *   REACT_APP_SLO_ALERT_SOURCE        - Source identifier (default: "job-portal")
 *
 * Usage:
 *   import { sendSLOViolationAlert } from './sloAlert';
 *   sendSLOViolationAlert('job_listings_fetch', 4200, 3000);
 */

import logger from './logger';

const WEBHOOK_URL = process.env.REACT_APP_SLO_ALERT_WEBHOOK_URL;
const SOURCE = process.env.REACT_APP_SLO_ALERT_SOURCE || 'job-portal';

/**
 * Send an SLO violation alert to the configured webhook.
 * @param {string} operation - Operation name (e.g. 'job_listings_fetch')
 * @param {number} actualMs - Actual latency in milliseconds
 * @param {number} budgetMs - SLO budget in milliseconds
 * @param {object} [context] - Additional context (userId, jobId, etc.)
 * @returns {Promise<boolean>} - Whether the alert was sent successfully
 */
export async function sendSLOViolationAlert(operation, actualMs, budgetMs, context = {}) {
  if (!WEBHOOK_URL) {
    logger.warn('[sloAlert] No REACT_APP_SLO_ALERT_WEBHOOK_URL configured. Skipping alert.');
    return false;
  }

  const payload = {
    source: SOURCE,
    severity: 'warning',
    title: `SLO violation: ${operation}`,
    message: `Operation "${operation}" exceeded SLO budget: ${actualMs}ms > ${budgetMs}ms`,
    operation,
    actual_ms: actualMs,
    budget_ms: budgetMs,
    over_by_ms: actualMs - budgetMs,
    timestamp: new Date().toISOString(),
    context,
  };

  try {
    const response = await fetch(WEBHOOK_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    });

    if (!response.ok) {
      logger.error('[sloAlert] Webhook returned non-OK status:', response.status);
      return false;
    }

    logger.log('[sloAlert] SLO violation alert sent successfully');
    return true;
  } catch (err) {
    logger.error('[sloAlert] Failed to send SLO violation alert:', err);
    return false;
  }
}

/**
 * Convenience wrapper that checks if an elapsed time violates SLO and alerts if so.
 * @param {string} operation
 * @param {number} elapsedMs
 * @param {number} budgetMs
 * @param {object} [context]
 * @returns {Promise<boolean>} - Whether an alert was sent
 */
export async function maybeAlertOnSLOViolation(operation, elapsedMs, budgetMs, context = {}) {
  if (elapsedMs <= budgetMs) {
    return false;
  }
  return sendSLOViolationAlert(operation, elapsedMs, budgetMs, context);
}
