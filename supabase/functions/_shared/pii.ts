// _shared/pii.ts
// PII redaction helpers for Edge Functions.
// Ensures sensitive user data is not leaked to LLM providers.
// Created: 2026-07-13 — fixes 4 broken edge functions that imported this module.

// Keys that should always be redacted from any object sent to LLMs.
const SENSITIVE_KEYS = new Set([
  'id',
  'uuid',
  'email',
  'phone',
  'phone_number',
  'mobile',
  'password',
  'password_hash',
  'token',
  'access_token',
  'refresh_token',
  'api_key',
  'ssn',
  'aadhaar',
  'pan',
  'credit_card',
  'card_number',
  'cvv',
  'date_of_birth',
  'dob',
  'address',
  'street_address',
  'pincode',
  'zip',
  'zip_code',
  'ip_address',
  'user_agent',
  'auth_id',
  'supabase_id',
]);

/**
 * Redacts known sensitive fields from an object.
 * Recursively walks nested objects and arrays.
 * @param obj - The object to redact
 * @returns A new object with sensitive fields replaced by '[REDACTED]'
 */
export function redactObject<T extends Record<string, unknown>>(obj: T): T {
  if (!obj || typeof obj !== 'object') return obj;

  const result: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(obj)) {
    const lowerKey = key.toLowerCase();
    if (SENSITIVE_KEYS.has(lowerKey)) {
      result[key] = '[REDACTED]';
    } else if (Array.isArray(value)) {
      result[key] = redactArray(value);
    } else if (value && typeof value === 'object') {
      result[key] = redactObject(value as Record<string, unknown>);
    } else {
      result[key] = value;
    }
  }
  return result as T;
}

/**
 * Redacts sensitive fields from all objects in an array.
 * @param arr - The array of objects to redact
 * @returns A new array with sensitive fields replaced by '[REDACTED]'
 */
export function redactArray<T extends Record<string, unknown>>(arr: T[]): T[] {
  if (!Array.isArray(arr)) return arr;
  return arr.map((item) => redactObject(item));
}

/**
 * Partially redacts a person's name — keeps first initial only.
 * e.g. "Ashwin Patel" → "A. [REDACTED]"
 * @param name - The full name to redact
 * @returns The redacted name
 */
export function redactName(name: string | null | undefined): string {
  if (!name || typeof name !== 'string') return '[UNKNOWN]';
  const trimmed = name.trim();
  if (trimmed.length === 0) return '[UNKNOWN]';
  const firstChar = trimmed.charAt(0).toUpperCase();
  return `${firstChar}. [REDACTED]`;
}
