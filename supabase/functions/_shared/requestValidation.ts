// P1-SEC: Shared request validation utilities for Edge Functions
// Import: import { validateRequest, isValidUUID, validateUUIDParam } from '../_shared/requestValidation.ts';

const MAX_BODY_SIZE = 1 * 1024 * 1024; // 1MB default

// P1-8: UUID v4 regex (also accepts UUID v1-v5 with variant bits)
const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Validates that a string is a valid UUID.
 * @param value - The string to validate
 * @returns true if valid UUID, false otherwise
 */
export function isValidUUID(value: unknown): value is string {
  return typeof value === 'string' && UUID_REGEX.test(value);
}

/**
 * Validates a UUID parameter from a request body or query.
 * Returns an error Response if invalid, null if OK.
 *
 * Usage:
 *   const uuidError = validateUUIDParam(body.event_id, 'event_id');
 *   if (uuidError) return uuidError;
 *
 * @param value - The value to validate
 * @param paramName - The parameter name (for error message)
 * @returns Response (error) or null (valid)
 */
export function validateUUIDParam(value: unknown, paramName: string): Response | null {
  if (!value) {
    return new Response(
      JSON.stringify({ error: `Missing required parameter: ${paramName}` }),
      { status: 400, headers: { 'Content-Type': 'application/json' } }
    );
  }
  if (!isValidUUID(value)) {
    return new Response(
      JSON.stringify({ error: `Invalid ${paramName}: must be a valid UUID` }),
      { status: 400, headers: { 'Content-Type': 'application/json' } }
    );
  }
  return null;
}

/**
 * Validates Content-Type and body size for POST/PUT/PATCH requests.
 * Returns an error Response if validation fails, null if OK.
 *
 * Usage:
 *   const validationError = validateRequest(req);
 *   if (validationError) return validationError;
 */
export function validateRequest(req: Request, maxBodySize: number = MAX_BODY_SIZE): Response | null {
  const method = req.method.toUpperCase();

  // Skip validation for GET/OPTIONS
  if (method === 'GET' || method === 'OPTIONS') {
    return null;
  }

  // Validate Content-Type for methods with bodies
  if (method === 'POST' || method === 'PUT' || method === 'PATCH') {
    const contentType = req.headers.get('content-type');
    if (!contentType || !contentType.includes('application/json')) {
      return new Response(
        JSON.stringify({ error: 'Content-Type must be application/json' }),
        { status: 415, headers: { 'Content-Type': 'application/json' } }
      );
    }
  }

  // Validate body size
  const contentLength = req.headers.get('content-length');
  if (contentLength && parseInt(contentLength, 10) > maxBodySize) {
    return new Response(
      JSON.stringify({ error: `Request body too large (max ${maxBodySize} bytes)` }),
      { status: 413, headers: { 'Content-Type': 'application/json' } }
    );
  }

  return null;
}
