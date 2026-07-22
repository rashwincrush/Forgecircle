// _shared/responseHelpers.ts
// Shared response validation helpers for Edge Functions.
// Created: 2026-07-13 — fixes 4 broken edge functions that imported this module.

/**
 * Validates that an object contains all required fields (non-null, non-undefined).
 * @param obj - The object to validate (e.g. parsed JSON from an LLM response)
 * @param requiredFields - Array of field names that must be present
 * @returns true if all required fields are present and non-null, false otherwise
 */
export function validateRequiredFields(
  obj: Record<string, unknown> | null | undefined,
  requiredFields: string[]
): boolean {
  if (!obj || typeof obj !== 'object') return false;
  for (const field of requiredFields) {
    if (obj[field] === null || obj[field] === undefined) return false;
  }
  return true;
}

/**
 * Sanitize an error for safe client-facing responses.
 * Returns a generic message instead of raw internal error details.
 * Logs the full error server-side for debugging.
 *
 * @param error - The caught error object
 * @param context - A short description of what was being attempted (e.g. "send email")
 * @param fallbackMsg - Optional custom user-facing message
 * @returns A safe, user-friendly error string
 */
export function safeErrorMessage(
  error: unknown,
  context: string,
  fallbackMsg?: string
): string {
  // Log full error server-side only
  const errMsg = error instanceof Error ? error.message : String(error);
  console.error(`[${context}] Internal error:`, errMsg);

  // Return generic message to client
  return fallbackMsg || 'An unexpected error occurred. Please try again later.';
}

/**
 * Create a safe JSON error response that doesn't leak internal details.
 *
 * @param status - HTTP status code
 * @param error - The caught error object (or string)
 * @param context - Short description of the operation
 * @param safeMsg - Optional custom user-facing message
 * @returns Response object with sanitized error
 */
export function safeErrorResponse(
  status: number,
  error: unknown,
  context: string,
  safeMsg?: string
): Response {
  const msg = safeErrorMessage(error, context, safeMsg);
  return new Response(JSON.stringify({ error: msg }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

