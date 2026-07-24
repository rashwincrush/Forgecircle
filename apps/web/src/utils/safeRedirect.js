/**
 * @fileoverview Safe redirect utility to prevent open redirect attacks.
 * Validates that redirect URLs are relative paths or belong to allowed origins.
 * Use this instead of window.location.href = userInput patterns.
 *
 * Security: Only allows relative paths (starting with /) and same-origin URLs.
 * Blocks javascript:, data:, and external protocol URLs.
 */

import logger from './logger';

const ALLOWED_PROTOCOLS = ['http:', 'https:'];

/**
 * Safely redirects to a URL, preventing open redirect attacks.
 * @param {string} url - The URL to redirect to
 * @param {object} options - { allowedOrigins?: string[] }
 * @returns {boolean} True if redirect was performed, false if blocked
 */
export function safeRedirect(url, options = {}) {
  if (!url || typeof url !== 'string') return false;

  // Allow relative paths (must start with / but not //)
  if (url.startsWith('/') && !url.startsWith('//')) {
    window.location.href = url;
    return true;
  }

  try {
    const parsed = new URL(url, window.location.origin);

    // Block dangerous protocols
    if (!ALLOWED_PROTOCOLS.includes(parsed.protocol)) {
      logger.warn('[safeRedirect] Blocked non-HTTP protocol:', parsed.protocol);
      return false;
    }

    // Allow same-origin
    if (parsed.origin === window.location.origin) {
      window.location.href = parsed.href;
      return true;
    }

    // Allow explicitly whitelisted origins
    const allowedOrigins = options.allowedOrigins || [];
    if (allowedOrigins.includes(parsed.origin)) {
      window.location.href = parsed.href;
      return true;
    }

    logger.warn('[safeRedirect] Blocked external redirect:', parsed.origin);
    return false;
  } catch {
    logger.warn('[safeRedirect] Invalid URL:', url);
    return false;
  }
}

/**
 * Validates whether a URL is safe for redirect without performing the redirect.
 * @param {string} url - The URL to validate
 * @returns {boolean} True if the URL is safe for redirect
 */
export function isSafeRedirectUrl(url) {
  if (!url || typeof url !== 'string') return false;
  if (url.startsWith('/') && !url.startsWith('//')) return true;
  try {
    const parsed = new URL(url, window.location.origin);
    return ALLOWED_PROTOCOLS.includes(parsed.protocol) && parsed.origin === window.location.origin;
  } catch {
    return false;
  }
}
