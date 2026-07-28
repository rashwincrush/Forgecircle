/**
 * sessionSecurity.js — Defense-in-depth session security monitoring layer.
 *
 * P0-5: The Supabase JS SDK stores auth tokens in localStorage. While migrating
 * to httpOnly cookies is the ideal long-term fix, it requires a custom auth
 * server. This module provides defense-in-depth monitoring to detect and
 * respond to token tampering and suspicious storage events that could indicate
 * an XSS attack or unauthorized token manipulation.
 *
 * What this module does NOT do:
 *   - Does NOT remove or replace localStorage usage (Supabase SDK manages it)
 *   - Does NOT change the Supabase client creation logic
 *   - Does NOT provide the primary auth boundary (Supabase + RLS do that)
 *
 * What this module DOES:
 *   1. Periodically fingerprints the stored access token and compares it to a
 *      reference hash captured at session establishment. A mismatch indicates
 *      the token was modified outside the normal Supabase SDK flow.
 *   2. Listens for cross-tab `storage` events that modify auth-token keys.
 *      While legitimate sign-in/sign-out in another tab is normal, unexpected
 *      token writes from a tab that isn't performing an auth operation can
 *      indicate an XSS injection modifying tokens.
 *   3. On anomaly detection, forces a sign-out and surfaces a security warning
 *      so the user knows their session was terminated for security reasons.
 *
 * All checks are additive and fail-safe: if monitoring itself errors, it logs
 * a warning but does NOT disrupt the user's session (avoiding false lockouts).
 */

import { useEffect, useRef, useCallback, useState } from 'react';
import { fingerprintToken } from './authUtils';
import logger from './logger';

// ─── Constants ──────────────────────────────────────────────────────────────

/** Interval for periodic token-tampering checks (ms). */
const TAMPER_CHECK_INTERVAL_MS = 30_000; // 30 seconds

/** localStorage keys that the Supabase JS SDK uses to persist auth tokens.
 *  The SDK uses keys prefixed with `sb-` (e.g. `sb-<project-ref>-auth-token`). */
const SUPABASE_STORAGE_PREFIX = 'sb-';

/** sessionStorage key where we store the reference fingerprint of the token
 *  at session establishment. Using sessionStorage (not localStorage) keeps it
 *  tab-scoped and avoids cross-tab confusion. */
const REFERENCE_FINGERPRINT_KEY = 'fc_session_token_ref';

// ─── Core utilities ─────────────────────────────────────────────────────────

/**
 * Find the first localStorage key that looks like a Supabase auth token.
 * Returns the key name or null if none found.
 */
function findSupabaseTokenKey() {
  try {
    for (const key of Object.keys(window.localStorage)) {
      if (key.startsWith(SUPABASE_STORAGE_PREFIX) && key.includes('auth')) {
        return key;
      }
    }
  } catch (_) {
    // localStorage access can throw in restricted contexts (e.g. sandboxed iframes)
  }
  return null;
}

/**
 * Extract the access_token string from a Supabase localStorage entry.
 * The SDK stores either a JSON object with an `access_token` field or,
 * in older versions, the raw token string.
 */
function extractAccessTokenFromEntry(rawValue) {
  if (!rawValue || typeof rawValue !== 'string') return null;
  // Try JSON parse first (modern Supabase SDK format)
  try {
    const parsed = JSON.parse(rawValue);
    if (parsed && typeof parsed.access_token === 'string') {
      return parsed.access_token;
    }
    // Some entries nest the session under a `currentSession` key
    if (parsed?.currentSession?.access_token) {
      return parsed.currentSession.access_token;
    }
  } catch (_) {
    // Not JSON — treat the raw string as the token (legacy format)
    if (rawValue.split('.').length === 3) return rawValue;
  }
  return null;
}

/**
 * Read the current access token from localStorage (without going through the
 * Supabase SDK, so we can detect tampering that bypasses the SDK).
 */
function readStoredAccessToken() {
  const key = findSupabaseTokenKey();
  if (!key) return null;
  try {
    const raw = window.localStorage.getItem(key);
    return extractAccessTokenFromEntry(raw);
  } catch (_) {
    return null;
  }
}

/**
 * Compute and persist a reference fingerprint of the current token.
 * Called once when a session is established.
 */
export function captureReferenceFingerprint(accessToken) {
  if (!accessToken) return;
  const fp = fingerprintToken(accessToken);
  if (!fp) return;
  try {
    window.sessionStorage.setItem(REFERENCE_FINGERPRINT_KEY, fp);
  } catch (_) {
    // sessionStorage may be unavailable in some privacy modes
  }
}

/**
 * Clear the reference fingerprint (called on sign-out).
 */
export function clearReferenceFingerprint() {
  try {
    window.sessionStorage.removeItem(REFERENCE_FINGERPRINT_KEY);
  } catch (_) { /* ignore */ }
}

