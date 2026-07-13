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
