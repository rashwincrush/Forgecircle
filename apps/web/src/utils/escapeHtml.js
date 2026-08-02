/**
 * HTML Escape Utility
 * ForgeRouter V4 — @SecurityAudit
 * Date: 2026-06-16
 *
 * Use for rendering user-generated content safely without dangerouslySetInnerHTML.
 */

const HTML_ESCAPE_MAP = {
  '&': '&amp;',
  '<': '&lt;',
  '>': '&gt;',
  '"': '&quot;',
  "'": '&#39;',
};

/**
 * Escape HTML special characters in a string.
 * @param {string|null|undefined} value
 * @returns {string}
 */
export function escapeHtml(value) {
  if (value == null) return '';
  return String(value).replace(/[&<>"']/g, (ch) => HTML_ESCAPE_MAP[ch] || ch);
}

/**
 * Strip HTML tags from a string (basic regex approach).
 * Use when you need plain text from potentially HTML-containing input.
 * @param {string|null|undefined} value
 * @returns {string}
 */
export function stripHtml(value) {
  if (value == null) return '';
  return String(value).replace(/<[^>]*>/g, '');
}
