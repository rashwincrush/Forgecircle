// _shared/pii.ts
// PII redaction helpers for Edge Functions.
// Ensures sensitive user data is not leaked to LLM providers.
// Created: 2026-07-13 — fixes 4 broken edge functions that imported this module.
// Updated: 2026-07-23 — Round 11: expanded PII keys + free-text PII pattern detection.

// Keys that should always be redacted from any object sent to LLMs.
const SENSITIVE_KEYS = new Set([
  // Identifiers
  'id',
  'uuid',
  'auth_id',
  'supabase_id',
  // Contact
  'email',
  'phone',
  'phone_number',
  'mobile',
  // Names (GDPR PII)
  'first_name',
  'last_name',
  'full_name',
  'name',
  'display_name',
  // Auth
  'password',
  'password_hash',
  'token',
  'access_token',
  'refresh_token',
  'api_key',
  'secret',
  'webhook_secret',
  // Government IDs
  'ssn',
  'aadhaar',
  'aadhaar_number',
  'pan',
  'pan_number',
  'passport',
  'driving_license',
  'voter_id',
  // Financial
  'credit_card',
  'card_number',
  'cvv',
  'bank_account',
  'ifsc_code',
  'account_number',
  // Personal
  'date_of_birth',
  'dob',
  'address',
  'street_address',
  'pincode',
  'zip',
  'zip_code',
  // URLs that may contain PII
  'linkedin_url',
  'github_url',
  'portfolio_url',
  'resume_url',
  'cv_url',
  // Technical
  'ip_address',
  'user_agent',
  // Messaging
  'telegram_chat_id',
  'telegram_username',
  'whatsapp_number',
]);

// Regex patterns for detecting PII in free text
const PII_PATTERNS: Array<{ pattern: RegExp; replacement: string }> = [
  // Email addresses
  { pattern: /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g, replacement: '[EMAIL]' },
  // Phone numbers (international + Indian formats)
  { pattern: /(\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3,4}[-.\s]?\d{4}/g, replacement: '[PHONE]' },
  // Aadhaar numbers (12 digits, may have spaces)
  { pattern: /\b\d{4}\s?\d{4}\s?\d{4}\b/g, replacement: '[AADHAAR]' },
  // PAN numbers (5 letters + 4 digits + 1 letter)
  { pattern: /\b[A-Z]{5}\d{4}[A-Z]\b/g, replacement: '[PAN]' },
  // Credit card numbers (13-19 digits, may have spaces/dashes)
  { pattern: /\b(?:\d[ -]*?){13,19}\b/g, replacement: '[CARD]' },
];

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

/**
 * Redacts PII patterns from free text (e.g., job descriptions, messages).
 * Detects emails, phone numbers, Aadhaar, PAN, and credit card numbers.
 * @param text - The free text to redact
 * @returns The text with PII patterns replaced by placeholders
 */
export function redactFreeText(text: string | null | undefined): string {
  if (!text || typeof text !== 'string') return '';
  let result = text;
  for (const { pattern, replacement } of PII_PATTERNS) {
    result = result.replace(pattern, replacement);
  }
  return result;
}
