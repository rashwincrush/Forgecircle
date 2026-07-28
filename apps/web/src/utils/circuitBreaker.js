/**
 * Circuit Breaker — Resilience utility for repeated failing operations.
 *
 * Prevents cascading failures by tripping open after N consecutive failures,
 * blocking calls for a cooldown period, then allowing a half-open probe.
 *
 * Usage:
 *   const breaker = createCircuitBreaker('supabase_rpc', { threshold: 5, cooldownMs: 30000 });
 *   const result = await breaker.execute(() => supabase.rpc('get_app_context'));
 */
import logger from './logger';

const STATES = { CLOSED: 'closed', OPEN: 'open', HALF_OPEN: 'half_open' };

export function createCircuitBreaker(name, options = {}) {
  const threshold = options.threshold ?? 5;
  const cooldownMs = options.cooldownMs ?? 30000;
  const halfOpenMaxCalls = options.halfOpenMaxCalls ?? 1;

  let state = STATES.CLOSED;
  let failureCount = 0;
  let lastFailureAt = null;
  let halfOpenCalls = 0;

  const trip = () => {
    state = STATES.OPEN;
    lastFailureAt = Date.now();
    logger.warn(`[CircuitBreaker:${name}] tripped OPEN after ${failureCount} failures`);
  };

  const reset = () => {
    state = STATES.CLOSED;
    failureCount = 0;
    lastFailureAt = null;
    halfOpenCalls = 0;
  };

  const canAttempt = () => {
    if (state === STATES.CLOSED) return true;
    if (state === STATES.OPEN) {
      const elapsed = Date.now() - (lastFailureAt || 0);
      if (elapsed >= cooldownMs) {
        state = STATES.HALF_OPEN;
        halfOpenCalls = 0;
        logger.info(`[CircuitBreaker:${name}] entering HALF_OPEN after cooldown`);
        return true;
      }
      return false;
    }
    if (state === STATES.HALF_OPEN) {
      return halfOpenCalls < halfOpenMaxCalls;
    }
    return false;
  };

  async function execute(fn) {
    if (!canAttempt()) {
      const err = new Error(`[CircuitBreaker:${name}] circuit open — calls blocked`);
      err.circuitOpen = true;
      throw err;
    }

    if (state === STATES.HALF_OPEN) halfOpenCalls++;

    try {
      const result = await fn();
      if (state === STATES.HALF_OPEN) {
        logger.info(`[CircuitBreaker:${name}] half-open probe succeeded → CLOSED`);
        reset();
      }
      failureCount = 0;
      return result;
    } catch (err) {
      failureCount++;
      if (state === STATES.HALF_OPEN) {
        logger.warn(`[CircuitBreaker:${name}] half-open probe failed → OPEN`);
        trip();
      } else if (failureCount >= threshold) {
        trip();
      }
      throw err;
    }
  }

  return {
    execute,
    get state() { return state; },
    get failureCount() { return failureCount; },
    reset,
  };
}

// Pre-configured breakers for common failure zones
export const rpcBreaker = createCircuitBreaker('supabase_rpc', { threshold: 10, cooldownMs: 15000 });
export const emailBreaker = createCircuitBreaker('email_send', { threshold: 5, cooldownMs: 60000 });
export const aiBreaker = createCircuitBreaker('groq_ai', { threshold: 3, cooldownMs: 30000 });

export default createCircuitBreaker;
