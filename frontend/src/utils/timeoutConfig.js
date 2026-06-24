/**
 * Timeout and retry configuration for Supabase operations.
 * Shared helper used by utils/supabaseWithTimeout.js.
 */

export const TIMEOUT_CONFIG = {
  default: 15000,
  query: 15000,
  mutation: 30000,
  rpc: 30000,
  realtime: 30000,
  retries: 2,
  retryDelay: 500,
};

export const withTimeout = (promise, ms = TIMEOUT_CONFIG.default) => {
  const timeout = new Promise((_, reject) =>
    setTimeout(() => reject(new Error(`Request timed out after ${ms}ms`)), ms)
  );
  return Promise.race([promise, timeout]);
};

export const withRetry = (fn, retries = TIMEOUT_CONFIG.retries, delay = TIMEOUT_CONFIG.retryDelay) => {
  const attempt = async (remaining) => {
    try {
      return await fn();
    } catch (err) {
      if (remaining <= 1) throw err;
      await new Promise((resolve) => setTimeout(resolve, delay));
      return attempt(remaining - 1);
    }
  };
  return attempt(retries);
};
