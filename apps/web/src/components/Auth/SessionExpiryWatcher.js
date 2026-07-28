import { useEffect, useRef } from 'react';
import { getAuthSession, refreshAuthSession, signOutAuth } from '../../api/auth';
import { toast } from 'react-hot-toast';

/**
 * SessionExpiryWatcher
 *
 * Monitors the Supabase session token expiry and warns the user before it
 * expires. If the token refresh fails, the user is prompted to re-authenticate.
 *
 * Behavior:
 *   1. Polls session.expires_at every 60 seconds.
 *   2. When < 5 minutes remain, shows a warning toast (once).
 *   3. When the session expires and refresh fails, shows an error toast
 *      and redirects to /login after 3 seconds.
 *
 * This is the regular-user equivalent of the admin impersonation expiry banner.
 * It prevents silent failures when a token expires during use.
 */
export default function SessionExpiryWatcher() {
  const warnedRef = useRef(false);
  const redirectingRef = useRef(false);
  const lastActivityRef = useRef(Date.now());

  useEffect(() => {
    let interval = null;

    // P2-SEC: Track user activity for inactivity-based auto-logout
    const INACTIVITY_TIMEOUT_MS = 30 * 60 * 1000; // 30 minutes
    const resetActivity = () => { lastActivityRef.current = Date.now(); };
    const activityEvents = ['mousemove', 'keydown', 'click', 'scroll', 'touchstart'];
    activityEvents.forEach(evt => window.addEventListener(evt, resetActivity, { passive: true }));

    const checkSession = async () => {
      // P2-SEC: Check for inactivity — auto-logout after 30 minutes
      const inactiveMs = Date.now() - lastActivityRef.current;
      if (inactiveMs > INACTIVITY_TIMEOUT_MS) {
        const { session } = await getAuthSession();
        if (session && !redirectingRef.current) {
          redirectingRef.current = true;
          toast.error('You have been logged out due to inactivity.', {
            duration: 3000,
            id: 'inactivity-logout',
          });
          await signOutAuth();
          setTimeout(() => { window.location.href = '/login'; }, 3000);
        }
        return;
      }
      const { session } = await getAuthSession();
      if (!session) return;

      const expiresAt = session.expires_at; // Unix seconds
      if (!expiresAt) return;

      const nowSec = Math.floor(Date.now() / 1000);
      const remainingSec = expiresAt - nowSec;

      // Less than 5 minutes — show warning
      if (remainingSec > 0 && remainingSec < 300 && !warnedRef.current) {
        warnedRef.current = true;
        const mins = Math.ceil(remainingSec / 60);
        toast.warning(
          `Your session expires in ${mins} minute${mins > 1 ? 's' : ''}. Please save your work.`,
          { duration: 8000, id: 'session-expiry-warning' }
        );
      }

      // Session expired — try refresh, if fails, redirect
      if (remainingSec <= 0 && !redirectingRef.current) {
        redirectingRef.current = true;
        try {
          await refreshAuthSession();
        } catch {
          // refresh failed; fall through to redirect
        }
        const { session } = await getAuthSession();
        if (!session) {
          toast.error('Your session has expired. Please log in again.', {
            duration: 3000,
            id: 'session-expired',
          });
          setTimeout(() => {
            window.location.href = '/login';
          }, 3000);
        } else {
          // Refresh succeeded — reset warnings
          warnedRef.current = false;
          redirectingRef.current = false;
        }
      }

      // If session was refreshed and we have plenty of time, reset warning
      if (remainingSec > 300 && warnedRef.current) {
        warnedRef.current = false;
      }
    };

    // Check immediately and then every 60 seconds
    checkSession();
    interval = setInterval(checkSession, 60_000);

    return () => {
      if (interval) clearInterval(interval);
      activityEvents.forEach(evt => window.removeEventListener(evt, resetActivity));
    };
  }, []);

  return null;
}
