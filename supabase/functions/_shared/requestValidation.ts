// P1-SEC: Shared request validation utilities for Edge Functions
// Import: import { validateRequest } from '../_shared/requestValidation.ts';

const MAX_BODY_SIZE = 1 * 1024 * 1024; // 1MB default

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
