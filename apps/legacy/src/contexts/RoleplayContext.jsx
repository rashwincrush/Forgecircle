/**
 * RoleplayContext.jsx — Manages founder roleplay state for the QA Cockpit.
 *
 * ARCHITECTURE (adapter pattern for future productization):
 * - Session swap uses Supabase auth (signInWithPassword + setSession)
 * - Original session stored in JS memory only (never persisted)
 * - Activity feed stored in memory + optionally logged to DB
 * - Persona definitions read from personas.config.js (not hardcoded)
 *
 * FLOW:
 * 1. Founder logs in normally as super_admin (their real account)
 * 2. Opens Founder Cockpit → sees persona switcher
 * 3. Clicks a persona → startRoleplay(personaId)
 *    a. Save current session (access_token + refresh_token) in memory
 *    b. signInWithPassword(test account email + password)
 *    c. New session replaces current → app re-renders as test user
 *    d. Log activity: "Switched to [persona]"
 * 4. Founder tests workflows as that persona (real RLS, real data)
 * 5. Clicks "Exit Roleplay" → exitRoleplay()
 *    a. Restore original session from memory via setSession()
 *    b. Discard test account tokens
 *    c. Log activity: "Exited roleplay"
 * 6. Activity feed shows full timeline of switches + actions
 *
 * SECURITY:
 * - Only super_admin can start roleplay (checked in cockpit + context)
 * - Tokens held in a ref (memory only), never in localStorage/sessionStorage
 * - No service-role keys used — test accounts are normal authenticated users
 * - RLS enforces naturally for the test account
 */

import React, { createContext, useContext, useState, useRef, useCallback, useEffect } from 'react';
import { supabase } from '../utils/supabase';
import { useAuth } from './AuthContext';
import { PERSONAS, getPersonaById } from '../components/Founder/personas.config';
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
  const { user, getUserRole } = useAuth();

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

    // Security: only super_admin can roleplay
    const currentRole = getUserRole();
    if (currentRole !== 'super_admin') {
      setError('Only super_admin can use Founder Roleplay');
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

      // 2. Sign in as the test account
      const { data: signInData, error: signInError } = await supabase.auth.signInWithPassword({ // eslint-disable-line no-unused-vars
        email: persona.email,
        password: persona.password,
      });

      if (signInError) {
        throw new Error(
          `Failed to sign in as ${persona.email}. Ensure test accounts are seeded. ` +
          `Run: pnpm ts-node scripts/seed-founder-test-accounts.ts. ` +
          `Original error: ${signInError.message}`
        );
      }

      // 3. Update roleplay state
      setIsRoleplaying(true);
      setActivePersona(persona);

      // 4. Log the switch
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
  }, [switching, isRoleplaying, getUserRole, user, logActivity]);

  // ── Exit Roleplay ────────────────────────────────────────────────────
  const exitRoleplay = useCallback(async () => {
    if (switching || !isRoleplaying) return;

    setSwitching(true);
    setError(null);

    try {
      // 1. Restore original session
      if (originalSessionRef.current) {
        const { error: restoreError } = await supabase.auth.setSession({
          access_token: originalSessionRef.current.access_token,
          refresh_token: originalSessionRef.current.refresh_token,
        });

        if (restoreError) {
          throw new Error(`Failed to restore original session: ${restoreError.message}`);
        }
      }

      // 2. Log the exit
      logActivity(ACTIVITY_TYPES.ROLEPLAY_EXIT, `Exited roleplay (was: ${activePersona?.label})`);

      // 3. Clear roleplay state
      setIsRoleplaying(false);
      setActivePersona(null);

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
  const value = {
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
  };

  return (
    <RoleplayContext.Provider value={value}>
      {children}
    </RoleplayContext.Provider>
  );
}

export default RoleplayContext;
