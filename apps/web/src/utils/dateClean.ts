/**
 * Normalizes a date string to ISO format (YYYY-MM-DD).
 * Handles three input formats:
 *   1. YYYY-MM-DD (from <input type="date">) → returned as-is
 *   2. MM/DD/YYYY (legacy/manual entry)       → converted to YYYY-MM-DD
 *   3. DD/MM/YYYY (Indian format)             → converted to YYYY-MM-DD
 *   4. Already-ISO or other                   → returned as-is
 * For DD/MM vs MM/DD ambiguity: if first part > 12, treats as DD/MM.
 * @param v - Date string to normalize
 * @returns ISO date string (YYYY-MM-DD) or the original value if no match
 */
export const toISODate = (v: string) => {
  if (!v) return v;
  const trimmed = String(v).trim();

  // Already ISO format from date picker (YYYY-MM-DD) — pass through
  if (/^\d{4}-\d{2}-\d{2}$/.test(trimmed)) {
    return trimmed;
  }

  // YYYY/MM/DD → YYYY-MM-DD
  if (/^\d{4}\/\d{2}\/\d{2}$/.test(trimmed)) {
    return trimmed.replace(/\//g, '-');
  }

  // DD/MM/YYYY or MM/DD/YYYY format — convert to YYYY-MM-DD
  if (/^\d{2}\/\d{2}\/\d{4}$/.test(trimmed)) {
    const first = parseInt(trimmed.slice(0, 2), 10);
    const second = parseInt(trimmed.slice(3, 5), 10);
    // If first part > 12, it must be a day (DD/MM format)
    if (first > 12) {
      return `${trimmed.slice(6, 10)}-${trimmed.slice(3, 5)}-${trimmed.slice(0, 2)}`;
    }
    // If second part > 12, first must be month (MM/DD format)
    if (second > 12) {
      return `${trimmed.slice(6, 10)}-${trimmed.slice(0, 2)}-${trimmed.slice(3, 5)}`;
    }
    // Ambiguous — default to MM/DD (legacy behavior)
    return `${trimmed.slice(6, 10)}-${trimmed.slice(3, 5)}-${trimmed.slice(0, 2)}`;
  }

  // Unknown format — return as-is (caller should validate downstream)
  return trimmed;
};

/**
 * Check if a date string is in the past.
 * @param dateStr Date in YYYY-MM-DD or similar format
 * @returns boolean
 */
export const isPastDate = (dateStr: string): boolean => {
  if (!dateStr) return false;
  const iso = toISODate(String(dateStr).trim());
  const d = new Date(iso);
  if (isNaN(d.getTime())) return false;
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  return d < today;
};

/**
 * Check if a date is more than N years in the future.
 * @param dateStr Date string
 * @param years Number of years limit (default 5)
 * @returns boolean
 */
export const isTooFarFuture = (dateStr: string, years = 5): boolean => {
  if (!dateStr) return false;
  const iso = toISODate(String(dateStr).trim());
  const d = new Date(iso);
  if (isNaN(d.getTime())) return false;
  const maxFuture = new Date();
  maxFuture.setFullYear(maxFuture.getFullYear() + years);
  return d > maxFuture;
};
