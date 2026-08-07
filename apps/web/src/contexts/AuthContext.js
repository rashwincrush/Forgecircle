import React, { createContext, useContext, useState, useEffect, useCallback, useMemo, useRef } from 'react';
import { useNavigate } from 'react-router-dom';

import { supabase, mapOAuthToProfileData, onPostgresChangesOnce } from '../utils/supabase';
import { upsertMyProfileFillOnly } from '../services/profile';
import { filterUserEditableProfileFields } from '../lib/profileFields';
import {
  getEffectiveRole,
  getEffectiveTenantRole,
  getEffectivePlatformRole,
} from '../utils/roleRouting';
import { isAdminLevelUser, ADMIN_LIKE_PERMISSIONS as CANONICAL_ADMIN_LIKE_PERMS } from '../utils/capabilityAdapter';
import { hasPermission as checkCanonicalPermission } from '../utils/legacyPermissionAdapter';
import logger from '../utils/logger';
import { initPushNotifications } from '../utils/pushNotificationManager';
// P1-4: Pure auth utilities extracted to utils/authUtils.js to reduce AuthContext size
import {
  fingerprintToken,
  extractSessionId,
  extractJwtExpiry,
  PREVIEW_MOCK_PERMISSIONS,
} from '../utils/authUtils';
// P0-5: Defense-in-depth session security monitoring (token tampering + storage events)
import { useSessionSecurityMonitor } from '../utils/sessionSecurity';

const isDevRuntime = process.env.NODE_ENV === 'development';

// FC-SEC-P1: Hard-block dev auth bypass in production builds.
// Even if isDevRuntime somehow evaluates true in a prod build (misconfigured build pipeline),
// this Vite-injected constant is statically replaced at build time and cannot be bypassed at runtime.
const isProdBuild = import.meta.env.PROD === true;


const AuthContext = createContext({});

/**
 * TECH DEBT (FE-005): Components should use useAuth() instead of calling
 * supabase.auth.getUser() directly. There are currently 55+ instances
 * of direct auth.getUser() calls across the codebase that should be
 * centralized through AuthContext to prevent race conditions and
 * unnecessary network requests.
 */
export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};

