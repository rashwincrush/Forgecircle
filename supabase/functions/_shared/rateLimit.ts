// @ts-nocheck — Deno Edge Function module. IDE TS server cannot resolve jsr: imports or Deno globals.
// _shared/rateLimit.ts
// Hybrid rate limiter: DB-backed (distributed) with in-memory fallback.
// Uses atomic check_rate_limit_db RPC when Supabase is available,
// falls back to per-instance in-memory sliding window with circuit breaker.
//
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.
// Updated: 2026-07-23 — P1 security: DB-backed distributed rate limiting.
// Updated: 2026-07-28 — P0-7 fix: circuit breaker + in-memory fallback (avoids DoS during DB outage).

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

interface RateLimitEntry {
  count: number;
  windowStart: number;
}

const rateLimitStore = new Map<string, RateLimitEntry>();
const WINDOW_MS = 60_000; // 1 minute window

// P0-7: Circuit breaker — tracks DB failures and opens after threshold
// When open, uses in-memory fallback instead of failing closed (avoids DoS).
// After cooldown, tries DB again (half-open state).
const CB_FAILURE_THRESHOLD = 3;
const CB_COOLDOWN_MS = 30_000; // 30 seconds before retrying DB
let cbFailures = 0;
let cbOpenedAt = 0;

function isCircuitOpen(): boolean {
  if (cbFailures >= CB_FAILURE_THRESHOLD) {
    // Check if cooldown has passed (half-open state)
    if (Date.now() - cbOpenedAt > CB_COOLDOWN_MS) {
      cbFailures = 0;
      cbOpenedAt = 0;
      return false;
    }
    return true;
  }
  return false;
}

function recordDbFailure() {
  cbFailures++;
  if (cbFailures === CB_FAILURE_THRESHOLD) {
    cbOpenedAt = Date.now();
    console.error('[rateLimit] Circuit breaker OPEN — using in-memory fallback for', CB_COOLDOWN_MS / 1000, 's');
  }
}

function recordDbSuccess() {
  cbFailures = 0;
  cbOpenedAt = 0;
}

// Lazy-init Supabase service client (only when env vars are present)
let serviceClient: ReturnType<typeof createClient> | null = null;
function getServiceClient() {
  if (serviceClient) return serviceClient;
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) {
    console.error('[rateLimit] Missing env vars:', { url: !!url, key: !!key });
    return null;
  }
  try {
    serviceClient = createClient(url, key);
    return serviceClient;
  } catch (e) {
    console.error('[rateLimit] Failed to create client:', (e as Error)?.message);
    return null;
  }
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
  // Try DB-backed distributed rate limiting first (canonical forge schema)
  const client = getServiceClient();

  // P0-7: If circuit breaker is open, use in-memory fallback (avoids DoS during DB outage)
  if (client && userId && !isCircuitOpen()) {
    try {
      const { data, error } = await client.schema('public').rpc('check_rate_limit_db', {
        p_action: feature,
        p_user_id: userId,
        p_max_tokens: maxRequests,
        p_refill_seconds: 60,
      });
      if (error) {
        console.error('[rateLimit] RPC error:', error.message);
        recordDbFailure();
      } else {
        const row = Array.isArray(data) ? data[0] : data;
        if (row) {
          recordDbSuccess();
          return {
            allowed: row.allowed,
            remaining: row.remaining,
            resetAt: row.reset_at ? new Date(row.reset_at).getTime() : Date.now() + WINDOW_MS,
          };
        }
      }
    } catch (e) {
      console.error('[rateLimit] DB-backed rate limiting failed:', (e as Error)?.message);
      recordDbFailure();
    }
  }

  // P0-7: In-memory fallback (per-instance sliding window)
  // Note: This is per-edge-instance, not distributed. It provides best-effort
  // rate limiting during DB outages. The circuit breaker will retry DB after cooldown.
  if (userId) {
    const key = `${feature}:${userId}`;
    const now = Date.now();
    const entry = rateLimitStore.get(key);

    if (!entry || now - entry.windowStart > WINDOW_MS) {
      rateLimitStore.set(key, { count: 1, windowStart: now });
      return { allowed: true, remaining: maxRequests - 1, resetAt: now + WINDOW_MS };
    }

    entry.count++;
    if (entry.count > maxRequests) {
      return { allowed: false, remaining: 0, resetAt: entry.windowStart + WINDOW_MS };
    }

    return { allowed: true, remaining: maxRequests - entry.count, resetAt: entry.windowStart + WINDOW_MS };
  }

  // No userId — fail closed (anonymous requests should not bypass rate limiting)
  console.error('[rateLimit] No userId available — DENYING request (fail-closed)');
  return {
    allowed: false,
    remaining: 0,
    resetAt: Date.now() + WINDOW_MS,
  };
}

/**
 * Clears the rate limit for a specific user/feature combination.
 * Useful for testing.
 */
export function clearRateLimit(feature: string, userId: string): void {
  rateLimitStore.delete(`${feature}:${userId}`);
}
