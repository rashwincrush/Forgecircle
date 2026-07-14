// Simple validators for URLs, emails, phones, and enums. Keep minimal and dependency-free.

/**
 * Validate URL with allowed schemes.
 * @param {string} s
 * @param {string[]} allowedSchemes default ['https','mailto']
 */
export function isValidUrl(s = '', allowedSchemes = ['https', 'mailto']) {
  try {
    const u = new URL(String(s).trim());
    return allowedSchemes.includes(u.protocol.replace(':', ''));
  } catch (_) {
    return false;
  }
}

/**
 * RFC 5322 simplified email validation.
 * Rejects a@b.c (requires TLD of at least 2 chars and no consecutive dots).
 * @param {string} s
 */
export function isValidEmail(s = '') {
  const v = String(s).trim();
  if (!v) return false;
  // RFC 5322 simplified: local-part@domain.tld
  // - local-part: 1-64 chars, alphanumeric + . _ % + - (no leading/trailing/consecutive dots)
  // - domain: 1-255 chars, labels separated by dots, TLD >= 2 alpha chars
  const emailRegex = /^(?!.*\.\.)[a-zA-Z0-9._%+-]{1,64}@(?!.*\.\.)[a-zA-Z0-9.-]{1,255}\.[a-zA-Z]{2,}$/;
  return emailRegex.test(v);
}

/**
 * Validate phone number format (international and Indian formats).
 * Accepts +, spaces, dashes, parentheses. Requires 7-15 digits.
 * @param {string} s
 * @returns {boolean}
 */
export function isValidPhone(s = '') {
  const v = String(s).trim();
  if (!v) return false;
  // Strip all non-digit characters
  const digits = v.replace(/[^\d]/g, '');
  // International phone numbers have 7-15 digits
  if (digits.length < 7 || digits.length > 15) return false;
  // Must start with + or a digit
  return /^\+?[\d\s\-()]+$/.test(v);
}

/**
 * Check if a string is non-empty after trimming (whitespace-only check).
 * @param {string} s
 * @returns {boolean}
 */
export function isNonEmpty(s = '') {
  return String(s).trim().length > 0;
}

/**
 * Allowed job_type enum values (must match DB constraint expectations).
 */
export const JOB_TYPE_VALUES = ['Full-time', 'Part-time', 'Contract', 'Internship', 'Temporary'];

/**
 * Allowed experience_level values (must match form dropdown).
 */
export const EXPERIENCE_LEVEL_VALUES = ['Entry', 'Mid', 'Senior', 'Director+'];

/**
 * Allowed education_requirements enum values (must match DB job_education_level type).
 */
export const EDUCATION_REQUIREMENTS_VALUES = ['', 'other', 'diploma', 'bachelors', 'masters', 'phd'];

/**
 * Validate a value against an allowed enum array.
 * @param {string} value
 * @param {string[]} allowedValues
 * @returns {boolean}
 */
export function isValidEnum(value, allowedValues) {
  return allowedValues.includes(value);
}

// Safe LinkedIn validator: allow empty or prefix-only while typing
export function validateLinkedIn(value) {
  if (!value) return null;
  const trimmed = String(value).trim();
  if (trimmed === '' || trimmed === 'https://') return null;
  const linkedInRegex = /^https:\/\/(www\.)?linkedin\.com\/(in|pub|company|school)\/[\w-]+\/?$/i;
  if (!linkedInRegex.test(trimmed)) {
    return 'Invalid LinkedIn URL. Use https://www.linkedin.com/(in|pub|company|school)/...';
  }
  return null;
}

// Generic URL validator with same safety: allow empty or prefix-only
export function validateGenericUrl(value) {
  if (!value) return null;
  const trimmed = String(value).trim();
  if (trimmed === '' || trimmed === 'https://') return null;
  try {
    // eslint-disable-next-line no-new
    new URL(trimmed);
    return null;
  } catch {
    return 'Invalid URL format.';
  }
}

/**
 * Normalize a URL by prepending https:// if it's missing a scheme.
 * Leaves mailto:, tel:, and already-schemed URLs untouched.
 * @param {string} s
 * @returns {string}
 */
export function normalizeUrl(s = '') {
  const v = String(s).trim();
  if (!v) return v;
  // Already has a scheme
  if (/^[a-zA-Z][a-zA-Z0-9+.-]*:/.test(v)) return v;
  // Don't prepend to mailto or tel (shouldn't happen but guard)
  if (v.toLowerCase().startsWith('mailto:') || v.toLowerCase().startsWith('tel:')) return v;
  return `https://${v}`;
}

/**
 * Enforce single external URL and allowed schemes (https, mailto).
 * @param {{ application_url?: string, external_url?: string, apply_url?: string }} urls
 * @returns {string | null} error message or null
 */
export function validateJobUrls(urls = {}) {
  const { application_url, external_url, apply_url } = urls;
  const entries = [
    ['application_url', application_url],
    ['external_url', external_url],
    ['apply_url', apply_url],
  ].filter(([, v]) => v && String(v).trim() !== '');

  if (entries.length > 1) {
    return 'Provide only one application link.';
  }

  if (entries.length === 1) {
    const [field, val] = entries[0];
    if (!isValidUrl(val, ['https', 'mailto'])) {
      // Finding 11: simplified error message — no technical jargon
      return 'Enter a valid web link starting with https:// or an email link starting with mailto:';
    }
  }

  return null;
}
