/**
 * @fileoverview Shared DOMPurify configuration for consistent XSS protection.
 *
 * All dangerouslySetInnerHTML rendering must use one of these configs to
 * prevent configuration drift and ensure defense-in-depth.
 *
 * Security notes:
 * - `style` attribute is NOT allowed (CSS-based XSS vector)
 * - `SANITIZE_DOM` is explicitly enabled
 * - `FORBID_TAGS` includes script, iframe, object, embed, form
 * - `FORBID_ATTR` includes event handler attributes
 * - `ALLOW_DATA_ATTR` is false
 */

import DOMPurify from 'dompurify';

// Base forbidden tags/attrs applied to all configs
const FORBID_TAGS = ['script', 'iframe', 'object', 'embed', 'form', 'input', 'textarea', 'select', 'button', 'style', 'link', 'meta', 'base'];
const FORBID_ATTR = ['onerror', 'onload', 'onclick', 'onmouseover', 'onmouseout', 'onfocus', 'onblur', 'onchange', 'onsubmit', 'onreset', 'onabort', 'onkeydown', 'onkeyup', 'onkeypress', 'oninput', 'onselect', 'ontoggle', 'onanimationstart', 'onanimationend', 'onanimationiteration', 'ontransitionend', 'onpointerdown', 'onpointerup', 'onpointermove', 'onpointerover', 'onpointerout', 'onpointerenter', 'onpointerleave', 'onpointercancel', 'ontouchstart', 'ontouchend', 'ontouchmove', 'ontouchcancel', 'onwheel', 'onscroll', 'onresize', 'oncopy', 'oncut', 'onpaste', 'oncontextmenu', 'ondrag', 'ondragend', 'ondragenter', 'ondragleave', 'ondragover', 'ondragstart', 'ondrop'];

const BASE_CONFIG = {
  ALLOW_DATA_ATTR: false,
  SANITIZE_DOM: true,
  FORBID_TAGS,
  FORBID_ATTR,
};

/**
 * Config for rich content (news articles, announcements, email previews).
 * Allows tables, images, headings, and block formatting.
 */
export const RICH_CONTENT_CONFIG = {
  ...BASE_CONFIG,
  ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'b', 'i', 'u', 'a', 'ul', 'ol', 'li', 'span', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote', 'code', 'pre', 'img', 'table', 'thead', 'tbody', 'tr', 'th', 'td', 'hr', 'figure', 'figcaption'],
  ALLOWED_ATTR: ['href', 'target', 'rel', 'src', 'alt', 'class', 'width', 'height'],
};

/**
 * Config for messages and comments (no images, no tables).
 * Minimal formatting only — prevents rich content injection.
 */
export const MESSAGE_CONFIG = {
  ...BASE_CONFIG,
  ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'b', 'i', 'a', 'ul', 'ol', 'li', 'span', 'div', 'code', 'pre', 'blockquote'],
  ALLOWED_ATTR: ['href', 'target', 'rel', 'class'],
};

/**
 * Config for plain text sanitization (titles, excerpts, short fields).
 * Strips ALL HTML tags — output is pure text.
 */
export const PLAIN_TEXT_CONFIG = {
  ...BASE_CONFIG,
  ALLOWED_TAGS: [],
  ALLOWED_ATTR: [],
};

/**
 * Sanitize rich content (articles, announcements, email HTML).
 * @param {string} html
 * @returns {string}
 */
export function sanitizeRichContent(html) {
  if (!html) return '';
  return DOMPurify.sanitize(html, RICH_CONTENT_CONFIG);
}

/**
 * Sanitize message/comment content.
 * @param {string} html
 * @returns {string}
 */
export function sanitizeMessage(html) {
  if (!html) return '';
  return DOMPurify.sanitize(html, MESSAGE_CONFIG);
}

/**
 * Sanitize to plain text (strip all HTML).
 * @param {string} text
 * @returns {string}
 */
export function sanitizePlainText(text) {
  if (!text) return '';
  return DOMPurify.sanitize(text, PLAIN_TEXT_CONFIG);
}
