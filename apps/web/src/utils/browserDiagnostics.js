// Help & Feedback OS — Browser Diagnostics Utility
// Batch 1C: Captures only safe, non-PII browser info.
// Never captures tokens, cookies, localStorage, sessionStorage, form values, passwords, geolocation, or DOM.

/**
 * Collect safe browser diagnostics for support ticket creation.
 * All values are strings or numbers. No secrets.
 * @returns {{ userAgent: string, viewport: string, language: string, platform: string, route: string, timestamp: string }}
 */
export function collectBrowserDiagnostics() {
  const ua = typeof navigator !== 'undefined' ? navigator.userAgent : 'unknown';
  const lang = typeof navigator !== 'undefined' ? (navigator.language || 'unknown') : 'unknown';
  const plat = typeof navigator !== 'undefined' ? (navigator.platform || 'unknown') : 'unknown';
  const vw = typeof window !== 'undefined' ? window.innerWidth : 0;
  const vh = typeof window !== 'undefined' ? window.innerHeight : 0;
  const route = typeof window !== 'undefined' ? window.location.pathname : '/';

  return {
    userAgent: ua,
    viewport: `${vw}x${vh}`,
    language: lang,
    platform: plat,
    route: route,
    timestamp: new Date().toISOString(),
  };
}

/**
 * Safe JSON serialization for diagnostics.
 * Returns empty object if serialization fails.
 * @returns {Record<string, unknown>}
 */
export function getSafeDiagnostics() {
  try {
    const diag = collectBrowserDiagnostics();
    return JSON.parse(JSON.stringify(diag));
  } catch {
    return {};
  }
}