// Store auth session in window to persist across React renders
if (!window.ALUMNI_AUTH) {
  window.ALUMNI_AUTH = {
    initialized: false,
    profileFetched: null,
    currentUserId: null,
    authInProgress: false, // Track auth operations to prevent race conditions
    lastAuthEvent: null,   // Track last auth event type
    initTime: Date.now()   // Track when auth was initialized
  };
}

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [profile, setProfile] = useState(null);
  const [loading, setLoading] = useState(true);
  const [session, setSession] = useState(null);
  const [rejectionStatus, setRejectionStatus] = useState({ isRejected: false, reason: null });
  const [approvalFlags, setApprovalFlags] = useState(null);
  const [devBypassActive, setDevBypassActive] = useState(false);
  // Canonical authorization context from forge.get_app_context() and forge.get_my_permissions()
  const [appContext, setAppContext] = useState(null);
  const [canonicalPermissions, setCanonicalPermissions] = useState([]);
  // P0 fix (FE-003): Use React Router navigate for non-auth-state redirects
  const navigate = useNavigate();
  // Use refs that survive hot reloads but also window.ALUMNI_AUTH for strict mode
  const initializedRef = useRef(window.ALUMNI_AUTH.initialized);
  const profileFetchedRef = useRef(window.ALUMNI_AUTH.profileFetched);
  // Track in-flight approval flag RPC to prevent double-set (sync + async)
  // which causes an extra render cycle and visible flicker in conditional banners.
  const approvalRpcInFlightRef = useRef(false);

  const fetchUserProfile = useCallback(async (userId, force = false) => {
    // If no userId, exit early
    if (!userId) {
      logger.log('No userId provided to fetchUserProfile');
      setProfile(null);
      setLoading(false);
      return;
    }

    // Check if another auth operation is in progress to prevent race conditions
    if (window.ALUMNI_AUTH.authInProgress) {
      logger.log(`Auth operation already in progress, deferring fetch for userId: ${userId}`);
      // We'll set a flag to indicate this was attempted
      window.ALUMNI_AUTH.pendingFetch = userId;
      return;
    }

    // CRITICAL: Detect when user ID changes during session
    const previousUserId = window.ALUMNI_AUTH.currentUserId;
    if (previousUserId && previousUserId !== userId) {
      logger.log(`⚠️ User ID changed from ${previousUserId} to ${userId}, resetting auth state`);
      // Clear all state before proceeding with new user
      setProfile(null);
    }

    // Prevent multiple fetches for the same user
    if (profileFetchedRef.current === userId && !force) {
      logger.log(`Profile already fetched for userId: ${userId}, skipping fetch`);
      return;
    }

    logger.log(`Fetching profile for userId: ${userId}`);

    // Begin loading: callers (e.g. ProtectedRoute) must wait for the profile to resolve
    // before making access decisions like onboarding redirects.
    // IMPORTANT: Only toggle loading=true on the FIRST fetch for a user, not on
    // force refreshes (e.g. realtime updates). Toggling loading on force refreshes
    // causes the entire app to flip back to loading state and unmount dashboards,
    // producing visible flickering. Realtime refreshes must be silent.
    if (!force) {
      setLoading(true);
    }

    // Set operation in progress flag to prevent race conditions
    window.ALUMNI_AUTH.authInProgress = true;

    // Store in both ref and window for Strict Mode and HMR survival
    profileFetchedRef.current = userId;
    window.ALUMNI_AUTH.profileFetched = userId;
    window.ALUMNI_AUTH.currentUserId = userId;

    try {
      // Fetch canonical authorization context (SSOT: platform/tenant memberships).
      // The profiles.role column was dropped as part of SSOT migration.
      // get_app_context() is the sole source of truth for roles and permissions.
      try {
        const { data: ctxData } = await supabase.schema('public').rpc('get_app_context');
        if (ctxData) {
          setAppContext(ctxData);
        }
      } catch (ctxErr) {
        logger.warn('get_app_context not available during profile fetch:', ctxErr);
      }

      // P0 CLS fix: use SECURITY DEFINER RPC for self-profile fetch.
      // select('*') on profiles fails because CLS revoked SELECT on sensitive columns.
      const { data: rpcData, error } = await supabase
        .schema('public').rpc('get_my_profile_full');
      let profileData = Array.isArray(rpcData) ? rpcData[0] : rpcData;

      if (error) throw error;

      // T1-F011 FIX: Guard against race condition — if user ID changed during
      // async fetch, don't set state for the stale user.
      if (window.ALUMNI_AUTH.currentUserId !== userId) {
        logger.log(`Profile fetch stale: user changed from ${userId} to ${window.ALUMNI_AUTH.currentUserId}, discarding`);
        return;
      }

      // Debug what we actually got
      logger.log('Profile fetch result:', { profileData, hasData: !!profileData, dataKeys: profileData ? Object.keys(profileData) : 'null' });

      // Check rejection status using canonical lifecycle_status
      if (profileData && profileData.lifecycle_status === 'rejected') {
        logger.log('User account is rejected');
        setRejectionStatus({ isRejected: true });
        setProfile(null); // No profile data for rejected users
        setApprovalFlags({ approvalStatus: 'rejected', isFullyApproved: false });
      } else if (profileData) {
        logger.log('Profile fetched successfully:', profileData);
        setProfile(profileData);
        // Synchronously set approval flags from profile to prevent the
        // permission gap that causes ProtectedRoute to deny access.
        const lifecycleStatus = profileData.lifecycle_status || 'pending';
        setApprovalFlags({
          approvalStatus: lifecycleStatus || null,
          isFullyApproved: lifecycleStatus === 'active',
        });
      } else {
        // No profile exists - create a seed row from auth metadata as a fallback
        logger.log('No profile found for user; attempting to create from auth metadata');
        try {
          const { data: authData } = await supabase.auth.getUser();
          const u = authData?.user;
          if (u?.id === userId) {
            const md = u.user_metadata || {};
            const seed = {
              id: u.id,
              email: u.email,
              first_name: md.first_name || null,
              last_name: md.last_name || null,
              phone: md.phone || null,
              graduation_year: md.graduation_year ? Number(md.graduation_year) : null,
              expected_graduation_year: md.expected_graduation_year ? Number(md.expected_graduation_year) : null,
              degree_code: md.degree_code || null,
              department_id: md.department_id || null,
              company_name: md.company_name || null,
              current_job_title: md.current_job_title || md.job_title || null,
              location: md.location || null,
              avatar_url: md.avatar_url || md.avatar || null,
            };
            const sanitized = Object.fromEntries(Object.entries(seed).filter(([, v]) => v !== undefined));
            const safePayload = filterUserEditableProfileFields(sanitized);
            // P0 CLS fix: upsert without .select() (RETURNING fails on sensitive columns)
            let { error: createErr } = await supabase
              .schema('public').from('profiles')
              .upsert(safePayload);
            let created = null;
            if (!createErr) {
              // Re-fetch via RPC to get full row including sensitive columns
              const { data: refetched } = await supabase.schema('public').rpc('get_my_profile_full');
              created = Array.isArray(refetched) ? refetched[0] : refetched;
            }
            if (createErr) {
              const msg = String(createErr.message || createErr);
              logger.warn('Failed to create profile from auth metadata:', msg);
              // Retry without FK-prone fields
              try {
                const minimal = { ...safePayload };
                delete minimal.degree_code;
                delete minimal.department_id;
                const minimalSafe = filterUserEditableProfileFields(minimal);
                const { error: retryErr } = await supabase
                  .schema('public').from('profiles')
                  .upsert(minimalSafe);
                if (!retryErr) {
                  // Re-fetch via RPC to get full row
                  const { data: refetched } = await supabase.schema('public').rpc('get_my_profile_full');
                  created = Array.isArray(refetched) ? refetched[0] : refetched;
                }
                if (created) {
                  logger.log('Created minimal profile after FK retry');
                  setProfile(created);
                  const approvalStatus = created?.lifecycle_status || 'pending';
                  setApprovalFlags({
                    approvalStatus: approvalStatus || null,
                    isFullyApproved: approvalStatus === 'approved',
                  });
                } else {
                  setProfile(null);
                  setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
                }
              } catch (retryErr) {
                logger.warn('Profile seed retry failed:', retryErr);
                setProfile(null);
              }
            } else {
              logger.log('Created profile from auth metadata');
              setProfile(created || null);
              const approvalStatus = created?.lifecycle_status || 'pending';
              setApprovalFlags({
                approvalStatus: approvalStatus || null,
                isFullyApproved: approvalStatus === 'approved',
              });
            }
          } else {
            setProfile(null);
            setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
          }
        } catch (seedErr) {
          logger.warn('Error during profile seed creation:', seedErr);
          setProfile(null);
          setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
        }
      }

      // Fetch canonical authorization context from the forge target schema.
      // This is the only authorization source; there is no profile.role fallback.
      if (userId) {
        try {
          const { data: ctxData, error: ctxErr } = await supabase.schema('public').rpc('get_app_context');
          if (!ctxErr && ctxData) {
            setAppContext(ctxData);
          } else if (ctxErr) {
            logger.warn('get_app_context error:', ctxErr.message);
          }
        } catch (ctxErr) {
          logger.warn('get_app_context not available:', ctxErr);
        }
        try {
          const { data: permsData, error: permsErr } = await supabase.schema('public').rpc('get_my_permissions');
          if (!permsErr && permsData) {
            // Handle both response formats:
            // - Array: [{permission_name: "..."}, ...]  (local/dev)
            // - Object: {permissions: ["..."], ...}     (production)
            let perms = [];
            if (Array.isArray(permsData)) {
              perms = permsData.map((r) => r.permission_name).filter(Boolean);
            } else if (Array.isArray(permsData?.permissions)) {
              perms = permsData.permissions.filter(Boolean);
            }
            if (perms.length > 0) {
              setCanonicalPermissions(perms);
            }
          } else if (permsErr) {
            logger.warn('get_my_permissions error:', permsErr.message);
          }
        } catch (permsErr) {
          logger.warn('get_my_permissions not available:', permsErr);
        }
      }
    } catch (error) {
      // Aborted fetch promises (page unload/navigation) surface as TypeError / "Failed to fetch".
      // Treat them as transient warnings rather than critical errors, and skip the seed fallback.
      const errorMessage = String(error?.message || error || '').toLowerCase();
      const isAbortLike =
        error instanceof TypeError ||
        errorMessage.includes('failed to fetch') ||
        errorMessage.includes('abort') ||
        errorMessage.includes('networkerror');

      if (isAbortLike) {
        logger.warn('Profile fetch aborted or transient network error, skipping seed fallback:', error?.message || error);
        setProfile(null);
        setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
      } else {
        logger.error('Error fetching profile:', error);
        // Fallback: attempt to create a minimal profile row for the current user
        try {
          const { data: authData } = await supabase.auth.getUser();
          const u = authData?.user;
          if (u?.id === userId) {
            const md = u.user_metadata || {};
            const seed = {
              id: u.id,
              email: u.email,
              first_name: md.first_name || null,
              last_name: md.last_name || null,
              location: md.location || null,
              avatar_url: md.avatar_url || md.avatar || null,
              created_at: new Date().toISOString(),
            };
            const sanitized = Object.fromEntries(Object.entries(seed).filter(([, v]) => v !== undefined));
            const safePayload = filterUserEditableProfileFields(sanitized);
            // P0 CLS fix: upsert without .select(), then re-fetch via RPC
            const { error: upsertErr } = await supabase
              .schema('public').from('profiles')
              .upsert(safePayload);
            let created = null;
            if (!upsertErr) {
              const { data: refetched } = await supabase.schema('public').rpc('get_my_profile_full');
              created = Array.isArray(refetched) ? refetched[0] : refetched;
            }
            if (created) {
              logger.log('Created minimal profile after fetch error');
              setProfile(created);
              const lifecycleStatus = created?.lifecycle_status || 'pending';
              setApprovalFlags({
                approvalStatus: lifecycleStatus || null,
                isFullyApproved: lifecycleStatus === 'active',
              });
            } else {
              setProfile(null);
              setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
            }
          } else {
            setProfile(null);
            setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
          }
        } catch (seedErr) {
          logger.warn('Profile seed after error failed:', seedErr);
          setProfile(null);
          setApprovalFlags({ approvalStatus: null, isFullyApproved: false });
        }
      }
    } finally {
      // Clear auth operation flag to allow subsequent operations
      window.ALUMNI_AUTH.authInProgress = false;

      // Check for any pending fetch operations that were deferred
      if (window.ALUMNI_AUTH.pendingFetch && window.ALUMNI_AUTH.pendingFetch !== userId) {
        const pendingUserId = window.ALUMNI_AUTH.pendingFetch;
        logger.log(`Processing deferred profile fetch for userId: ${pendingUserId}`);
        window.ALUMNI_AUTH.pendingFetch = null;
        // Schedule the deferred fetch after a small delay to avoid state conflicts
        setTimeout(() => fetchUserProfile(pendingUserId), 50);
      }

      // Only clear loading if we set it (i.e. not a force refresh).
      // Force refreshes (realtime) don't toggle loading, so don't clear it here
      // either — otherwise we'd clear a loading state set by another operation.
      if (!force) {
        setLoading(false);
      }
    }
  }, []);

  const computeApprovalFlagsFromProfile = useCallback((p) => {
    if (!p) {
      return { approvalStatus: null, isFullyApproved: false };
    }
    const lifecycleStatus = p.lifecycle_status || 'pending';
    return {
      approvalStatus: lifecycleStatus || null,
      isFullyApproved: lifecycleStatus === 'active',
    };
  }, []);

  const refreshApprovalFlags = useCallback(
    async (userId) => {
      if (!userId) {
        setApprovalFlags(null);
        return;
      }
      approvalRpcInFlightRef.current = true;
      try {
        const { data, error } = await supabase.schema('public').rpc('get_current_user_flags');
        if (error) {
          logger.warn('get_current_user_flags failed, falling back to profile fields:', error);
          setApprovalFlags(computeApprovalFlagsFromProfile(profile));
          return;
        }
        const row = Array.isArray(data) ? data[0] : data;
        if (!row) {
          setApprovalFlags(computeApprovalFlagsFromProfile(profile));
          return;
        }
        setApprovalFlags({
          approvalStatus: row.lifecycle_status || null,
          isFullyApproved: !!row.is_fully_approved,
        });
      } catch (err) {
        logger.warn('get_current_user_flags threw, falling back to profile fields:', err);
        setApprovalFlags(computeApprovalFlagsFromProfile(profile));
      } finally {
        approvalRpcInFlightRef.current = false;
      }
    },
    [profile, computeApprovalFlagsFromProfile]
  );

  const signOut = useCallback(async () => {
    logger.log('Signing out user');

    // Dev bypass: set flag to '0' and reset state without touching Supabase
    // FC-SEC-P1: Hard-block in production builds via isProdBuild check.
    if (!isProdBuild && isDevRuntime && localStorage.getItem('FC_DEV_BYPASS_AUTH') === '1') {
      localStorage.setItem('FC_DEV_BYPASS_AUTH', '0');
      setProfile(null);
      setUser(null);
      setSession(null);
      setApprovalFlags(null);
      profileFetchedRef.current = null;
      window.ALUMNI_AUTH.profileFetched = null;
      window.ALUMNI_AUTH.currentUserId = null;
      window.ALUMNI_AUTH.authInProgress = false;
      setLoading(false);
      // Intentional full page reload on logout — clears all in-memory auth state for security
      window.location.href = '/logged-out';
      return;
    }

    // Record the current session ID before clearing state
    const currentAccessToken = session?.access_token;
    const sessionId = extractSessionId(currentAccessToken);
    const jwtExp = extractJwtExpiry(currentAccessToken);
    const expiresAt = jwtExp ? new Date(jwtExp * 1000).toISOString() : null;

    // P2 fix: Record session revocation server-side BEFORE clearing state.
    // This ensures the session is durably revoked even if the signOut()
    // network call fails or localStorage is cleared.
    if (sessionId) {
      try {
        await supabase.rpc('revoke_my_session', {
          p_session_id: sessionId,
          p_expires_at: expiresAt,
        });
      } catch (revErr) {
        logger.warn('revoke_my_session RPC failed (continuing with client-side signOut):', revErr);
      }
    }

    // Reset all auth state
    setProfile(null);
    setUser(null);
    setSession(null);
    setApprovalFlags(null);

    // Clear stored auth data
    profileFetchedRef.current = null;
    window.ALUMNI_AUTH.profileFetched = null;
    window.ALUMNI_AUTH.currentUserId = null;
    window.ALUMNI_AUTH.authInProgress = false; // Clear any stuck flags
    window.ALUMNI_AUTH.lastSessionId = null;   // Clear session tracking

    // P3 fix: Use scope: 'local' to sign out only this device's session,
    // not all sessions across all devices. The server-side revoked_sessions
    // table provides durable revocation regardless of scope.
    await supabase.auth.signOut({ scope: 'local' });

    // Clear any legacy localStorage items
    window.localStorage.removeItem('supabase.auth.token');
    for (const key in window.localStorage) {
      if (key.startsWith('sb-')) {
        window.localStorage.removeItem(key);
      }
    }

    // P3 fix: Keep localStorage fingerprint as a fast client-side fallback,
    // but the server-side is_session_revoked check is the primary mechanism.
    if (currentAccessToken) {
      const fingerprint = fingerprintToken(currentAccessToken);
      if (fingerprint) {
        const loggedOutSessions = JSON.parse(localStorage.getItem('alumni_logged_out_sessions') || '[]');
        loggedOutSessions.push({
          id: fingerprint,
          timestamp: Date.now()
        });
        // Keep only the last 5 sessions to prevent localStorage bloat
        while (loggedOutSessions.length > 5) {
          loggedOutSessions.shift();
        }
        localStorage.setItem('alumni_logged_out_sessions', JSON.stringify(loggedOutSessions));
      }
    }

    // Redirect to the dedicated logout confirmation page
    // Intentional full page reload on logout — clears all in-memory auth state for security
    window.location.href = '/logged-out';
  }, [session]);

  // P0-5: Defense-in-depth session security monitor.
  // Sets up periodic token-tampering checks and cross-tab storage event
  // monitoring. On anomaly detection, calls signOut() and surfaces a warning.
  // This is additive — it does NOT replace Supabase auth or RLS, and it does
  // NOT modify localStorage usage (the Supabase SDK manages that internally).
  const { anomaly: sessionSecurityAnomaly } = useSessionSecurityMonitor({
    session,
    signOut,
  });

  // Surface a security warning to the user when an anomaly is detected.
  useEffect(() => {
    if (sessionSecurityAnomaly) {
      logger.error(`[AuthContext] Session security anomaly: ${sessionSecurityAnomaly}`);
      // Set a visible warning via a global flag that UI banners can read.
      try {
        window.sessionStorage.setItem('fc_security_warning', sessionSecurityAnomaly);
      } catch (_) { /* ignore */ }
    }
  }, [sessionSecurityAnomaly]);

  const updateProfile = useCallback(async (updates) => {
    if (!user) throw new Error('No authenticated user');

    const updatesToApply = filterUserEditableProfileFields({
      ...updates,
      updated_at: new Date().toISOString()
    });

    // P0 CLS fix: update without .select() (RETURNING fails on sensitive columns)
    const { error } = await supabase
      .schema('public').from('profiles')
      .update(updatesToApply)
      .eq('id', user.id);

    if (error) throw error;

    // Re-fetch via RPC to get full updated row including sensitive columns
    const { data: rpcData, error: refetchErr } = await supabase
      .schema('public').rpc('get_my_profile_full');
    const data = Array.isArray(rpcData) ? rpcData[0] : rpcData;

    if (refetchErr) {
      logger.warn('Re-fetch after update failed, falling back to fetchUserProfile:', refetchErr);
    }

    // FIX: Immediately update local profile state for instant UI feedback
    if (data) {
      setProfile(prevProfile => ({
        ...prevProfile,
        ...data
      }));

      // If avatar_url was updated, also update user object
      if (data.avatar_url) {
        setUser(prevUser => ({
          ...prevUser,
          avatar: data.avatar_url,
          avatar_url: data.avatar_url
        }));
      }
    }

    // Re-fetch profile to ensure consistency
    await fetchUserProfile(user.id);
    return data;
  }, [user, fetchUserProfile]);

  /**
   * Handle OAuth profile data by mapping provider data and updating profile
   */
  const handleOAuthProfileData = async (userData, provider) => {
    if (!userData || !provider) return;

    try {
      // Map OAuth data to profile fields
      const mappedData = mapOAuthToProfileData(provider, userData);
      logger.log('Mapped OAuth profile data:', mappedData);

      if (Object.keys(mappedData).length > 0) {
        // P0 CLS fix: fetch self-profile via SECURITY DEFINER RPC
        const { data: rpcData } = await supabase
          .schema('public').rpc('get_my_profile_full');
        const existingProfile = Array.isArray(rpcData) ? rpcData[0] : rpcData;

        if (existingProfile) {
          // Update existing profile with OAuth data
          // Only update fields that aren't already set
          const updatesNeeded = {};

          Object.entries(mappedData).forEach(([key, value]) => {
            // Only update if the field is empty or null in the existing profile
            if (value && (!existingProfile[key] || existingProfile[key] === '')) {
              updatesNeeded[key] = value;
            }
          });

          if (Object.keys(updatesNeeded).length > 0) {
            logger.log('Updating profile with OAuth data:', updatesNeeded);
            await updateProfile(updatesNeeded);
          } else {
            logger.log('No profile updates needed from OAuth data');
          }
        }
      }
    } catch (error) {
      logger.error('Error handling OAuth profile data:', error);
    }
  };

  // Centralized timeout management
  const timeoutRef = useRef({
    emergency: null,
    safety: null
  });

  // Helper to clear all timeouts safely
  const clearAllTimeouts = useCallback(() => {
    Object.keys(timeoutRef.current).forEach(key => {
      if (timeoutRef.current[key]) {
        clearTimeout(timeoutRef.current[key]);
        timeoutRef.current[key] = null;
      }
    });
  }, []);

  // ─────────────────────────────────────────────────────────────────────
  // DEV-ONLY AUTH BYPASS
  // Auto-activates in the development runtime.
  // In production builds, DEV is false so this never runs.
  // To force-disable in dev: set localStorage `FC_DEV_BYPASS_AUTH` = '0'.
  // Seeds a mock platform_owner user + fully-approved profile so all
  // ProtectedRoute gates (auth, approval, onboarding, role) pass without
  // hitting Supabase.
  // ─────────────────────────────────────────────────────────────────────
  const isDevBypassActive = () => {
    try {
      // P1 fix (FE-005) / FC-SEC-P1: Hard-block in production builds.
      // import.meta.env.PROD is statically replaced by Vite at build time —
      // it cannot be overridden at runtime even if NODE_ENV is misconfigured.
      if (isProdBuild) return false;
      // P1-SEC: Additional hostname check — only allow on localhost/127.0.0.1
      // This prevents the bypass from working if a dev build is accidentally
      // deployed to a non-local host.
      const hostname = window.location.hostname;
      const isLocalHost = hostname === 'localhost' || hostname === '127.0.0.1' || hostname === '0.0.0.0';
      if (!isLocalHost) return false;
      // Opt-in only: must explicitly set FC_DEV_BYPASS_AUTH = '1' to activate.
      // This prevents the bypass from auto-activating during E2E tests
      // (which run in dev mode but need real Supabase auth).
      if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '1') return true;
      return false;
    } catch (_) {
      return false;
    }
  };

  const getDevMockUser = () => {
    const role = (localStorage.getItem('FC_DEV_BYPASS_ROLE') || 'platform_owner');
    return {
      id: 'dev-bypass-user-00000000-0000-0000-0000-000000000001',
      email: 'dev.bypass@forgecircle.local',
      aud: 'authenticated',
      role: 'authenticated',
      email_confirmed_at: new Date().toISOString(),
      user_metadata: { role, full_name: `Dev ${role}` },
      app_metadata: { provider: 'local-dev-bypass' },
    };
  };

  const getDevMockProfile = () => {
    const role = (localStorage.getItem('FC_DEV_BYPASS_ROLE') || 'platform_owner');
    return {
      id: 'dev-bypass-user-00000000-0000-0000-0000-000000000001',
      email: 'dev.bypass@forgecircle.local',
      role,
      lifecycle_status: 'active',
      first_name: 'Dev',
      last_name: role,
      full_name: `Dev ${role}`,
      company_name: role === 'employer' ? 'ForgeCircle Inc' : 'ForgeCircle',
      current_job_title: role === 'employer' ? 'Hiring Manager' : 'Developer',
      graduation_year: 2020,
      degree_program: 'B.Tech',
      avatar_url: null,
      is_deleted: false,
      is_profile_complete: true,
      onboarding_completed_at: new Date().toISOString(),
      onboarding_skipped: false,
    };
  };

  // Dev-only: switch role without re-login. Updates localStorage + re-seeds mock state.
  const switchDevRole = useCallback((nextRole) => {
    if (!isDevBypassActive()) return;
    localStorage.setItem('FC_DEV_BYPASS_ROLE', nextRole);
    const mockUser = getDevMockUser();
    const mockProfile = getDevMockProfile();
    const devTenantId = 'dev-tenant-0000-0000-0000-000000000000';
    const devPermissions = PREVIEW_MOCK_PERMISSIONS[nextRole] || [];
    const PLATFORM_ROLES = ['platform_owner', 'platform_admin', 'implementation_officer', 'customer_success_manager', 'account_manager', 'platform_support'];
    const isPlatformRole = PLATFORM_ROLES.includes(nextRole);
    const mockAppContext = {
      authenticated: true,
      user_id: mockUser.id,
      active_tenant_id: devTenantId,
      platform_roles: isPlatformRole ? [{ role: nextRole, is_active: true }] : [],
      tenant_roles: isPlatformRole ? [] : [{
        tenant_id: devTenantId,
        role: nextRole,
        is_default: true,
        is_active: true,
      }],
      permissions: devPermissions,
    };
    setSession({ user: mockUser, access_token: 'dev-bypass-token' });
    setUser(mockUser);
    setProfile(mockProfile);
    setAppContext(mockAppContext);
    setCanonicalPermissions(devPermissions);
    setApprovalFlags({ approvalStatus: 'active', isFullyApproved: true });
    setRejectionStatus({ isRejected: false, reason: null });
    setDevBypassActive(true);
  }, []);

  // Initialize auth once and set up listener
  useEffect(() => {
    // ── Dev bypass short-circuit ──────────────────────────────────────
    if (isDevBypassActive()) {
      logger.warn('⚠️ DEV AUTH BYPASS ACTIVE — seeding mock platform_owner session. Disable by setting localStorage FC_DEV_BYPASS_AUTH = "0".');
      const mockUser = getDevMockUser();
      const mockProfile = getDevMockProfile();
      const devRole = mockUser.user_metadata?.role || localStorage.getItem('FC_DEV_BYPASS_ROLE') || 'platform_owner';
      // Mark dev bypass globally so other effects skip Supabase calls
      window.ALUMNI_AUTH.devBypass = true;
      setDevBypassActive(true);
      window.ALUMNI_AUTH.initialized = true;
      window.ALUMNI_AUTH.currentUserId = mockUser.id;
      window.ALUMNI_AUTH.profileFetched = mockUser.id;
      window.ALUMNI_AUTH.authInProgress = false;
      initializedRef.current = true;
      profileFetchedRef.current = mockUser.id;
      const devTenantId = 'dev-tenant-0000-0000-0000-000000000000';
      const devPermissions = PREVIEW_MOCK_PERMISSIONS[devRole] || [];
      const PLATFORM_ROLES = ['platform_owner', 'platform_admin', 'implementation_officer', 'customer_success_manager', 'account_manager', 'platform_support'];
      const isPlatformRole = PLATFORM_ROLES.includes(devRole);
      const mockAppContext = {
        authenticated: true,
        user_id: mockUser.id,
        active_tenant_id: devTenantId,
        platform_roles: isPlatformRole ? [{ role: devRole, is_active: true }] : [],
        tenant_roles: isPlatformRole ? [] : [{
          tenant_id: devTenantId,
          role: devRole,
          is_default: true,
          is_active: true,
        }],
        permissions: devPermissions,
      };
      setSession({ user: mockUser, access_token: 'dev-bypass-token' });
      setUser(mockUser);
      setProfile(mockProfile);
      setAppContext(mockAppContext);
      setCanonicalPermissions(devPermissions);
      setApprovalFlags({ approvalStatus: 'active', isFullyApproved: true });
      setRejectionStatus({ isRejected: false, reason: null });
      setLoading(false);
      // No cleanup needed — return empty cleanup for StrictMode safety
      return () => { /* dev bypass: no cleanup */ };
    }

    // Check if this is a rehydration (Strict Mode remount or HMR)
    const isRehydrating = initializedRef.current || window.ALUMNI_AUTH.initialized;

    if (isRehydrating) {
      // Hydrate from current session to avoid being stuck in loading
      (async () => {
        try {
          const { data: { session: current } } = await supabase.auth.getSession();
          setSession(current || null);
          setUser(current?.user || null);
          if (current?.user?.id) {
            await fetchUserProfile(current.user.id);
          } else {
            setLoading(false);
          }
        } catch (err) {
          logger.error('AuthContext init error', err);
          setLoading(false);
        }
      })();
    } else {
      // First-time initialization
      // Mark as initialized in both places
      initializedRef.current = true;
      window.ALUMNI_AUTH.initialized = true;

      logger.log('Initializing AuthContext...');

      // Purge legacy localStorage keys that might cache stale names
      try {
        ['currentUser', 'displayName', 'profileCache'].forEach((k) => {
          if (localStorage.getItem(k)) localStorage.removeItem(k);
        });
      } catch (_) { /* ignore */ }

      // Single emergency timeout that completely overrides the loading state
      // This is the final fallback if everything else fails
      timeoutRef.current.emergency = setTimeout(() => {
        logger.log('EMERGENCY loading timeout triggered - forcing app to exit loading state');
        window.ALUMNI_AUTH.authInProgress = false; // Force clear any stuck flags
        window.ALUMNI_AUTH.pendingFetch = null;
        setLoading(false);
      }, 3000);

      // Regular safety timeout - will trigger before emergency
      // but still give enough time for normal auth flow
      timeoutRef.current.safety = setTimeout(() => {
        logger.log('Safety timeout triggered - forcing app to exit loading state');
        setLoading(false);
      }, 2000);
    }

    // ALWAYS set up auth state listener — critical for Strict Mode remounts.
    // If this is inside the isRehydrating guard's early return, the listener
    // is never re-registered after Strict Mode cleanup, and SIGNED_IN events
    // from login are silently dropped (user state never updates → landing page).
    const { data: { subscription } } = supabase.auth.onAuthStateChange(async (event, newSession) => {
      // Log auth events and track them to help debug double invocations
      logger.log(`Auth state changed: ${event}`, newSession?.user?.id || 'no user');
      window.ALUMNI_AUTH.lastAuthEvent = event;

      // Debug OAuth profile data if available
      if (event === 'SIGNED_IN' && newSession?.user?.app_metadata?.provider) {
        const provider = newSession.user.app_metadata.provider;
        logger.log(`OAuth sign-in detected from provider: ${provider}`);
        logger.log('User metadata:', newSession.user.user_metadata);
        logger.log('App metadata:', newSession.user.app_metadata);

        // Seed-only: derive a seed and upsert fill-only (never overwrite user edits)
        try {
          const m = newSession.user?.user_metadata || {};
          const full_name = (m.full_name || m.name || `${m.given_name || ''} ${m.family_name || ''}` ).trim();
          const seed = {
            full_name: full_name || null,
            first_name: m.given_name || null,
            last_name: m.family_name || null,
            avatar_url: m.avatar_url || m.picture || null,
            email: newSession.user?.email || null,
          };
          upsertMyProfileFillOnly(seed).catch(() => undefined);
        } catch (_) { /* ignore */ }

        // Map and update profile with OAuth data (fill-only at field level)
        handleOAuthProfileData(newSession.user, provider);
      }

      // P3 fix: Check for revoked sessions using server-side is_session_revoked RPC.
      // This replaces the bypassable localStorage-only fingerprint check.
      // The localStorage check remains as a fast-path fallback for offline scenarios.
      if (event === 'SIGNED_IN' && newSession?.access_token) {
        // Fast-path: check localStorage fingerprint first (synchronous, instant)
        const loggedOutSessions = JSON.parse(localStorage.getItem('alumni_logged_out_sessions') || '[]');
        const fingerprint = fingerprintToken(newSession.access_token);
        const wasExplicitlyLoggedOut = fingerprint && loggedOutSessions.some(s => s.id === fingerprint);

        if (wasExplicitlyLoggedOut) {
          logger.log('⚠️ Ignoring auto-login attempt for previously logged out session (localStorage)');
          return; // Don't process this auth event
        }

        // Server-side check: query is_session_revoked RPC (durable, not bypassable)
        const sessionId = extractSessionId(newSession.access_token);
        if (sessionId) {
          try {
            const { data: isRevoked, error: revErr } = await supabase.rpc('is_session_revoked', {
              p_session_id: sessionId,
            });
            if (revErr) {
              logger.warn('is_session_revoked RPC error (allowing session):', revErr);
            } else if (isRevoked) {
              logger.log('⚠️ Session was previously revoked server-side — signing out');
              // Clear state and sign out without redirect loop
              setSession(null);
              setUser(null);
              setProfile(null);
              setApprovalFlags(null);
              await supabase.auth.signOut({ scope: 'local' });
              // Intentional full page reload on session revocation — clears all auth state for security
              window.location.href = '/login';
              return;
            }
          } catch (revCheckErr) {
            logger.warn('is_session_revoked check failed (allowing session):', revCheckErr);
          }
        }

        // P2-SEC: Register session for concurrent session tracking
        const sessionHash = fingerprintToken(newSession.access_token);
        if (sessionHash) {
          const deviceInfo = navigator.userAgent || 'Unknown';
          try {
            await supabase.rpc('register_user_session', {
              p_session_token_hash: sessionHash,
              p_device_info: deviceInfo,
            });
          } catch (err) {
            logger.warn('register_user_session failed:', err);
          }
        }

        // Store current session for tracking
        window.ALUMNI_AUTH.lastSessionId = newSession.access_token;
      }

      // We only care about these events
      if (['SIGNED_IN', 'SIGNED_OUT', 'INITIAL_SESSION', 'USER_UPDATED'].includes(event)) {
        // Update session state
        setSession(newSession);
        setUser(newSession?.user || null);

        // Onboarding retired: no draft resume

        // Handle profile fetch if we have a user
        if (newSession?.user?.id) {
          const currentUserId = window.ALUMNI_AUTH.currentUserId;

          // Detect user ID change and force a reset
          if (currentUserId && currentUserId !== newSession.user.id) {
            logger.log(`⚠️ Auth event with user ID change detected: ${currentUserId} → ${newSession.user.id}`);
            // Clear the current profile to avoid state confusion
            setProfile(null);
            // Reset the profile fetched ref to force a new fetch
            profileFetchedRef.current = null;
            window.ALUMNI_AUTH.profileFetched = null;
          }

          // Only fetch if this is a new user ID or first fetch
          if (currentUserId !== newSession.user.id) {
            fetchUserProfile(newSession.user.id);
          }
        } else {
          // No user, clear profile and exit loading
          setProfile(null);
          setLoading(false);
        }
      }
    });

    return () => {
      // Clean up all timeouts using our helper
      clearAllTimeouts();
      // Unsubscribe from auth state changes
      subscription?.unsubscribe();
      // Reset profile fetched flag so Strict Mode remounts can re-fetch
      window.ALUMNI_AUTH.profileFetched = null;
      profileFetchedRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [fetchUserProfile, clearAllTimeouts]);

  // Handle automatic redirect for rejected users
  useEffect(() => {
    const isRejectedFlag =
      rejectionStatus.isRejected ||
      approvalFlags?.approvalStatus === 'rejected';
    if (isRejectedFlag && window.location.pathname !== '/rejection') {
      // P0 fix (FE-003): Use React Router navigate instead of window.location.href
      // User is still authenticated but rejected — no need for full page reload
      navigate('/rejection', { replace: true });
    }
  }, [rejectionStatus.isRejected, approvalFlags?.approvalStatus, navigate]);

  // Canonical V2 role resolution: the sole authorization source is the
  // app context returned by get_app_context() (platform/tenant memberships).
  // Legacy profile.role / user_metadata.role fallbacks were removed so that
  // auth fails closed to the least-privilege 'alumni' default while the
  // context is loading or if the RPC is unavailable. There is no profile.role
  // fallback.
  const getUserRole = useCallback(() => {
    if (appContext) {
      const role = getEffectiveRole(appContext, appContext.active_tenant_id);
      if (role) return role;
    }

    // No canonical role source available yet — return a safe,
    // least-privilege default (fail closed).
    return 'alumni';
  }, [appContext]);
  const userRole = getUserRole();

  // Monitor profile updates
  useEffect(() => {
    if (profile) {
      const role = userRole || 'student';
      logger.log(`Profile updated for user ${profile.id}, role: ${role}`);
    }
  }, [profile, userRole]);

  // Keep approval flags in sync with backend helper and profile fields
  useEffect(() => {
    if (!user?.id) {
      setApprovalFlags(null);
      return;
    }
    // Dev bypass: skip Supabase RPC, flags already set by bypass
    if (window.ALUMNI_AUTH.devBypass) return;
    // Only set synchronously from profile when profile data is already available.
    // When user?.id changes but profile is still being fetched, profile is null
    // and computeApprovalFlagsFromProfile(null) returns {isFullyApproved: false},
    // which would incorrectly strip permissions and cause ProtectedRoute to deny
    // access. In that case we skip the sync set and let refreshApprovalFlags
    // populate the canonical value from the backend.
    if (profile) {
      // Only set synchronously from profile when no RPC is in-flight.
      // If refreshApprovalFlags is already running, skip the sync set to
      // avoid a double-render (sync set → RPC returns → async set = 2 renders).
      // The RPC result is canonical and will overwrite anyway.
      if (!approvalRpcInFlightRef.current) {
        setApprovalFlags(computeApprovalFlagsFromProfile(profile));
      }
    }
    refreshApprovalFlags(user.id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id, profile?.lifecycle_status, refreshApprovalFlags, computeApprovalFlagsFromProfile]);

  // Realtime: listen for changes to the current user's profile so role/flags update without re-login
  useEffect(() => {
    if (!user?.id) return;
    // Dev bypass: skip Supabase realtime subscription
    if (window.ALUMNI_AUTH.devBypass) return;
    logger.log('Subscribing to realtime profile changes for user:', user.id);

    // Debounce rapid realtime updates (e.g. updated_at trigger + another column
    // change in the same transaction) to avoid multiple back-to-back refetches.
    let debounceTimer = null;

    onPostgresChangesOnce(
      `profile-changes-${user.id}`,
      `profile-changes-handler-${user.id}`,
      { event: '*', schema: 'public', table: 'profiles', filter: `id=eq.${user.id}` },
      async (payload) => {
        logger.log('Realtime profile update received:', payload.eventType);
        // Clear any pending debounced refresh and schedule a new one.
        // This coalesces rapid bursts of realtime events into a single fetch.
        if (debounceTimer) clearTimeout(debounceTimer);
        debounceTimer = setTimeout(async () => {
          debounceTimer = null;
          try {
            // Force refresh to bypass the profileFetchedRef early-return guard.
            // The force=true flag also prevents setLoading(true) so the UI
            // doesn't flicker.
            await fetchUserProfile(user.id, true);
          } catch (err) {
            logger.error('Failed to refresh profile after realtime update:', err);
          }
        }, 500);
      }
    );

    return () => {
      if (debounceTimer) clearTimeout(debounceTimer);
      /* registry manages channel lifecycle */
    };
  }, [user?.id, fetchUserProfile]);

  // Monitor loading state changes
  useEffect(() => {
    logger.log(`Loading state changed to: ${loading}`);
  }, [loading]);

  // Tenant / platform role convenience flags for canonical context
  const tenantRole = getEffectiveTenantRole(appContext, appContext?.active_tenant_id);
  const platformRole = getEffectivePlatformRole(appContext);

  // Permission helpers (must be declared before derived flags that use them)
  const hasPermission = useCallback((permission) => {
    if (!permission) return true;
    // Canonical permissions only — no role-based or BASE_PERMISSIONS fallback.
    return canonicalPermissions?.length > 0 &&
      checkCanonicalPermission({ permissions: canonicalPermissions }, permission);
  }, [canonicalPermissions]);

  const hasAnyPermission = useCallback((requestedPermissions) => {
    if (!Array.isArray(requestedPermissions)) return false;
    if (!canonicalPermissions?.length) return false;
    return requestedPermissions.some((p) => checkCanonicalPermission({ permissions: canonicalPermissions }, p));
  }, [canonicalPermissions]);

  // Role convenience flags are derived only from the canonical forge context.
  // Uses permission-based check from capabilityAdapter instead of legacy role name.
  const isAdmin = isAdminLevelUser(canonicalPermissions);
  const isAdminFn = useCallback(() => isAdminLevelUser(canonicalPermissions), [canonicalPermissions]);

  // SSOT: admin-like status is a canonical permission check, not a legacy role label.
  // F-T2-01 fix: Uses the shared ADMIN_LIKE_PERMISSIONS from capabilityAdapter.js (single SSOT)
  // instead of a local duplicate array. This prevents divergence between AuthContext and
  // ProtectedRoute which had different arrays with the same name.
  const ADMIN_LIKE_PERMISSIONS = useMemo(() => CANONICAL_ADMIN_LIKE_PERMS, []);

  // SSOT: super-admin status is a canonical platform-level permission check.
  // Replaces legacy role-string comparison (['platform_owner','institute_owner',
  // 'platform_owner','platform_admin']). Backend RLS remains authoritative.
  const SUPER_ADMIN_PERMISSIONS = useMemo(
    () => [
      'platform.tenants.manage',
      'platform.settings.manage',
    ],
    []
  );

  // SSOT: placement-staff status is a canonical permission check.
  // Replaces legacy role-string array (['admin','platform_owner','institute_owner',
  // 'placement_officer','institute_admin']). Backend RLS remains authoritative.
  // RCA-Eagle fix: Include access:all bypass and tenant.placement.manage so admins
  // with access:all are not blocked from placement pages. Aligns with acl.ts pattern.
  const PLACEMENT_STAFF_PERMISSIONS = useMemo(
    () => [
      'placement_drives.manage',
      'placement_reports.view',
      'company.crm.manage',
      'tenant.placement.manage',
      'access:all',
    ],
    []
  );

  const isSuperAdminFn = useCallback(
    () => hasAnyPermission(SUPER_ADMIN_PERMISSIONS),
    [hasAnyPermission, SUPER_ADMIN_PERMISSIONS]
  );
  const isPlacementStaffFn = useCallback(
    () => hasAnyPermission(PLACEMENT_STAFF_PERMISSIONS),
    [hasAnyPermission, PLACEMENT_STAFF_PERMISSIONS]
  );

  // Derived approval convenience flags for current user (canonical lifecycle_status model)
  const computedFromProfile = computeApprovalFlagsFromProfile(profile);
  const approvalStatus =
    (approvalFlags && approvalFlags.approvalStatus) ?? computedFromProfile.approvalStatus ?? null;
  const isFullyApproved =
    (approvalFlags && typeof approvalFlags.isFullyApproved === 'boolean')
      ? approvalFlags.isFullyApproved
      : !!computedFromProfile.isFullyApproved;
  const isApproved = isFullyApproved;
  const isRejectedFlag = approvalStatus === 'rejected' || !!rejectionStatus.isRejected;
  const isPending = !isRejectedFlag && !isApproved;
  const isAdminLike = hasAnyPermission(ADMIN_LIKE_PERMISSIONS);

  // Backfill profiles.email from auth if missing (safe, user-editable column)
  useEffect(() => {
    (async () => {
      try {
        if (!user?.id) return;
        if (!profile) return;
        if (profile.email) return;
        if (!user.email) return;
        if (window.ALUMNI_AUTH.devBypass) return; // Dev bypass: skip Supabase writes
        await supabase.schema('public').from('profiles').update({ email: user.email.toLowerCase() }).eq('id', user.id);
        // refresh local profile cache silently
        await fetchUserProfile(user.id).catch(() => undefined);
      } catch (e) {
        // ignore — email sync is best-effort
        logger.warn('AuthContext: profile email sync failed (non-fatal)', e);
      }
    })();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id, user?.email, profile?.email]);

  // CC-01: Initialize FCM push notifications when user is approved
  useEffect(() => {
    if (!user?.id || !profile) return;
    if (window.ALUMNI_AUTH.devBypass) return; // Dev bypass: skip push notifications
    if (!isFullyApproved) return;

    // Initialize push notifications silently (don't prompt on every load)
    initPushNotifications(user.id, { silent: true }).catch((err) => {
      logger.warn('Push notification init failed:', err);
    });
  }, [user?.id, profile, isFullyApproved]);

  const hasAllPermissions = useCallback((requestedPermissions) => {
    if (!Array.isArray(requestedPermissions)) return false;
    if (!canonicalPermissions?.length) return false;
    return requestedPermissions.every((p) => checkCanonicalPermission({ permissions: canonicalPermissions }, p));
  }, [canonicalPermissions]);

  const isReadOnlyAccount = !!profile && (profile.is_deleted === true || profile.is_active === false);

  // Blocked user state (is_active=false with blocked_at set)
  const isBlocked = !!profile && profile.is_active === false && !!profile.blocked_at;
  const blockedReason = isBlocked ? profile.blocked_reason : null;

  // Warned user state (warned_until > NOW())
  const isWarned = !!profile && !!profile.warned_until && new Date(profile.warned_until) > new Date();
  const warnedUntil = isWarned ? profile.warned_until : null;
  const warningReason = isWarned ? profile.warning_reason : null;

  const refreshProfile = useCallback((id) => fetchUserProfile(id, true), [fetchUserProfile]);

  const value = useMemo(() => ({
    user,
    profile,
    session,
    loading,
    signOut,
    updateProfile,
    fetchUserProfile,
    refreshProfile,
    isAuthenticated: !!user,
    isAdmin,
    userRole,
    role: userRole,
    tenantRole,
    platformRole,
    // Canonical context from get_app_context() / get_my_permissions()
    appContext,
    permissions: canonicalPermissions,
    hasPermission,
    hasAnyPermission,
    hasAllPermissions,
    getUserRole,
    rejectionStatus,
    approvalFlags,
    // New helpers
    isAdminFn,
    isSuperAdmin: isSuperAdminFn,
    isPlacementStaff: isPlacementStaffFn,
    isReadOnlyAccount,
    approvalStatus,
    isApproved,
    isPending,
    isRejected: isRejectedFlag,
    isAdminLike,
    // Canonical full-approval flag (mirrors backend fc_is_fully_approved via get_current_user_flags)
    isFullyApproved,
    // Blocked user state
    isBlocked,
    blockedReason,
    // Warned user state
    isWarned,
    warnedUntil,
    warningReason,
    // Dev-only role switcher (no-op in production)
    isDevBypass: devBypassActive,
    switchDevRole,
  }), [user, profile, session, loading, signOut, updateProfile, fetchUserProfile, refreshProfile, isAdmin, userRole, tenantRole, platformRole, appContext, canonicalPermissions, hasPermission, hasAnyPermission, hasAllPermissions, getUserRole, rejectionStatus, approvalFlags, isAdminFn, isSuperAdminFn, isPlacementStaffFn, isReadOnlyAccount, approvalStatus, isApproved, isPending, isRejectedFlag, isAdminLike, isFullyApproved, isBlocked, blockedReason, isWarned, warnedUntil, warningReason, devBypassActive, switchDevRole]);

  return (
    <AuthContext.Provider value={value}>
      {children}
    </AuthContext.Provider>
  );
};

export default AuthContext;
