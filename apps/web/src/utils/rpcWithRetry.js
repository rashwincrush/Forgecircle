// rpcWithRetry.js — Standardized RPC wrapper with retry logic for transient failures.
//
// Usage:
//   import { rpcWithRetry } from '../utils/rpcWithRetry';
//   const { data, error } = await rpcWithRetry('create_institution', { p_name: '...' });
//
// Retries on network errors and 5xx server errors. Does NOT retry on
// 4xx client errors (bad request, auth, permission) since those are permanent.
//
// Created: 2026-08-02 — P1 fix for error recovery across frontend.

import { supabase } from './supabase';
import logger from './logger';

const MAX_RETRIES = 2;
const INITIAL_BACKOFF_MS = 500;

function isRetryableError(error) {
  if (!error) return false;
  const code = String(error.code ?? '');
  const message = String(error.message ?? '').toLowerCase();

  // Network errors (fetch failed, timeout, connection reset)
  if (/network|fetch failed|timeout|timed out|connection|err_empty_response|failed to fetch/i.test(message)) {
    return true;
  }

  // PostgREST connection issues (503 service unavailable, 502 bad gateway)
  if (code === 'PGRST503' || code === 'PGRST502' || code === 'PGRST500') {
    return true;
  }

  // Postgres connection errors
  if (code === '08006' || code === '08001' || code === '57P03') {
    return true;
  }

  return false;
}

function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

/**
 * Calls a Supabase RPC function with automatic retry on transient failures.
 *
 * @param {string} fnName - The RPC function name
 * @param {Object} args - The arguments object to pass to the RPC
 * @param {Object} options - Optional: { maxRetries, backoffMs }
 * @returns {Promise<{data: any, error: any}>} - Same shape as supabase.rpc()
 */
export async function rpcWithRetry(fnName, args = {}, options = {}) {
  const maxRetries = options.maxRetries ?? MAX_RETRIES;
  const initialBackoff = options.backoffMs ?? INITIAL_BACKOFF_MS;
  let lastError = null;

  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      const result = await supabase.rpc(fnName, args);
      // If no error, return immediately
      if (!result.error) return result;

      // If error is not retryable, return it (don't waste retries on permanent errors)
      if (!isRetryableError(result.error)) return result;

      lastError = result.error;
      logger.warn(`[rpcWithRetry] ${fnName} transient error (attempt ${attempt + 1}/${maxRetries + 1}):`, result.error?.message);

      // If we have retries left, wait and retry
      if (attempt < maxRetries) {
        const backoff = initialBackoff * Math.pow(2, attempt);
        await sleep(backoff);
        continue;
      }
    } catch (err) {
      // Network-level error (fetch threw)
      lastError = err;
      logger.warn(`[rpcWithRetry] ${fnName} network error (attempt ${attempt + 1}/${maxRetries + 1}):`, err?.message);

      if (attempt < maxRetries) {
        const backoff = initialBackoff * Math.pow(2, attempt);
        await sleep(backoff);
        continue;
      }
    }
  }

  // All retries exhausted — return the last error
  logger.error(`[rpcWithRetry] ${fnName} failed after ${maxRetries + 1} attempts`);
  return { data: null, error: lastError || new Error('RPC failed after retries') };
}

export default rpcWithRetry;
