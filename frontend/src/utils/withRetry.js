// frontend/src/utils/withRetry.js
// Network resilience utilities: retry with exponential backoff + timeout

import logger from './logger';

/**
 * Execute an async function with retry logic and exponential backoff.
 *
 * @param {Function} fn - Async function to execute
 * @param {Object} options
 * @param {number} [options.maxRetries=3] - Max retry attempts
 * @param {number} [options.delayMs=1000] - Initial delay between retries
 * @param {number} [options.timeoutMs=30000] - Per-attempt timeout
 * @param {Function} [options.onRetry] - Callback(error, attemptNumber)
 * @returns {Promise<any>}
 */
export async function withRetry(fn, { maxRetries = 3, delayMs = 1000, timeoutMs = 30000, onRetry } = {}) {
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      return await withTimeout(fn(), timeoutMs);
    } catch (err) {
      const isLastAttempt = attempt === maxRetries;
      if (isLastAttempt) {
        throw err;
      }
      if (onRetry) {
        try { onRetry(err, attempt); } catch (_) { /* ignore */ }
      }
      // Exponential backoff: 1s, 2s, 4s...
      const wait = delayMs * Math.pow(2, attempt - 1);
      logger.warn(`[withRetry] attempt ${attempt} failed, retrying in ${wait}ms`, err?.message);
      await new Promise((r) => setTimeout(r, wait));
    }
  }
  // Should never reach here
  throw new Error('withRetry exhausted all attempts');
}

/**
 * Race a promise against a timeout.
 *
 * @param {Promise<any>} promise
 * @param {number} timeoutMs
 * @returns {Promise<any>}
 */
export async function withTimeout(promise, timeoutMs = 30000) {
  if (!timeoutMs || timeoutMs <= 0) return promise;
  const timeoutErr = new Error(`Request timed out after ${timeoutMs}ms`);
  let timer;
  const timeoutPromise = new Promise((_, reject) => {
    timer = setTimeout(() => reject(timeoutErr), timeoutMs);
  });
  try {
    const result = await Promise.race([promise, timeoutPromise]);
    clearTimeout(timer);
    return result;
  } catch (err) {
    clearTimeout(timer);
    throw err;
  }
}
