// _shared/responseHelpers.ts
// Shared response validation helpers for Edge Functions.
// Created: 2026-07-13 — fixes 4 broken edge functions that imported this module.
// Updated: 2026-07-30 — P1-7: Standardized error handling with sanitized error/success responses.

import { corsHeaders as getCorsHeaders } from "./cors.ts";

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
 * P1-7: Postgres internal error patterns that leak schema information.
 * If an error message matches any of these, it is replaced with a generic
 * "Internal server error" to prevent schema/table/function name leakage.
 */
const DB_ERROR_PATTERNS: RegExp[] = [
  /relation ".*" does not exist/i,
  /function .* does not exist/i,
  /column ".*" of relation ".*" does not exist/i,
  /schema ".*" does not exist/i,
  /type ".*" does not exist/i,
  /permission denied for (table|sequence|function|schema) .*/i,
  /unrecognized configuration parameter ".*"/i,
];

/**
 * Extract a safe, client-facing error message from an error object.
 *
 * P1-7: Strips Postgres internals (schema names, table names, function names)
 * to prevent schema information leakage. User-facing errors (validation messages,
 * "Missing required field", etc.) are passed through unchanged.
 *
 * The full error is always logged server-side for debugging.
 *
 * @param error - The caught error object (Error, PostgresError, string, or unknown)
 * @param fallback - Generic message to use if the error is empty or is a DB internal error.
 *                   Defaults to "Internal server error".
 * @returns A safe, user-facing error string
 */
export function safeErrorMessage(
  error: unknown,
  fallback: string = "Internal server error"
): string {
  // Extract the error message
  const errMsg = error instanceof Error ? error.message : String(error ?? "");

  // Always log the full error server-side for debugging
  console.error("[safeErrorMessage] Internal error:", errMsg);

  // If no extractable message, return the fallback
  if (!errMsg || errMsg === "undefined" || errMsg === "null") {
    return fallback;
  }

  // P1-7: Check for Postgres internal error patterns — sanitize to prevent
  // schema information leakage (table names, function names, column names)
  if (DB_ERROR_PATTERNS.some((p) => p.test(errMsg))) {
    return "Internal server error";
  }

  // Pass through user-facing errors (validation messages, "Missing required field", etc.)
  return errMsg;
}

/**
 * Create a safe JSON error response that doesn't leak internal details.
 *
 * @param status - HTTP status code
 * @param error - The caught error object (or string)
 * @param context - Short description of the operation (used for server-side logging)
 * @param safeMsg - Optional custom user-facing fallback message
 * @returns Response object with sanitized error
 */
export function safeErrorResponse(
  status: number,
  error: unknown,
  context: string,
  safeMsg?: string
): Response {
  console.error(`[${context}] Error occurred`);
  const msg = safeErrorMessage(error, safeMsg);
  return new Response(JSON.stringify({ error: msg }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

/**
 * P1-7: Create a JSON error response with CORS headers, sanitizing the message.
 *
 * If `message` is a string, it is used directly (assumed already user-facing).
 * If `message` is an error object or unknown, it is passed through `safeErrorMessage`
 * to strip any Postgres internals before being sent to the client.
 *
 * @param req - The incoming Request (used to resolve CORS origin)
 * @param message - A user-facing error string, or an error object to sanitize
 * @param status - HTTP status code (default 400)
 * @param corsHeaders - Optional pre-computed CORS headers object. If omitted,
 *                      headers are derived from `req` via `corsHeaders(req)`.
 * @returns Response with JSON `{ error: <safe message> }` and CORS headers
 */
export function errorResponse(
  req: Request,
  message: unknown,
  status: number = 400,
  corsHeaders?: Record<string, string>
): Response {
  const safeMsg =
    typeof message === "string" ? message : safeErrorMessage(message);

  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...(corsHeaders || getCorsHeaders(req)),
  };

  return new Response(JSON.stringify({ error: safeMsg }), {
    status,
    headers,
  });
}

/**
 * P1-7: Create a JSON success response with CORS headers.
 *
 * @param req - The incoming Request (used to resolve CORS origin)
 * @param data - The response body (any JSON-serializable value)
 * @param status - HTTP status code (default 200)
 * @returns Response with JSON body and CORS headers
 */
export function successResponse(
  req: Request,
  data: unknown,
  status: number = 200
): Response {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...getCorsHeaders(req),
  };

  return new Response(JSON.stringify(data), {
    status,
    headers,
  });
}

/**
 * P2-SEC: Sanitize AI-generated text content before returning to client.
 * Strips HTML tags, control characters, and truncates to max length.
 * @param text - The AI-generated text to sanitize
 * @param maxLength - Maximum allowed length (default 5000)
 * @returns Sanitized text safe for client display
 */
export function sanitizeAIOutput(text: string | null | undefined, maxLength = 5000): string {
  if (!text || typeof text !== 'string') return '';
  // Strip HTML tags (basic — frontend DOMPurify handles full sanitization)
  let result = text.replace(/<[^>]*>/g, '');
  // Remove control characters (except newlines and tabs)
  result = result.replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, '');
  // Truncate to max length with ellipsis
  if (result.length > maxLength) {
    result = result.substring(0, maxLength - 3) + '...';
  }
  return result.trim();
}

/**
 * P2-SEC: Detect malicious patterns in text content.
 * Returns true if suspicious patterns are found.
 * @param text - The text to check
 * @returns True if malicious patterns detected
 */
export function detectMaliciousContent(text: string | null | undefined): boolean {
  if (!text || typeof text !== 'string') return false;
  const patterns = [
    /<script[^>]*>/i,
    /javascript:/i,
    /on\w+\s*=/i, // Event handler attributes
    /data:text\/html/i,
    /vbscript:/i,
    /expression\s*\(/i, // CSS expression()
  ];
  return patterns.some(p => p.test(text));
}

/**
 * P2-SEC: Validate that a string field doesn't exceed database column limits.
 * @param value - The string value to validate
 * @param maxLength - Maximum allowed length
 * @returns True if within limits
 */
export function validateMaxLength(value: unknown, maxLength: number): boolean {
  if (typeof value !== 'string') return true; // Non-strings are validated elsewhere
  return value.length <= maxLength;
}

