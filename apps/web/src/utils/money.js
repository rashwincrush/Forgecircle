// Money helpers for INR formatting/parsing
// NOTE: This utility is INR-only. parseINR strips all non-digit characters,
// so it does not handle currency symbols, decimal separators, or non-INR formats.
// If multi-currency support is needed in the future, add a currency selector
// in the form and pass currency context to these helpers.

// Maximum salary value to prevent BigInt overflow (Postgres bigint max: 9223372036854775807)
// We use a practical max of 100 crores (1,000,000,000) for salary fields.
export const SALARY_MAX_VALUE = 1000000000;

export const parseINR = (input) => {
  if (input == null) return null;
  const digits = String(input).replace(/[^\d]/g, '');
  if (!digits) return null;
  const parsed = parseInt(digits, 10);
  return parsed;
};

/**
 * Validate that a salary value is non-negative and within safe bounds.
 * @param {string|number} input
 * @returns {{ valid: boolean, error: string|null }}
 */
export const validateSalary = (input) => {
  if (input == null || String(input).trim() === '') return { valid: true, error: null };
  const parsed = parseINR(input);
  if (parsed == null) return { valid: false, error: 'Enter a valid number.' };
  if (parsed < 0) return { valid: false, error: 'Salary cannot be negative.' };
  if (parsed > SALARY_MAX_VALUE) return { valid: false, error: `Salary cannot exceed ₹${SALARY_MAX_VALUE.toLocaleString('en-IN')}.` };
  return { valid: true, error: null };
};

export const formatINR = (n) => {
  if (n == null) return '';
  try {
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: 'INR',
      maximumFractionDigits: 0,
    }).format(n);
  } catch (_) {
    return `₹${Number(n).toLocaleString('en-IN')}`;
  }
};

export const formatCurrency = (cents, currency) => {
  if (cents == null) return '';
  const c = currency || 'INR';
  try {
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: c,
      maximumFractionDigits: 0,
    }).format(cents / 100);
  } catch (_) {
    return `${c} ${Number(cents / 100).toLocaleString('en-IN')}`;
  }
};
