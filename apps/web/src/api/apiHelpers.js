// src/api/apiHelpers.js
// Shared API error handler and response standardizer.
// Pure utility module — no Supabase import, safe to adopt incrementally.

export const DEFAULT_PAGE_SIZE = 20;

/**
 * Wrap an async API function so it always returns a standard envelope.
 * On success: { data, error: null }
 * On failure: { data: null, error: { message, code } }
 * @template T
 * @param {(...args: any[]) => Promise<T>} fn
 * @returns {(...args: any[]) => Promise<{ data: T|null, error: { message: string, code: string|null }|null }>}
 */
export function withErrorHandler(fn) {
  return async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      const safe = sanitizeError(error);
      return { data: null, error: safe };
    }
  };
}

/**
 * Strip sensitive info (stack traces, hints, details) from Supabase/Postgrest
 * errors before exposing them to the UI. Returns a minimal { message, code }.
 * @param {Error & { code?: string, hint?: string, details?: string }} error
 * @returns {{ message: string, code: string|null }}
 */
export function sanitizeError(error) {
  const code = error?.code || null;
  const raw = String(error?.message || 'Unknown error');
  // Drop Postgrest hint/details which may leak schema info.
  const message = raw.split('\n')[0].slice(0, 300);
  return { message, code };
}

/**
 * Clamp pagination params to safe defaults.
 * limit: 1..100 (default DEFAULT_PAGE_SIZE), offset: >= 0 (default 0).
 * @param {{ limit?: number, offset?: number }} [params]
 * @returns {{ limit: number, offset: number }}
 */
export function validatePagination({ limit, offset } = {}) {
  const safeLimit = Math.min(Math.max(Number(limit) || DEFAULT_PAGE_SIZE, 1), 100);
  const safeOffset = Math.max(Number(offset) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}
