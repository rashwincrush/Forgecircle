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
  console.error('[rateLimit] client:', !!client, 'userId:', userId, 'feature:', feature);
  if (client && userId) {
    try {
      const { data, error } = await client.schema('public').rpc('check_rate_limit_db', {
        p_action: feature,
        p_user_id: userId,
        p_max_tokens: maxRequests,
        p_refill_seconds: 60,
      });
      if (error) {
        console.error('[rateLimit] RPC error:', error.message);
      }
      const row = Array.isArray(data) ? data[0] : data;
      if (!error && row) {
        return {
          allowed: row.allowed,
          remaining: row.remaining,
          resetAt: row.reset_at ? new Date(row.reset_at).getTime() : Date.now() + WINDOW_MS,
        };
      }
    } catch (e) {
      // P0-SEC: DB rate limiting failed — fail CLOSED to prevent bypass via distributed requests
      // Previously used in-memory fallback which is per-instance and bypassable across edge replicas
      console.error('[rateLimit] DB-backed rate limiting failed — DENYING request (fail-closed):', (e as Error)?.message);
      return {
        allowed: false,
        remaining: 0,
        resetAt: Date.now() + WINDOW_MS,
      };
    }
  }

  // P0-SEC: No DB client means no rate limiting — fail closed
  console.error('[rateLimit] No DB client available — DENYING request (fail-closed)');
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
