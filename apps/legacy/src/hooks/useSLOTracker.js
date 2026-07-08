import { useRef, useCallback } from 'react';
import logger from '../utils/logger';
import { maybeAlertOnSLOViolation } from '../utils/sloAlert';

/**
 * Track operation latency and report SLO violations.
 * If a webhook is configured via REACT_APP_SLO_ALERT_WEBHOOK_URL,
 * violations are sent to the alerting endpoint.
 *
 * @param {string} operationName - Human-readable operation identifier
 * @param {number} [budgetMs=2000] - Latency budget in milliseconds
 * @returns {{ start: () => void, end: (success?: boolean) => { elapsed: number, withinBudget: boolean, success: boolean } | undefined }}
 */
export function useSLOTracker(operationName, budgetMs = 2000) {
  const startRef = useRef(null);

  const start = useCallback(() => {
    startRef.current = Date.now();
  }, []);

  const end = useCallback((success = true) => {
    if (!startRef.current) return;
    const elapsed = Date.now() - startRef.current;
    startRef.current = null;

    if (elapsed > budgetMs) {
      logger.warn(`[SLO] ${operationName} exceeded budget: ${elapsed}ms > ${budgetMs}ms`);
      // Fire async alert; never block the UI on webhook failures
      maybeAlertOnSLOViolation(operationName, elapsed, budgetMs).catch(() => {});
    }

    return { elapsed, withinBudget: elapsed <= budgetMs, success };
  }, [operationName, budgetMs]);

  return { start, end };
}
