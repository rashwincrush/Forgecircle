/**
 * @fileoverview Retry utility with exponential backoff
 * Used for resilient Supabase Edge Function calls.
 * Personas: @SaaSArchitect + @DebugDeep
 */

import logger from './logger';

/**
 * Retry an async function with exponential backoff.
 * @param {Function} fn - Async function to retry
 * @param {Object} options
 * @param {number} options.maxRetries - Maximum retry attempts (default: 3)
 * @param {number} options.baseDelay - Initial delay in ms (default: 500)
 * @param {number} options.maxDelay - Maximum delay in ms (default: 8000)
 * @param {Function} options.shouldRetry - Predicate to decide if error is retryable
 * @returns {Promise<any>}
 */
export async function retryWithBackoff(fn, options = {}) {
  const {
    maxRetries = 3,
    baseDelay = 500,
    maxDelay = 8000,
    shouldRetry = (error) => {
      // Retry on network errors, timeouts, and 5xx server errors
      if (!error) return false;
      if (error.name === 'AbortError' || error.name === 'TypeError') return true;
      if (error.message && /network|timeout|fetch|failed/i.test(error.message)) return true;
      if (error.status >= 500 && error.status < 600) return true;
      if (error.status === 429) return true; // Rate limit — retry with backoff
      return false;
    },
  } = options;

  let lastError;

  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      return await fn();
    } catch (error) {
      lastError = error;

      const isRetryable = shouldRetry(error);
      if (!isRetryable || attempt >= maxRetries) {
        throw error;
      }

      // Exponential backoff with jitter: delay = baseDelay * 2^attempt + random(0, baseDelay)
      const delay = Math.min(baseDelay * Math.pow(2, attempt) + Math.random() * baseDelay, maxDelay);

      logger.log(`[retryWithBackoff] Attempt ${attempt + 1} failed, retrying in ${Math.round(delay)}ms...`);

      await new Promise(resolve => setTimeout(resolve, delay));
    }
  }

  throw lastError;
}

export default retryWithBackoff;
