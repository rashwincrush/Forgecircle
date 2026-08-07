/**
 * @fileoverview Text sanitization utilities for security
 * Prevents XSS and other injection attacks
 */

import DOMPurify from 'dompurify';

/**
 * Escapes HTML entities to prevent XSS
 * @param {string} text - Raw text to escape
 * @returns {string} Escaped text safe for HTML rendering
 */
export function escapeHtml(text) {
  if (!text || typeof text !== 'string') return '';

  const htmlEntities = {
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
    '/': '&#x2F;',
    '`': '&#x60;',
    '=': '&#x3D;',
  };

  return text.replace(/[&<>"'`=/]/g, (char) => htmlEntities[char]);
}

/**
 * Strips HTML tags from text
 * @param {string} html - HTML string to strip
 * @returns {string} Plain text without HTML tags
 */
export function stripHtml(html) {
  if (!html || typeof html !== 'string') return '';

  // Remove script tags and their content first
  let text = html.replace(/<script[^>]*>[\s\S]*?<\/script>/gi, '');

  // Remove style tags and their content
  text = text.replace(/<style[^>]*>[\s\S]*?<\/style>/gi, '');

  // Remove all other HTML tags
  text = text.replace(/<[^>]+>/g, '');

  // Decode HTML entities — P2-SEC: Use DOMPurify for safe entity decoding
  // instead of raw innerHTML which can execute in edge cases
  if (typeof DOMPurify !== 'undefined') {
    text = DOMPurify.sanitize(text, { ALLOWED_TAGS: [], ALLOWED_ATTR: [] });
  } else {
    // Fallback: manual entity decoding for common entities
    text = text
      .replace(/&amp;/g, '&')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&#39;/g, "'")
      .replace(/&#x27;/g, "'")
      .replace(/&nbsp;/g, ' ');
  }

  return text.trim();
}

/**
 * Sanitizes text for safe display (removes dangerous patterns)
 * @param {string} text - Text to sanitize
 * @returns {string} Sanitized text
 */
export function sanitizeText(text) {
  if (!text || typeof text !== 'string') return '';

  let sanitized = text;

  // Remove script tags
  sanitized = sanitized.replace(/<script[^>]*>[\s\S]*?<\/script>/gi, '');

  // Remove event handlers
  sanitized = sanitized.replace(/on\w+\s*=\s*["'][^"']*["']/gi, '');
  sanitized = sanitized.replace(/on\w+\s*=\s*[^\s>]+/gi, '');

  // Remove javascript: URLs
  sanitized = sanitized.replace(/javascript:/gi, '');

  // Remove data: URLs (potential XSS vector)
  sanitized = sanitized.replace(/data:/gi, '');

  // Remove vbscript: URLs
  sanitized = sanitized.replace(/vbscript:/gi, '');

  return sanitized.trim();
}

/**
 * Validates and sanitizes a URL
 * @param {string} url - URL to validate
 * @param {string[]} allowedSchemes - Allowed URL schemes
 * @returns {{ valid: boolean, url: string, error?: string }}
 */
export function sanitizeUrl(url, allowedSchemes = ['http', 'https', 'mailto']) {
  if (!url || typeof url !== 'string') {
    return { valid: true, url: '' }; // Empty is valid
  }

  const trimmed = url.trim();
  if (!trimmed) {
    return { valid: true, url: '' };
  }

  // Check for dangerous schemes
  // eslint-disable-next-line no-script-url
  const dangerousSchemes = ['javascript:', 'data:', 'vbscript:', 'file:'];
  for (const scheme of dangerousSchemes) {
    if (trimmed.toLowerCase().startsWith(scheme)) {
      return { valid: false, url: '', error: `URLs starting with ${scheme} are not allowed` };
    }
  }

  // Validate scheme
  const schemeMatch = trimmed.match(/^(\w+):/);
  if (schemeMatch) {
    const scheme = schemeMatch[1].toLowerCase();
    if (!allowedSchemes.includes(scheme)) {
      return {
        valid: false,
        url: '',
        error: `Only ${allowedSchemes.join(', ')} URLs are allowed`
      };
    }
  } else {
    // No scheme - assume https
    return { valid: true, url: `https://${trimmed}` };
  }

  return { valid: true, url: trimmed };
}

/**
 * Sanitizes job description for safe rendering
 * P1-SEC: Now uses DOMPurify instead of regex-based sanitization.
 * Regex-based HTML sanitization is fundamentally bypassable.
 * @param {string} description - Job description HTML/text
 * @returns {string} Sanitized description
 */
export function sanitizeJobDescription(description) {
  if (!description || typeof description !== 'string') return '';

  // P1-SEC: Use DOMPurify for robust XSS protection
  // Allow common formatting tags but strip all dangerous content
  // 'style' attribute removed — CSS-based XSS vector
  return DOMPurify.sanitize(description, {
    ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'b', 'i', 'u', 'ul', 'ol', 'li', 'a', 'span', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote', 'code', 'pre'],
    ALLOWED_ATTR: ['href', 'target', 'rel', 'class'],
    ALLOW_DATA_ATTR: false,
    SANITIZE_DOM: true,
    FORBID_TAGS: ['script', 'iframe', 'object', 'embed', 'form', 'style', 'link', 'meta'],
    FORBID_ATTR: ['onerror', 'onload', 'onclick', 'onmouseover', 'onfocus', 'onblur', 'onchange'],
  });
}

/**
 * Truncates text to a maximum length with ellipsis
 * @param {string} text - Text to truncate
 * @param {number} maxLength - Maximum length
 * @returns {string} Truncated text
 */
export function truncateText(text, maxLength = 200) {
  if (!text || typeof text !== 'string') return '';
  if (text.length <= maxLength) return text;

  // Try to break at a word boundary
  const truncated = text.slice(0, maxLength);
  const lastSpace = truncated.lastIndexOf(' ');

  if (lastSpace > maxLength * 0.8) {
    return truncated.slice(0, lastSpace) + '...';
  }

  return truncated + '...';
}

/**
 * Sanitizes user input for search queries
 * @param {string} query - Search query
 * @returns {string} Sanitized query
 */
export function sanitizeSearchQuery(query) {
  if (!query || typeof query !== 'string') return '';

  // Remove special characters that could be used for SQL injection
  // (Note: Supabase uses parameterized queries, but this is defense in depth)
  let sanitized = query.trim();

  // Remove null bytes
  sanitized = sanitized.replace(/\0/g, '');

  // Limit length
  if (sanitized.length > 200) {
    sanitized = sanitized.slice(0, 200);
  }

  return sanitized;
}

const sanitize = {
  escapeHtml,
  stripHtml,
  sanitizeText,
  sanitizeUrl,
  sanitizeJobDescription,
  truncateText,
  sanitizeSearchQuery,
};

export default sanitize;
