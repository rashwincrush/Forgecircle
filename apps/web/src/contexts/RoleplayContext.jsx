/**
 * RoleplayContext.jsx — Manages founder roleplay state for the QA Cockpit.
 *
 * ARCHITECTURE (adapter pattern for future productization):
 * - Session swap uses the `founder-roleplay-swap` Edge Function (server-side)
 * - The Edge Function verifies the caller is platform_owner, then mints a
 *   session for the target persona via the Auth Admin API
 * - No passwords are ever sent to the client
 * - Original session stored in JS memory only (never persisted)
 * - Activity feed stored in memory + optionally logged to DB
 * - Persona definitions read from personas.config.js (not hardcoded)
 *
 * FLOW:
 * 1. Founder logs in normally as platform_owner (their real account)
 * 2. Opens Founder Cockpit → sees persona switcher
 * 3. Clicks a persona → startRoleplay(personaId)
 *    a. Save current session (access_token + refresh_token) in memory
 *    b. Call founder-roleplay-swap Edge Function with action='start'
 *    c. Edge Function verifies platform_owner server-side, mints session
 *    d. setSession() with returned tokens → app re-renders as test user
 *    e. Log activity: "Switched to [persona]"
 * 4. Founder tests workflows as that persona (real RLS, real data)
 * 5. Clicks "Exit Roleplay" → exitRoleplay()
 *    a. Call founder-roleplay-swap Edge Function with action='exit'
 *       (or restore locally from memory)
 *    b. setSession() with original tokens → app re-renders as platform_owner
 *    c. Discard test account tokens
 *    d. Log activity: "Exited roleplay"
 * 6. Activity feed shows full timeline of switches + actions
 *
 * SECURITY:
 * - Only platform_owner can start roleplay (checked in cockpit + context + Edge Function)
 * - Tokens held in a ref (memory only), never in localStorage/sessionStorage
 * - No passwords in client code — swap is server-side via service-role key
 * - RLS enforces naturally for the test account
 * - Audit trail written to admin_actions table by the Edge Function
 */

import React, { createContext, useContext, useState, useRef, useCallback, useEffect, useMemo } from 'react';
import { supabase } from '../utils/supabase';
import { useAuth } from './AuthContext';
import { usePermissions } from '../hooks/usePermissions';
import { PERSONAS, getPersonaById } from '../components/Founder/personas.config';
import { setRoleplayActive } from '../utils/emailService';
import logger from '../utils/logger';

const RoleplayContext = createContext(null);

export const useRoleplay = () => {
  const ctx = useContext(RoleplayContext);
  if (!ctx) return { isRoleplaying: false, activePersona: null, activityFeed: [], startRoleplay: () => {}, exitRoleplay: () => {}, logActivity: () => {} };
  return ctx;
};

// ─── Activity Feed Entry Types ─────────────────────────────────────────
export const ACTIVITY_TYPES = {
  ROLEPLAY_START: 'roleplay_start',
  ROLEPLAY_EXIT: 'roleplay_exit',
  ACTION: 'action',
  EMAIL_SENT: 'email_sent',
  NOTIFICATION_TRIGGERED: 'notification_triggered',
  ERROR: 'error',
};

// Max entries kept in memory (older ones are dropped)
const MAX_FEED_ENTRIES = 200;