// ─── Tampering detection ────────────────────────────────────────────────────

/**
 * Compare the current stored token's fingerprint to the reference fingerprint
 * captured at session establishment. Returns true if tampering is detected.
 *
 * A mismatch means the token in localStorage was changed to a DIFFERENT token
 * without going through the normal Supabase auth flow (which would have
 * updated the reference fingerprint via captureReferenceFingerprint).
 *
 * Note: Legitimate token refreshes by the Supabase SDK will change the token.
 * To avoid false positives, the caller should re-capture the reference
 * fingerprint after a known-good refresh. This function is designed to be
 * called periodically; if a refresh happened, the caller updates the reference
 * before the next check.
 *
 * @param {string|null} knownGoodToken - optional: the token from the live
 *   Supabase session (supabase.auth.getSession()). If provided and it matches
 *   the stored token, we re-capture the reference and skip the check.
 * @returns {{ tampered: boolean, reason: string|null }}
 */
export function detectTokenTampering(knownGoodToken = null) {
  const storedToken = readStoredAccessToken();
  const refFp = (() => {
    try {
      return window.sessionStorage.getItem(REFERENCE_FINGERPRINT_KEY);
    } catch (_) {
      return null;
    }
  })();

  // No reference fingerprint yet — nothing to compare. Not an anomaly.
  if (!refFp) {
    return { tampered: false, reason: null };
  }

  // No stored token but we have a reference — token was deleted unexpectedly.
  if (!storedToken) {
    return { tampered: true, reason: 'auth_token_missing_from_storage' };
  }

  const storedFp = fingerprintToken(storedToken);

  // If a known-good token is provided (from the live SDK session), use it as
  // the source of truth. If the stored token matches the known-good token,
  // re-capture the reference (handles legitimate refreshes) and clear anomaly.
  if (knownGoodToken && typeof knownGoodToken === 'string') {
    const knownGoodFp = fingerprintToken(knownGoodToken);
    if (knownGoodFp && knownGoodFp === storedFp) {
      // Stored token matches the live SDK session — re-capture reference.
      captureReferenceFingerprint(knownGoodToken);
      return { tampered: false, reason: null };
    }
    // Stored token differs from the live SDK session token — possible tampering.
    return {
      tampered: true,
      reason: 'stored_token_mismatch_with_live_session',
    };
  }

  // No known-good token provided — compare stored token to reference fingerprint.
  if (storedFp && storedFp !== refFp) {
    return {
      tampered: true,
      reason: 'stored_token_fingerprint_changed',
    };
  }

  return { tampered: false, reason: null };
}

// ─── Storage event monitoring ───────────────────────────────────────────────

/**
 * Set up a listener for cross-tab `storage` events that modify Supabase auth
 * token keys. Returns a cleanup function.
 *
 * @param {(reason: string, event: StorageEvent) => void} onAnomaly - callback
 *   invoked when a suspicious storage modification is detected.
 * @returns {() => void} cleanup function that removes the listener.
 */
export function monitorStorageEvents(onAnomaly) {
  if (typeof window === 'undefined' || !window.addEventListener) {
    return () => { /* no-op in non-browser environments */ };
  }

  const handler = (event) => {
    // Only care about localStorage events (storage events fire for localStorage
    // changes in OTHER tabs/windows, not the current one).
    if (event.storageArea !== window.localStorage) return;

    // Only care about keys that look like Supabase auth tokens.
    if (!event.key || !event.key.startsWith(SUPABASE_STORAGE_PREFIX)) return;
    if (!event.key.includes('auth')) return;

    // A null newValue means the key was removed — that's normal for sign-out.
    if (event.newValue === null) {
      logger.log('[SessionSecurity] Auth token key removed in another tab (likely sign-out)');
      return;
    }

    // Extract the access token from the new value.
    const newToken = extractAccessTokenFromEntry(event.newValue);
    if (!newToken) return;

    // Compare to the reference fingerprint.
    let refFp = null;
    try {
      refFp = window.sessionStorage.getItem(REFERENCE_FINGERPRINT_KEY);
    } catch (_) { /* ignore */ }

    if (refFp) {
      const newFp = fingerprintToken(newToken);
      if (newFp && newFp !== refFp) {
        // The token was changed to a DIFFERENT token in another tab.
        // This can happen during a legitimate re-login, but if the user
        // didn't initiate a login in another tab, this is suspicious.
        logger.warn('[SessionSecurity] Auth token modified in another tab with a different token — potential XSS indicator');
        onAnomaly('cross_tab_token_replacement', event);
      } else {
        logger.log('[SessionSecurity] Auth token refreshed/updated in another tab (same fingerprint family)');
      }
    }
  };

  window.addEventListener('storage', handler);
  return () => {
    window.removeEventListener('storage', handler);
  };
}

