// _shared/rateLimit.ts
// Simple in-memory rate limiter for Edge Functions.
// Uses a sliding window per (feature, userId) key.
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.
//
// Note: This is per-instance in-memory rate limiting. For production with multiple
// Edge Function instances, consider using a Redis-backed or Supabase table-backed
// rate limiter. This is sufficient for single-instance protection against abuse.

interface RateLimitEntry {
  count: number;
  windowStart: number;
}

const rateLimitStore = new Map<string, RateLimitEntry>();
const WINDOW_MS = 60_000; // 1 minute window

/**
 * Checks whether a user is within the rate limit for a given feature.
 * @param feature - The feature name (e.g. 'ai-job-post-assistant')
 * @param userId - The user ID
 * @param maxRequests - Maximum requests per window (default: 10)
 * @returns { allowed: boolean, remaining: number, resetAt: number }
 */
export async function checkRateLimit(
  feature: string,
  userId: string,
  maxRequests: number = 10
): Promise<{ allowed: boolean; remaining: number; resetAt: number }> {
  const key = `${feature}:${userId}`;
  const now = Date.now();

  const entry = rateLimitStore.get(key);

  if (!entry || now - entry.windowStart > WINDOW_MS) {
    // Start a new window
    rateLimitStore.set(key, { count: 1, windowStart: now });
    return {
      allowed: true,
      remaining: maxRequests - 1,
      resetAt: now + WINDOW_MS,
    };
  }

  // Existing window — increment count
  entry.count++;
  const remaining = Math.max(0, maxRequests - entry.count);
  const allowed = entry.count <= maxRequests;

  if (!allowed) {
    // Don't increment beyond the limit to avoid unbounded growth
    entry.count = maxRequests;
  }

  return {
    allowed,
    remaining: allowed ? remaining : 0,
    resetAt: entry.windowStart + WINDOW_MS,
  };
}

/**
 * Clears the rate limit for a specific user/feature combination.
 * Useful for testing.
 */
export function clearRateLimit(feature: string, userId: string): void {
  rateLimitStore.delete(`${feature}:${userId}`);
}
