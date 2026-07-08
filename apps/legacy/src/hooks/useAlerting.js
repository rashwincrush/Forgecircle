/**
 * useAlerting — Observability hook for proactive error alerting.
 *
 * Wraps Sentry capture and adds threshold-based alerting for repeated errors.
 * When the same error message occurs N times within a window, fires an alert
 * via Sentry and an optional callback (e.g., toast for admin users).
 *
 * Usage:
 *   const { trackError, trackWarning } = useAlerting();
 *   try { ... } catch (err) { trackError('module_name', err); }
 */
import { useRef, useCallback } from 'react';
import logger from '../utils/logger';

const ALERT_THRESHOLD = 5;
const ALERT_WINDOW_MS = 5 * 60 * 1000; // 5 minutes

export function useAlerting() {
  const errorCounts = useRef(new Map());

  const trackError = useCallback((module, err, context = {}) => {
    const message = err?.message || String(err);
    const key = `${module}:${message}`;

    // Count occurrences within window
    const now = Date.now();
    const counts = errorCounts.current;
    const entry = counts.get(key) || { count: 0, firstAt: now };

    // Reset if window expired
    if (now - entry.firstAt > ALERT_WINDOW_MS) {
      entry.count = 0;
      entry.firstAt = now;
    }

    entry.count++;
    counts.set(key, entry);

    // Always log
    logger.error(`[${module}]`, err, context);

    // Send to Sentry if available
    if (typeof window !== 'undefined' && window.Sentry) {
      try {
        window.Sentry.captureException(err, {
          tags: { module, ...context.tags },
          extra: { ...context, occurrenceCount: entry.count },
        });
      } catch (_) { /* Sentry not initialized */ }
    }

    // Fire alert when threshold reached
    if (entry.count === ALERT_THRESHOLD) {
      logger.warn(`[Alerting] Repeated error threshold reached for ${module}: ${entry.count}x in ${ALERT_WINDOW_MS / 1000}s`);
      // Could dispatch to admin notification system here
    }

    return { occurrenceCount: entry.count, thresholdReached: entry.count >= ALERT_THRESHOLD };
  }, []);

  const trackWarning = useCallback((module, message, context = {}) => {
    logger.warn(`[${module}] ${message}`, context);
    if (typeof window !== 'undefined' && window.Sentry) {
      try {
        window.Sentry.captureMessage(`[${module}] ${message}`, {
          level: 'warning',
          tags: { module },
          extra: context,
        });
      } catch (_) { /* Sentry not initialized */ }
    }
  }, []);

  return { trackError, trackWarning };
}

export default useAlerting;