// ─── Anomaly response ───────────────────────────────────────────────────────

/**
 * Force-clear the session on anomaly detection.
 *
 * This does NOT call supabase.auth.signOut() directly (to avoid a circular
 * dependency on the Supabase client). Instead, it:
 *   1. Removes all Supabase auth token keys from localStorage.
 *   2. Clears the reference fingerprint.
 *   3. Returns control to the caller (the hook) which calls signOut().
 *
 * @param {string} reason - the anomaly reason for logging/telemetry.
 * @returns {void}
 */
export function clearSessionOnAnomaly(reason) {
  logger.error(`[SessionSecurity] Session security anomaly detected — clearing session. Reason: ${reason}`);

  // Remove all Supabase auth token keys from localStorage.
  try {
    for (const key of Object.keys(window.localStorage)) {
      if (key.startsWith(SUPABASE_STORAGE_PREFIX)) {
        window.localStorage.removeItem(key);
      }
    }
    // Also clear legacy key
    window.localStorage.removeItem('supabase.auth.token');
  } catch (_) { /* ignore */ }

  // Clear the reference fingerprint.
  clearReferenceFingerprint();

  // Set a flag so the AuthContext knows the sign-out was security-triggered.
  try {
    window.sessionStorage.setItem('fc_security_signout_reason', reason);
  } catch (_) { /* ignore */ }
}

// ─── React hook ─────────────────────────────────────────────────────────────

/**
 * useSessionSecurityMonitor — React hook that sets up all session security
 * monitors for the current authenticated session.
 *
 * Call this inside the AuthProvider after a session is established. The hook
 * is a no-op when no session is present.
 *
 * @param {object} opts
 * @param {object|null} opts.session - the current Supabase session object.
 * @param {function} opts.signOut - the AuthContext signOut function to call
 *   on anomaly detection.
 * @returns {{ anomaly: string|null }} the last anomaly reason, if any.
 */
export function useSessionSecurityMonitor({ session, signOut }) {
  const [, setAnomaly, anomalyRef] = useStateRef(null);
  const signOutRef = useRef(signOut);
  const sessionRef = useRef(session);
  const intervalRef = useRef(null);

  // Keep refs in sync without re-triggering effects.
  useEffect(() => {
    signOutRef.current = signOut;
  }, [signOut]);

  useEffect(() => {
    sessionRef.current = session;
  }, [session]);

  // Capture reference fingerprint when a session is established.
  useEffect(() => {
    if (session?.access_token) {
      captureReferenceFingerprint(session.access_token);
    } else {
      clearReferenceFingerprint();
    }
  }, [session?.access_token]);

  // Set up periodic tampering checks + storage event listener.
  useEffect(() => {
    if (!session?.access_token) {
      // No session — ensure no monitors are running.
      if (intervalRef.current) {
        clearInterval(intervalRef.current);
        intervalRef.current = null;
      }
      return () => {};
    }

    const handleAnomaly = (reason) => {
      // Avoid duplicate anomaly handling.
      if (anomalyRef.current) return;
      setAnomaly(reason);
      clearSessionOnAnomaly(reason);
      // Call signOut to reset React state and redirect.
      try {
        signOutRef.current?.();
      } catch (err) {
        logger.error('[SessionSecurity] signOut failed after anomaly:', err);
      }
    };

    // Periodic tampering check.
    const runTamperCheck = () => {
      try {
        const liveToken = sessionRef.current?.access_token || null;
        const result = detectTokenTampering(liveToken);
        if (result.tampered) {
          handleAnomaly(result.reason);
        }
      } catch (err) {
        // Fail-safe: log but don't disrupt the session on monitoring errors.
        logger.warn('[SessionSecurity] Tamper check error (non-fatal):', err);
      }
    };

    intervalRef.current = setInterval(runTamperCheck, TAMPER_CHECK_INTERVAL_MS);

    // Cross-tab storage event listener.
    const cleanupStorageListener = monitorStorageEvents((reason) => {
      handleAnomaly(reason);
    });

    return () => {
      if (intervalRef.current) {
        clearInterval(intervalRef.current);
        intervalRef.current = null;
      }
      cleanupStorageListener();
    };
    // Re-run when session presence changes (not on every token refresh).
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [!!session?.access_token]);

  return { anomaly: anomalyRef.current };
}

// ─── Internal helper: useStateRef ───────────────────────────────────────────
// A tiny helper that combines useState + ref so we can read the latest value
// inside callbacks without re-triggering effects.

function useStateRef(initial) {
  const [state, setState] = useState(initial);
  const ref = useRef(initial);
  const set = useCallback((value) => {
    ref.current = value;
    setState(value);
  }, []);
  return [state, set, ref];
}
