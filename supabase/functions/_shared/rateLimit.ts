// @ts-nocheck — Deno Edge Function module. IDE TS server cannot resolve jsr: imports or Deno globals.
// _shared/rateLimit.ts
// Hybrid rate limiter: DB-backed (distributed) with in-memory fallback.
// Uses atomic check_rate_limit_db RPC when Supabase is available,
// falls back to per-instance in-memory sliding window otherwise.
//
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.
// Updated: 2026-07-23 — P1 security: DB-backed distributed rate limiting.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

interface RateLimitEntry {
  count: number;
  windowStart: number;
}

const rateLimitStore = new Map<string, RateLimitEntry>();
const WINDOW_MS = 60_000; // 1 minute window

// Lazy-init Supabase service client (only when env vars are present)
let serviceClient: ReturnType<typeof createClient> | null = null;
function getServiceClient() {
  if (serviceClient) return serviceClient;
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) return null;
  serviceClient = createClient(url, key);
  return serviceClient;
}

/**
 * Checks whether a user is within the rate limit for a given feature.
 * Tries DB-backed distributed limiting first, falls back to in-memory.
 *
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
  // Try DB-backed distributed rate limiting first
  const client = getServiceClient();
  if (client && userId) {
    try {
      const { data, error } = await client.rpc('check_rate_limit_db', {
        p_action: feature,
        p_user_id: userId,
        p_max_tokens: maxRequests,
        p_refill_seconds: 60,
      });
      if (!error && data) {
        return {
          allowed: data.allowed,
          remaining: data.remaining,
          resetAt: data.reset_at ? new Date(data.reset_at).getTime() : Date.now() + WINDOW_MS,
        };
      }
    } catch (e) {
      // P2-SEC: Log when DB rate limiting fails — in-memory fallback is per-instance only
      console.warn('[rateLimit] DB-backed rate limiting failed, using in-memory fallback:', (e as Error)?.message);
    }
  }

  // In-memory fallback (per-instance, not distributed)
  const key = `${feature}:${userId}`;
  const now = Date.now();

  const entry = rateLimitStore.get(key);

  if (!entry || now - entry.windowStart > WINDOW_MS) {
    rateLimitStore.set(key, { count: 1, windowStart: now });
    return {
      allowed: true,
      remaining: maxRequests - 1,
      resetAt: now + WINDOW_MS,
    };
  }

  entry.count++;
  const remaining = Math.max(0, maxRequests - entry.count);
  const allowed = entry.count <= maxRequests;

  if (!allowed) {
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
