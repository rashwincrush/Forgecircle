import { useRef, useCallback } from 'react';
import logger from '../utils/logger';

// Track operation latency and report SLO violations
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
    }

    return { elapsed, withinBudget: elapsed <= budgetMs, success };
  }, [operationName, budgetMs]);

  return { start, end };
}