export function RoleplayProvider({ children }) {
  const { user } = useAuth();
  const { isSuperAdmin } = usePermissions();

  // ── State ────────────────────────────────────────────────────────────
  const [isRoleplaying, setIsRoleplaying] = useState(false);
  const [activePersona, setActivePersona] = useState(null);
  const [activityFeed, setActivityFeed] = useState([]);
  const [switching, setSwitching] = useState(false);
  const [error, setError] = useState(null);

  // ── Refs (memory only, never persisted) ──────────────────────────────
  const originalSessionRef = useRef(null); // { access_token, refresh_token }
  const originalUserRef = useRef(null); // original user object from AuthContext

  // ── Activity Feed Helpers ────────────────────────────────────────────
  const logActivity = useCallback((type, message, metadata = {}) => {
    const entry = {
      id: `act_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
      type,
      message,
      timestamp: new Date().toISOString(),
      persona: activePersona?.id || null,
      metadata,
    };
    setActivityFeed((prev) => [entry, ...prev].slice(0, MAX_FEED_ENTRIES));
    logger.info(`[Roleplay] ${type}: ${message}`, metadata);
  }, [activePersona]);

  // ── Start Roleplay ───────────────────────────────────────────────────
  const startRoleplay = useCallback(async (personaId) => {
    if (switching) return;
    const persona = getPersonaById(personaId);
    if (!persona) {
      setError(`Unknown persona: ${personaId}`);
      return;
    }

    // Security: only platform super-admin can roleplay
    if (!isSuperAdmin) {
      setError('Only platform_owner can use Founder Roleplay');
      return;
    }

    setSwitching(true);
    setError(null);

    try {
      // 1. Save current session (only if not already roleplaying)
      if (!isRoleplaying) {
        const { data: sessionData } = await supabase.auth.getSession();
        if (sessionData?.session) {
          originalSessionRef.current = {
            access_token: sessionData.session.access_token,
            refresh_token: sessionData.session.refresh_token,
          };
          originalUserRef.current = { ...user };
        }
      }

      // 2. Call the server-side Edge Function to mint a session for the persona
      const { data: swapData, error: swapError } = await supabase.functions.invoke(
        'founder-roleplay-swap',
        {
          method: 'POST',
          body: {
            action: 'start',
            persona_email: persona.email,
          },
        }
      );

      if (swapError || !swapData?.access_token) {
        throw new Error(
          `Failed to swap to ${persona.email}. ` +
          `Ensure the founder-roleplay-swap Edge Function is deployed and test accounts are seeded. ` +
          `Error: ${swapError?.message || swapData?.error || 'unknown'}`
        );
      }

      // 3. Set the new session — app re-renders as the test persona
      const { error: setSessionError } = await supabase.auth.setSession({
        access_token: swapData.access_token,
        refresh_token: swapData.refresh_token,
      });

      if (setSessionError) {
        throw new Error(`Failed to set persona session: ${setSessionError.message}`);
      }

      // 4. Update roleplay state
      setIsRoleplaying(true);
      setActivePersona(persona);
      setRoleplayActive(true); // Enable email notification guard

      // 5. Log the switch (in-memory feed; Edge Function logs to admin_actions)
      logActivity(ACTIVITY_TYPES.ROLEPLAY_START, `Switched to ${persona.label}`, {
        persona: persona.id,
        role: persona.role,
        email: persona.email,
      });

      logger.info(`[Roleplay] Started roleplay as ${persona.label} (${persona.email})`);
    } catch (err) {
      logger.error('[Roleplay] Failed to start roleplay:', err);
      setError(err.message);
      logActivity(ACTIVITY_TYPES.ERROR, `Failed to switch to ${persona.label}: ${err.message}`);
    } finally {
      setSwitching(false);
    }
  }, [switching, isRoleplaying, isSuperAdmin, user, logActivity]);

  // ── Exit Roleplay ────────────────────────────────────────────────────
  const exitRoleplay = useCallback(async () => {
    if (switching || !isRoleplaying) return;

    setSwitching(true);
    setError(null);

    try {
      // 1. Restore original session from memory
      if (originalSessionRef.current) {
        // Try to log the exit via the Edge Function (best-effort audit trail)
        try {
          await supabase.functions.invoke('founder-roleplay-swap', {
            method: 'POST',
            body: {
              action: 'exit',
              original_access_token: originalSessionRef.current.access_token,
              original_refresh_token: originalSessionRef.current.refresh_token,
            },
          });
        } catch (auditErr) {
          // Audit logging is best-effort — don't block the exit
          logger.warn('[Roleplay] Failed to log exit via Edge Function:', auditErr);
        }

        // Restore the original session locally
        const { error: restoreError } = await supabase.auth.setSession({
          access_token: originalSessionRef.current.access_token,
          refresh_token: originalSessionRef.current.refresh_token,
        });

        if (restoreError) {
          throw new Error(`Failed to restore original session: ${restoreError.message}`);
        }
      }

      // 2. Log the exit (in-memory feed)
      logActivity(ACTIVITY_TYPES.ROLEPLAY_EXIT, `Exited roleplay (was: ${activePersona?.label})`);

      // 3. Clear roleplay state
      setIsRoleplaying(false);
      setActivePersona(null);
      setRoleplayActive(false); // Disable email notification guard

      // 4. Discard stored tokens
      originalSessionRef.current = null;
      originalUserRef.current = null;

      logger.info('[Roleplay] Exited roleplay, restored original session');
    } catch (err) {
      logger.error('[Roleplay] Failed to exit roleplay:', err);
      setError(err.message);
      logActivity(ACTIVITY_TYPES.ERROR, `Failed to exit roleplay: ${err.message}`);
    } finally {
      setSwitching(false);
    }
  }, [switching, isRoleplaying, activePersona, logActivity]);

  // ── Clear Activity Feed ──────────────────────────────────────────────
  const clearActivityFeed = useCallback(() => {
    setActivityFeed([]);
  }, []);

  // ── Auto-exit on page unload (safety) ────────────────────────────────
  useEffect(() => {
    const handleBeforeUnload = () => {
      // Can't do async here, but the session in memory is lost anyway
      // On next load, the founder will be logged in as the test account
      // (Supabase persists the last session). They can sign out and back in.
      // This is acceptable — the test account has limited permissions.
      if (isRoleplaying) {
        logger.warn('[Roleplay] Page unloading during roleplay — session may persist as test account');
      }
    };
    window.addEventListener('beforeunload', handleBeforeUnload);
    return () => window.removeEventListener('beforeunload', handleBeforeUnload);
  }, [isRoleplaying]);

  // ── Context Value ────────────────────────────────────────────────────
  const value = useMemo(() => ({
    isRoleplaying,
    activePersona,
    activityFeed,
    switching,
    error,
    personas: PERSONAS,
    startRoleplay,
    exitRoleplay,
    logActivity,
    clearActivityFeed,
    ACTIVITY_TYPES,
  }), [isRoleplaying, activePersona, activityFeed, switching, error, startRoleplay, exitRoleplay, logActivity, clearActivityFeed]);

  return (
    <RoleplayContext.Provider value={value}>
      {children}
    </RoleplayContext.Provider>
  );
}

export default RoleplayContext;
