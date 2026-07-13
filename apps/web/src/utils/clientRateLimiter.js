/**
 * Client-side rate limiter for API calls.
 * Prevents rapid-fire duplicate requests from the frontend.
 * Note: This is a UX-layer guard only. Server-side rate limiting (RLS/RPC) is the authoritative boundary.
 */

const buckets = new Map();

/**
 * Check if an action is rate-limited.
 * @param {string} key - Unique key (e.g., 'dm:send:user123')
 * @param {number} maxCalls - Max calls allowed in the window
 * @param {number} windowMs - Time window in milliseconds
 * @returns {{ allowed: boolean, retryAfterMs: number }}
 */
export function checkRateLimit(key, maxCalls = 5, windowMs = 60000) {
  const now = Date.now();
  const entry = buckets.get(key);

  if (!entry || now > entry.resetAt) {
    buckets.set(key, { count: 1, resetAt: now + windowMs });
    return { allowed: true, retryAfterMs: 0 };
  }

  entry.count++;
  if (entry.count > maxCalls) {
    return { allowed: false, retryAfterMs: entry.resetAt - now };
  }

  return { allowed: true, retryAfterMs: 0 };
}

/**
 * Get a rate limit key for a user + action.
 * @param {string} action - Action name (e.g., 'send_message')
 * @param {string} userId - User ID
 * @returns {string}
 */
export function rateLimitKey(action, userId) {
  return `${action}:${userId || 'anonymous'}`;
}
