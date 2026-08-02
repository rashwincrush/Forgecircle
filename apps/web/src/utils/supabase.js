import { createClient } from '@supabase/supabase-js';
import React, { createContext, useContext, useState, useEffect } from 'react';
import { filterUserEditableProfileFields } from '../lib/profileFields';
import logger from './logger';
import { getFileExtension, validateFileUpload, MAX_IMAGE_SIZE, MAX_ATTACHMENT_SIZE } from './blockedExtensions';

const supabaseUrl = process.env.REACT_APP_SUPABASE_URL;
const supabaseKey = process.env.REACT_APP_SUPABASE_ANON_KEY || process.env.REACT_APP_SUPABASE_KEY;

if (!supabaseUrl || !supabaseKey) {
  logger.error('Missing Supabase environment variables');
  throw new Error('Missing Supabase environment variables');
}

// --- P2: CSRF Protection Note ---
// The Supabase JS client uses bearer tokens in the Authorization header (not cookies).
// CSRF attacks exploit cookie-based auth where the browser automatically sends cookies
// with cross-origin requests. With bearer tokens stored in localStorage:
//   1. The browser does NOT automatically send localStorage tokens
//   2. Cross-origin requests cannot read tokens from localStorage
//   3. The Authorization header triggers CORS preflight (not a "simple" header)
// Therefore CSRF is NOT a viable attack vector for this architecture.
//
// Defense-in-depth: If cookie-based auth is ever added (e.g. server-side rendering),
// ensure cookies use SameSite=Strict and Secure attributes.
// The `create_job_validated` RPC also exists as a server-side validation gate.

// --- Fetch wrapper with timeout (P5: prevent indefinite hangs) ---
// Default timeout: 30s for standard queries, 60s for uploads.
// AbortController ensures requests don't hang indefinitely on network issues.
const DEFAULT_TIMEOUT_MS = 30_000;
const UPLOAD_TIMEOUT_MS = 60_000;

// --- P4: W3C Trace Context propagation ---
// Generate a fresh traceparent header for each request so the backend can
// correlate logs/traces across the frontend -> PostgREST -> Postgres path.
const TRACE_VERSION = '00';
const TRACE_FLAGS = '00';

function bytesToHex(bytes) {
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

function generateTraceparent() {
  const crypto = window.crypto;
  const traceId = bytesToHex(crypto.getRandomValues(new Uint8Array(16)));
  const parentId = bytesToHex(crypto.getRandomValues(new Uint8Array(8)));
  return `${TRACE_VERSION}-${traceId}-${parentId}-${TRACE_FLAGS}`;
}

function fetchWithTimeout(originalFetch = window.fetch) {
  return async (url, options = {}) => {
    // Use longer timeout for storage uploads (PUT/POST with body)
    const isUpload = typeof url === 'string' && /\/storage\/v1\/object\//.test(url);
    const timeoutMs = isUpload ? UPLOAD_TIMEOUT_MS : DEFAULT_TIMEOUT_MS;

    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), timeoutMs);

    // Convert Headers object to plain object — { ...headers } does NOT work on
    // Headers instances because spread uses Object.keys(), not the iterator protocol.
    // This was the P0 root cause: all RPC headers (apikey, Authorization,
    // Content-Type, Accept-Profile) were silently stripped, causing PostgREST
    // to return PGRST202 "Could not find the function" for every RPC call.
    const headers = {};
    if (options?.headers) {
      if (options.headers instanceof Headers) {
        options.headers.forEach((v, k) => { headers[k] = v; });
      } else {
        Object.assign(headers, options.headers);
      }
    }
    if (!headers.traceparent) {
      try {
        headers.traceparent = generateTraceparent();
      } catch (err) {
        // crypto.getRandomValues may fail in non-secure contexts; trace without it.
        logger.warn('Failed to generate traceparent:', err);
      }
    }

    try {
      const response = await originalFetch(url, {
        ...options,
        headers,
        signal: controller.signal,
      });
      return response;
    } catch (err) {
      if (err?.name === 'AbortError') {
        throw new Error(`Request timed out after ${timeoutMs / 1000}s`);
      }
      throw err;
    } finally {
      clearTimeout(timeoutId);
    }
  };
}

// Create the client with realtime configuration as a singleton to guard against HMR/rehydration
export const supabase = (() => {
  // Force clear cache during development to handle API key changes
  if (process.env.NODE_ENV === 'development') {
    delete window.__sb__;
  }

  // guard against HMR/rehydration multipliers
  if (window.__sb__) return window.__sb__;

  const client = createClient(supabaseUrl, supabaseKey, {
    auth: {
      autoRefreshToken: true,
      persistSession: true,
      detectSessionInUrl: true,
      // P1-SEC: Cookie security — if cookies are used (SSR/middleware),
      // enforce SameSite=Strict, Secure, and HttpOnly attributes.
      cookieOptions: {
        name: 'sb-auth-token',
        sameSite: 'Strict',
        secure: true,
        httpOnly: true,
        maxAge: 60 * 60 * 24 * 7, // 7 days
        domain: undefined,
        path: '/',
      },
      // P1-SEC: Prevent token leakage via URL fragments
      flowType: 'pkce',
    },
    realtime: {
      params: {
        eventsPerSecond: 5
      },
    },
    // P5: Global fetch with timeout to prevent indefinite hangs
    global: {
      fetch: fetchWithTimeout(),
    },
  });

  // Store the client as a singleton
  window.__sb__ = client;

  return client;
})();

// Minimal dev note (no secrets); redacted/no-op in prod
logger.info('Supabase client initialized');

export async function ensureValidSession(minTtlSeconds = 30) {
  const now = Math.floor(Date.now() / 1000);
  const { data: s1 } = await supabase.auth.getSession();
  const sess1 = s1?.session;

  if (!sess1?.access_token) {
    await supabase.auth.refreshSession().catch(() => undefined);
  } else if (typeof sess1.expires_at === 'number' && sess1.expires_at - now < minTtlSeconds) {
    await supabase.auth.refreshSession().catch(() => undefined);
  }

  const { data: s2, error } = await supabase.auth.getSession();
  if (error) throw error;
  if (!s2?.session?.access_token) throw new Error('Not authenticated');
  return s2.session;
}

// --- FEATURE REGISTRY (Founder Control Plane Phase 1) ---

/**
 * Fetch the feature catalog with dependencies and role permissions.
 * Used by the Feature Coverage Console admin page.
 * @returns {Promise<{ data: Array|null, error: object|null }>}
 */
export async function getFeatureCatalog() {
  // Fetch feature_catalog and v_feature_dependencies separately, then merge in JS.
  // The DB table uses parent_feature_id/child_feature_id (UUID FKs), but the
  // frontend expects feature_key/depends_on_feature_key (text). The view
  // v_feature_dependencies handles the mapping.
  const [catalogResult, depsResult] = await Promise.all([
    supabase
      .from('feature_catalog')
      .select(`
        *,
        feature_role_permissions (
          role,
          permission_key
        )
      `)
      .order('module', { ascending: true })
      .order('display_name', { ascending: true }),
    supabase
      .from('v_feature_dependencies')
      .select('feature_key, depends_on_feature_key, dependency_type, notes')
  ]);

  if (catalogResult.error) return { data: null, error: catalogResult.error };
  if (depsResult.error) return { data: null, error: depsResult.error };

  // Group dependencies by feature_key
  const depsMap = {};
  for (const dep of depsResult.data || []) {
    if (!depsMap[dep.feature_key]) depsMap[dep.feature_key] = [];
    depsMap[dep.feature_key].push({
      depends_on_feature_key: dep.depends_on_feature_key,
      dependency_type: dep.dependency_type,
      notes: dep.notes,
    });
  }

  // Merge dependencies into catalog rows
  const data = (catalogResult.data || []).map((row) => ({
    ...row,
    feature_dependencies: depsMap[row.feature_key] || [],
  }));

  return { data, error: null };
}

/**
 * Fetch all sellable packages with their feature mappings.
 * @returns {Promise<{ data: Array|null, error: object|null }>}
 */
export async function getPackages() {
  const { data, error } = await supabase
    .from('packages')
    .select(`
      *,
      package_features (
        feature_key,
        is_included,
        is_addon
      )
    `)
    .order('tier_order', { ascending: true });

  return { data, error };
}

/**
 * Fetch the current tenant's entitlements with package details.
 * @returns {Promise<{ data: Array|null, error: object|null }>}
 */
export async function getTenantEntitlements() {
  const { data, error } = await supabase
    .from('tenant_entitlements')
    .select(`
      *,
      packages (
        package_key,
        display_name,
        description,
        tier_order,
        price_monthly_cents,
        price_annual_cents,
        is_custom,
        metadata
      )
    `)
    .order('created_at', { ascending: true });

  return { data, error };
}

/**
 * Fetch all tenant seat pools with package and tenant details.
 * @returns {Promise<{ data: Array|null, error: object|null }>}
 */
export async function getTenantSeatPools() {
  const { data, error } = await supabase
    .from('tenant_seat_pools')
    .select(`
      *,
      packages (
        package_key,
        display_name
      ),
      tenants (
        id,
        name
      )
    `)
    .order('updated_at', { ascending: false });

  return { data, error };
}

/**
 * Fetch the effective entitled features for the current tenant via RPC.
 * Returns a JSONB map: { "feature_key": true/false, ... }
 * @returns {Promise<{ data: object|null, error: object|null }>}
 */
export async function getEntitledFeatures() {
  const { data, error } = await supabase.rpc('get_entitled_features');
  return { data, error };
}

// --- PHASE 6: ADMIN ENTITLEMENT MANAGEMENT ---

/**
 * Assign a package to a tenant (platform_owner only).
 * @param {string} tenantId - Tenant UUID
 * @param {string} packageKey - Package key (e.g. 'placements', 'complete_campus')
 * @param {string} billingCycle - 'monthly' | 'annual' | 'custom'
 * @param {boolean} isAddon - Whether this is an add-on entitlement
 * @returns {Promise<{ data: string|null, error: object|null }>} Entitlement ID
 */
export async function assignTenantEntitlement(tenantId, packageKey, billingCycle = 'monthly', isAddon = false) {
  const { data, error } = await supabase.rpc('assign_tenant_entitlement', {
    p_tenant_id: tenantId,
    p_package_key: packageKey,
    p_billing_cycle: billingCycle,
    p_is_addon: isAddon,
  });
  return { data, error };
}

/**
 * Revoke (cancel) a tenant entitlement (platform_owner only).
 * @param {string} entitlementId - Entitlement UUID
 * @returns {Promise<{ error: object|null }>}
 */
export async function revokeTenantEntitlement(entitlementId) {
  const { error } = await supabase.rpc('revoke_tenant_entitlement', {
    p_entitlement_id: entitlementId,
  });
  return { error };
}

/**
 * Add or update a feature mapping for a package (platform_owner only).
 * @param {string} packageKey - Package key
 * @param {string} featureKey - Feature key
 * @param {boolean} isIncluded - Whether the feature is included
 * @param {boolean} isAddon - Whether this is an add-on feature
 * @returns {Promise<{ error: object|null }>}
 */
export async function updatePackageFeatureMapping(packageKey, featureKey, isIncluded = true, isAddon = false) {
  const { error } = await supabase.rpc('update_package_feature_mapping', {
    p_package_key: packageKey,
    p_feature_key: featureKey,
    p_is_included: isIncluded,
    p_is_addon: isAddon,
  });
  return { error };
}

/**
 * Remove a feature mapping from a package (platform_owner only).
 * @param {string} packageKey - Package key
 * @param {string} featureKey - Feature key
 * @returns {Promise<{ error: object|null }>}
 */
export async function removePackageFeatureMapping(packageKey, featureKey) {
  const { error } = await supabase.rpc('remove_package_feature_mapping', {
    p_package_key: packageKey,
    p_feature_key: featureKey,
  });
  return { error };
}

/**
 * Create a new sellable package via RPC (platform_owner only).
 * @param {object} pkg - Package fields
 * @returns {Promise<{ data: object|null, error: object|null }>}
 */
export async function createPackage(pkg) {
  const { data, error } = await supabase.rpc('create_package', {
    p_package_key: pkg.package_key,
    p_display_name: pkg.display_name,
    p_package_type: pkg.package_type || 'base',
    p_tier_order: pkg.tier_order ?? 0,
    p_price_monthly_cents: pkg.price_monthly_cents ?? 0,
    p_price_annual_cents: pkg.price_annual_cents ?? 0,
    p_currency: pkg.currency || 'INR',
    p_description: pkg.description || null,
    p_is_active: pkg.is_active ?? true,
    p_is_custom: pkg.is_custom ?? false,
    p_metadata: pkg.metadata ?? {},
  });
  return { data, error };
}

/**
 * Update an existing sellable package via RPC (platform_owner only).
 * @param {string} packageId - Package UUID
 * @param {object} pkg - Package fields to update
 * @returns {Promise<{ data: object|null, error: object|null }>}
 */
export async function updatePackage(packageId, pkg) {
  const { data, error } = await supabase.rpc('update_package', {
    p_package_id: packageId,
    p_package_key: pkg.package_key,
    p_display_name: pkg.display_name,
    p_package_type: pkg.package_type,
    p_tier_order: pkg.tier_order,
    p_price_monthly_cents: pkg.price_monthly_cents,
    p_price_annual_cents: pkg.price_annual_cents,
    p_currency: pkg.currency,
    p_description: pkg.description,
    p_is_active: pkg.is_active,
    p_is_custom: pkg.is_custom,
    p_metadata: pkg.metadata,
  });
  return { data, error };
}

/**
 * Create a package and its feature mappings in one flow.
 * @param {object} pkg - Package fields
 * @param {Array<{feature_key: string, is_included: boolean, is_addon: boolean}>} features
 * @returns {Promise<{ data: object|null, error: object|null }>}
 */
export async function createPackageWithFeatures(pkg, features) {
  const { data: newPackage, error: pkgError } = await createPackage(pkg);
  if (pkgError || !newPackage) {
    return { data: null, error: pkgError };
  }

  if (features && features.length > 0) {
    for (const f of features) {
      const { error: featError } = await updatePackageFeatureMapping(
        newPackage.package_key,
        f.feature_key,
        f.is_included ?? true,
        f.is_addon ?? false
      );
      if (featError) {
        return { data: newPackage, error: featError };
      }
    }
  }

  return { data: newPackage, error: null };
}

// --- REALTIME CONTEXT AND PROVIDER ---

// Realtime context for system status
export const RealtimeContext = createContext({
  supabase,
  isReady: false,
});

// Global channel registry to manage channels across component remounts
// Persist on window to survive Strict Mode double-mounts and Fast Refresh
const _channelRegistry = (() => {
  if (typeof window !== 'undefined') {
    if (!window.__sb_channels__) {
      window.__sb_channels__ = {};
    }
    return window.__sb_channels__;
  }
  return {};
})();

/**
 * Get or create a channel from the registry.
 * This is idempotent and safe to call multiple times.
 */
export function getOrCreateChannel(name) {
  if (!_channelRegistry[name]) {
    logger.info(`Creating new channel: ${name}`);
    _channelRegistry[name] = {
      channel: supabase.channel(name),
      // Whether the SUBSCRIBED status callback has fired
      subscribed: false,
      // Whether we have ever invoked channel.subscribe on this instance
      hasSubscribeCall: false,
      // Track attached listener keys to avoid duplicate .on bindings
      listeners: new Set(),
      refCount: 0
    };
  }

  _channelRegistry[name].refCount++;
  return _channelRegistry[name].channel;
}

/**
 * Ensures a channel is subscribed exactly once.
 * Safe to call multiple times; subsequent calls are no-ops.
 * preSubscribe callback runs before subscribe() so .on() listeners can be attached first.
 */
export function ensureChannelSubscribed(name, preSubscribe) {
  // Always get (and create if needed) the registry entry first
  const channel = getOrCreateChannel(name);
  const entry = _channelRegistry[name];

  // Run any pre-subscribe setup (e.g. attaching .on() listeners) BEFORE subscribe()
  if (preSubscribe) {
    preSubscribe(channel, entry);
  }

  if (!entry.hasSubscribeCall) {
    logger.info(`Subscribing to ${name}`);
    // Mark before calling subscribe to prevent re-entry
    entry.hasSubscribeCall = true;
    try {
      channel.subscribe((status) => {
        if (status === 'SUBSCRIBED') {
          logger.info('Realtime is ready');
          entry.subscribed = true;
          // mark realtime ready for any waiters
          try { if (typeof window !== 'undefined') { window.__sb_rt_ready__ = true; } } catch (_) { void 0; }
        }
      });
    } catch (e) {
      // Ignore duplicate subscribe attempts on the same channel instance
      const msg = String(e?.message || e || '');
      if (!msg.toLowerCase().includes('subscribe') || !msg.toLowerCase().includes('only be called a single time')) {
        logger.error(`Failed subscribing to channel ${name}: ${String(e?.message || e)}`);
      }
    }
  }
  return channel;
}

/**
 * Idempotently attach a postgres_changes listener to a channel.
 * key should uniquely describe this listener (e.g., `${event}:${schema}:${table}:${filter}`).
 *
 * subscribe() is deferred via a microtask so multiple .on() calls for the
 * same channel (e.g., two filters on the same table) are all registered
 * before the channel is subscribed.
 */
export function onPostgresChangesOnce(channelName, key, params, handler) {
  const channel = getOrCreateChannel(channelName);
  const entry = _channelRegistry[channelName];
  if (!entry.listeners) entry.listeners = new Set();
  if (!entry.listeners.has(key)) {
    entry.listeners.add(key);
    channel.on('postgres_changes', params, handler);
  }

  // Defer subscribe so all .on() calls in the same synchronous block finish first
  if (!entry._subscribeQueued) {
    entry._subscribeQueued = true;
    Promise.resolve().then(() => {
      if (!entry.hasSubscribeCall) {
        entry.hasSubscribeCall = true;
        logger.info(`Subscribing to ${channelName}`);
        try {
          channel.subscribe((status) => {
            if (status === 'SUBSCRIBED') {
              logger.info('Realtime is ready');
              entry.subscribed = true;
              try { if (typeof window !== 'undefined') { window.__sb_rt_ready__ = true; } } catch (_) { void 0; }
            }
          });
        } catch (e) {
          const msg = String(e?.message || e || '');
          if (!msg.toLowerCase().includes('subscribe') || !msg.toLowerCase().includes('only be called a single time')) {
            logger.error(`Failed subscribing to channel ${channelName}: ${String(e?.message || e)}`);
          }
        }
      }
    });
  }

  // return disposer that decrements refcount and removes channel when unused
  return () => {
    const e = _channelRegistry[channelName];
    if (!e) return;
    if (e.listeners && e.listeners.has(key)) e.listeners.delete(key);
    e.refCount = Math.max(0, (e.refCount || 0) - 1);
    if (e.refCount === 0) {
      try { supabase.removeChannel(e.channel); } catch (_) { void 0; }
      delete _channelRegistry[channelName];
    }
  };
}

// --- Realtime readiness helpers ---
let __rtWaiters = [];
export function isRealtimeReady() {
  try { return !!(window && window.__sb_rt_ready__); } catch (_) { return false; }
}
export function waitForRealtimeReady(timeoutMs = 4000) {
  if (isRealtimeReady()) return Promise.resolve(true);
  return new Promise((resolve) => {
    const timer = setTimeout(() => resolve(false), timeoutMs);
    __rtWaiters.push(() => { clearTimeout(timer); resolve(true); });
    // attach a lightweight watcher to system-status to flip ready
    const ch = ensureChannelSubscribed('system-status');
    const check = setInterval(() => {
      if (_channelRegistry['system-status']?.subscribed) {
        clearInterval(check);
        try { if (typeof window !== 'undefined') { window.__sb_rt_ready__ = true; } } catch (_) { void 0; }
        __rtWaiters.forEach(fn => { try { fn(); } catch(_) { void 0; } });
        __rtWaiters = [];
      }
    }, 100);
    // auto clear after timeout; resolve already handles
    setTimeout(() => clearInterval(check), timeoutMs + 100);
  });
}

/**
 * A simplified RealtimeProvider that only handles core system status.
 * It's designed to be resilient to React Strict Mode double-invocation.
 */
export const RealtimeProvider = ({ children }) => {
  const [isReady, setReady] = useState(false);

  useEffect(() => {
    const channelName = 'system-status';
    const channel = ensureChannelSubscribed(channelName);

    if (_channelRegistry[channelName]?.subscribed) {
      setReady(true);
    }

    // Cleanup function - note we don't actually unsubscribe or remove the channel
    // We just decrement the reference count
    return () => {
      if (_channelRegistry[channelName]) {
        _channelRegistry[channelName].refCount--;

        // Only actually clean up if no components are using this channel
        if (_channelRegistry[channelName].refCount <= 0) {
          logger.info(`No more refs to ${channelName}, cleaning up`);
          // We intentionally don't remove the subscription here
          // to prevent issues with React Strict Mode
        }
      }
    };
  }, [])

  return (
    <RealtimeContext.Provider value={{ supabase, isReady }}>
      {children}
    </RealtimeContext.Provider>
  );
};

export const setupRealtimeSubscription = (channelName, options = {}) => {
  const { allowFallback = false } = options;
  try {
    const channel = ensureChannelSubscribed(channelName);
    logger.info(`Realtime subscription setup for channel: ${channelName}`);
    return channel;
  } catch (error) {
    logger.error(`Failed to setup realtime subscription for ${channelName}: ${String(error?.message || error)}`);
    if (allowFallback) {
      logger.warn(`Falling back to non-realtime mode for ${channelName}.`);
      return null;
    }
    throw error;
  }
};

export const useRealtime = () => {
  const context = useContext(RealtimeContext);
  if (context === undefined) {
    throw new Error('useRealtime must be used within a RealtimeProvider');
  }
  return { ...context, setupRealtimeSubscription };
};

/**
 * Checks if the realtime connection is established and ready.
 * @returns {Promise<void>} - A promise that resolves when the connection is ready
 */
export function checkRealtimeConnection() {
  return new Promise((resolve, reject) => {
    try {
      // If channel registry has system-status and it's subscribed, resolve immediately
      if (_channelRegistry['system-status']?.subscribed) {
        logger.info('Realtime connection already confirmed ready');
        resolve();
        return;
      }

      // Otherwise set up the channel and wait for subscription
      const channel = ensureChannelSubscribed('system-status');

      // Set a reasonable timeout
      const timeout = setTimeout(() => {
        logger.warn('Realtime connection check timed out after 5 seconds');
        // Resolve anyway to prevent blocking UI
        resolve();
      }, 5000);

      // Check for subscription status
      const checkInterval = setInterval(() => {
        if (_channelRegistry['system-status']?.subscribed) {
          clearInterval(checkInterval);
          clearTimeout(timeout);
          logger.info('Realtime connection confirmed ready');
          resolve();
        }
      }, 100);
    } catch (error) {
      logger.error(`Error checking realtime connection: ${String(error?.message || error)}`);
      reject(error);
    }
  });
}

// NOTE: The legacy onJobsChange and its related singleton channel manager have been removed.
// Realtime subscriptions for jobs are now handled by the useJobsRealtime hook to prevent subscription errors.

// Remove legacy dev logger in favor of centralized logger

/**
 * Maps OAuth provider data to a standardized profile format
 * for consistent profile creation and updates
 */
export const mapOAuthToProfileData = (provider, userData) => {
  const userMetadata = userData?.user_metadata || {};
  const appMetadata = userData?.app_metadata || {};
  const mappedData = {};

  // Common fields across providers
  if (userMetadata.full_name) mappedData.full_name = userMetadata.full_name;
  if (userMetadata.email) mappedData.email = userMetadata.email;
  if (userMetadata.avatar_url) mappedData.avatar_url = userMetadata.avatar_url;

  // Provider-specific mapping
  if (provider === 'google') {
    // Map Google profile data
    if (userMetadata.name) mappedData.full_name = userMetadata.name;
    if (userMetadata.email) mappedData.email = userMetadata.email;
    if (userMetadata.picture) mappedData.avatar_url = userMetadata.picture;

    // Parse name into components if available
    if (userMetadata.given_name) mappedData.first_name = userMetadata.given_name;
    if (userMetadata.family_name) mappedData.last_name = userMetadata.family_name;
  }
  else if (provider === 'linkedin') {
    // Map LinkedIn profile data
    if (userMetadata.name) mappedData.full_name = userMetadata.name;
    if (userMetadata.email) mappedData.email = userMetadata.email;
    if (userMetadata.picture) mappedData.avatar_url = userMetadata.picture;

    // LinkedIn may provide these separately
    if (userMetadata.given_name) mappedData.first_name = userMetadata.given_name;
    if (userMetadata.family_name) mappedData.last_name = userMetadata.family_name;

    // Professional data if available
    if (userMetadata.headline) mappedData.job_title = userMetadata.headline;
    if (userMetadata.linkedInUrl) mappedData.linkedin_url = userMetadata.linkedInUrl;
  }

  // Dev-only informational log (redacted, no-op in prod)
  logger.info(`OAuth profile data mapped from ${provider}`);

  return mappedData;
};

// Auth helper functions
export const signInWithEmail = async (email, password, otpCode = null) => {
  const params = {
    email,
    password,
  };

  // Add OTP code if provided (for 2FA)
  if (otpCode) {
    params.options = {
      twoFactorToken: otpCode
    };
  }

  const { data, error } = await supabase.auth.signInWithPassword(params);

  // Check if 2FA is required
  if (error?.message?.includes('two-factor')) {
    return { data, error, requiresTwoFactor: true };
  }

  return { data, error };
};

export const signUpWithEmail = async (email, password, options = {}) => {
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: options,
    },
  });
  return { data, error };
};

export const signInWithGoogle = async () => {
  // Fix Google sign-in access denied issue by properly configuring OAuth
  const { data, error } = await supabase.auth.signInWithOAuth({
    provider: 'google',
    options: {
      redirectTo: `${window.location.origin}/auth/callback`, // Send to OAuth callback route for processing
      scopes: 'email profile',
      queryParams: {
        access_type: 'offline',
        prompt: 'consent',
      },
      // Pass additional data to be stored in user_metadata
      // This will help with profile creation
      meta: {
        provider_name: 'google',
        provider_type: 'oauth'
      }
    },
  });

  return { data, error };
};

export const signInWithLinkedIn = async () => {
  const { data, error } = await supabase.auth.signInWithOAuth({
    provider: 'linkedin',
    options: {
      redirectTo: `${window.location.origin}/auth/callback`, // Send to OAuth callback route for processing
      scopes: 'r_liteprofile r_emailaddress',
      // Pass additional data to be stored in user_metadata
      // This will help with profile creation
      meta: {
        provider_name: 'linkedin',
        provider_type: 'oauth'
      }
    },
  });

  return { data, error };
};

export const signOut = async () => {
  const { error } = await supabase.auth.signOut({ scope: 'local' });
  return { error };
};

export const getCurrentUser = async () => {
  const { data: { user }, error } = await supabase.auth.getUser();
  return { user, error };
};

export const getSession = async () => {
  const { data: { session }, error } = await supabase.auth.getSession();
  return { session, error };
};

// Database helper functions
// P0 CLS fix: fetchProfiles uses admin RPC to get full profile rows.
// Callers must be admin/platform_owner; non-admins will get empty results.
export const fetchProfiles = async () => {
  // Note: no admin "list all" RPC exists; callers should use directory_profiles_public view.
  // This helper is retained for backward compat — use explicit non-sensitive columns.
  const { data, error } = await supabase
    .from('profiles')
    .select('id, first_name, last_name, full_name, role, avatar_url, current_position, company_name, location, approval_status, is_approved, is_active, is_deleted, created_at, updated_at, graduation_year, expected_graduation_year, degree_code, department_id, show_in_directory, is_available_for_mentorship, onboarding_completed, onboarding_skipped, is_profile_complete, is_private, show_email, show_phone, show_contact_info, searchable_in_directory, profile_visibility')
    .order('created_at', { ascending: false });
  return { data, error };
};

// P0 CLS fix: fetchProfile uses admin RPC for full row access (admin only).
// For self-profile, use getMyProfile() from services/profile.js instead.
export const fetchProfile = async (id) => {
  const { data: rpcData, error } = await supabase
    .rpc('get_profile_by_id_admin', { p_user_id: id });
  const data = Array.isArray(rpcData) ? rpcData[0] : rpcData;
  return { data, error };
};

export const updateProfile = async (id, updates) => {
  // Defense-in-depth: strip privileged columns that must only be changed by admins via RPCs.
  const safeUpdates = filterUserEditableProfileFields(updates);

  // Clean updates object by removing null/undefined and converting empty strings for numbers to null
  const cleanUpdates = {};

  Object.entries(safeUpdates).forEach(([key, value]) => {
    // Skip null/undefined values
    if (value === null || value === undefined) return;

    // Handle empty strings for numeric fields
    if (value === '' && ['graduation_year', 'expected_graduation_year', 'mentorship_experience_years'].includes(key)) {
      cleanUpdates[key] = null;
    } else {
      cleanUpdates[key] = value;
    }
  });

  // Set updated_at timestamp
  cleanUpdates.updated_at = new Date().toISOString();

  // P0 CLS fix: update without .select() (RETURNING fails on sensitive columns)
  const { error } = await supabase
    .from('profiles')
    .update(cleanUpdates)
    .eq('id', id);
  if (error) return { data: null, error };
  // Re-fetch via admin RPC (caller is expected to be admin updating another user's profile)
  const { data: rpcData, error: refetchErr } = await supabase
    .rpc('get_profile_by_id_admin', { p_user_id: id });
  const data = Array.isArray(rpcData) ? rpcData[0] : rpcData;
  return { data, error: refetchErr };
};

export const fetchEvents = async () => {
  const { data, error } = await supabase
    .from('events')
    // P2-SEC: Select only needed columns for events list
    .select('id, title, description, event_date, end_date, location, event_type, status, created_by, created_at')
    .gte('event_date', new Date().toISOString())
    .order('event_date', { ascending: true });
  return { data, error };
};

export const fetchEvent = async (id) => {
  const { data, error } = await supabase
    .from('events')
    // P2-SEC: Select only needed columns for single event
    .select('id, title, description, event_date, end_date, location, event_type, status, created_by, created_at, max_attendees, registration_deadline')
    .eq('id', id)
    .single();
  return { data, error };
};

export const createEvent = async (eventData) => {
  const { data, error } = await supabase
    .from('events')
    .insert([eventData])
    .select()
    .single();
  return { data, error };
};

export const fetchJobs = async () => {
  const { data, error } = await supabase
    .from('jobs')
    // P2-SEC: Select only needed columns for jobs list
    .select('id, title, company_id, company_name, location, job_type, experience_level, department, industry, salary_min, salary_max, salary_currency, description, requirements, created_at, expires_at, status, is_active')
    .eq('is_active', true)
    .order('created_at', { ascending: false });
  return { data, error };
};

export const fetchJob = async (id) => {
  const { data, error } = await supabase
    .from('jobs')
    // P2-SEC: Select only needed columns for single job
    .select('id, title, company_id, company_name, location, job_type, experience_level, department, industry, salary_min, salary_max, salary_currency, description, requirements, created_at, expires_at, status, is_active, application_url')
    .eq('id', id)
    .single();
  return { data, error };
};

export const createJob = async (jobData) => {
  const { data, error } = await supabase
    .from('jobs')
    .insert([jobData])
    .select()
    .single();
  return { data, error };
};

export const applyForJob = async (jobId, applicationData) => {
  const { data, error } = await supabase
    .from('job_applications')
    .insert([{
      job_id: jobId,
      ...applicationData,
      application_date: new Date().toISOString()
    }])
    .select();
  return { data, error };
};

// Conversation functions (aligned with conversation_participants schema)
export const fetchConversations = async (userId) => {
  // Prefer RPC if available for efficient fetching
  try {
    const { data, error } = await supabase.rpc('get_user_conversations_v2', { p_user_id: userId });
    if (error) throw error;
    return { data, error: null };
  } catch (rpcErr) {
    // Fallback: derive conversations via conversation_participants
    try {
      const { data: myConvs, error: convsError } = await supabase
        .from('conversation_participants')
        .select('conversation_id, conversation:conversations(id, last_message_at, created_at)')
        .eq('user_id', userId);
      if (convsError) return { data: null, error: convsError };

      // Deduplicate conversation IDs
      const seen = new Set();
      const convIds = [];
      (myConvs || []).forEach(r => {
        if (!seen.has(r.conversation_id)) {
          seen.add(r.conversation_id);
          convIds.push({ id: r.conversation_id, last_message_at: r.conversation?.last_message_at || null, created_at: r.conversation?.created_at || null });
        }
      });

      // For each conversation, fetch the other participant profile
      const detailed = await Promise.all(convIds.map(async (c) => {
        const { data: otherRow } = await supabase
          .from('conversation_participants')
          .select('user:profiles(id, full_name, avatar_url, is_online)')
          .eq('conversation_id', c.id)
          .neq('user_id', userId)
          .limit(1)
          .maybeSingle();
        return {
          conversation_id: c.id,
          last_message_at: c.last_message_at,
          created_at: c.created_at,
          other_participant: otherRow?.user || null,
        };
      }));

      return { data: detailed, error: null };
    } catch (fbErr) {
      logger.error('Error fetching conversations (fallback):', fbErr);
      return { data: null, error: fbErr };
    }
  }
};

/**
 * Creates or retrieves a DM thread between two users.
 * Primary RPC: get_or_create_dm_thread (preferred)
 *  - Params: p_user1, p_user2 (new) or user1, user2 (alt)
 * Fallback RPC: dm_get_or_create_thread with u1, u2 (legacy)
 */
export const createThread = async (userAId, userBId) => {
  // Try new RPC with primary param names
  try {
    let resp = await supabase.rpc('get_or_create_dm_thread', { p_user1: userAId, p_user2: userBId });
    if (!resp.error && resp.data != null) return { data: resp.data, error: null };
    // VULN-015: DB expects p_user1/p_user2 — the old user1/user2 param names were incorrect.
    // Retry with the same correct param names in case the first attempt hit a transient error.
    resp = await supabase.rpc('get_or_create_dm_thread', { p_user1: userAId, p_user2: userBId });
    if (!resp.error && resp.data != null) return { data: resp.data, error: null };
  } catch (_) { /* continue to legacy fallback */ }

  // Legacy fallback RPC name and params
  try {
    const resp = await supabase.rpc('dm_get_or_create_thread', { u1: userAId, u2: userBId });
    return { data: resp.data ?? null, error: resp.error ?? null };
  } catch (error) {
    return { data: null, error };
  }
};

// Legacy alias for backward compatibility during migration
export const createConversation = createThread;

// Legacy alias - now points to createThread
export const createOrGetDmThread = createThread;

// LEGACY messaging helpers below.
// TS-MSG-06 FIX: These previously referenced the old 'messages' / 'conversations'
// tables, but the messaging module's canonical tables are 'dm_messages' /
// 'dm_threads' (see features/messaging/manifest.json backend_bindings).
// Updated to query the correct schema tables so message history reads and
// unread counts reflect actual DM data. Kept only for deprecated messaging UI;
// do not use for new DM features — prefer api/dm.js helpers instead.
export const fetchMessages = async (threadId) => {
  const { data, error } = await supabase
    .from('dm_messages')
    .select('id, thread_id, sender_id, body, created_at, read_at, metadata')
    .eq('thread_id', threadId)
    .is('deleted_at', null)
    .order('created_at', { ascending: true });

  return { data, error };
};

export const sendMessage = async (messageData) => {
  // Insert into the canonical dm_messages table (thread_id + body)
  const payload = {
    thread_id: messageData.thread_id || messageData.conversation_id,
    sender_id: messageData.sender_id,
    body: messageData.body || messageData.content,
    ...(messageData.metadata && { metadata: messageData.metadata }),
  };
  const { data, error } = await supabase
    .from('dm_messages')
    .insert([payload])
    .select()
    .single();

  if (!error && payload.thread_id) {
    // Update dm_threads' last_message_at timestamp
    await supabase
      .from('dm_threads')
      .update({ last_message_at: new Date().toISOString() })
      .eq('id', payload.thread_id);
  }

  return { data, error };
};

export const markMessageAsRead = async (messageId) => {
  const { data, error } = await supabase
    .from('dm_messages')
    .update({ read_at: new Date().toISOString() })
    .eq('id', messageId)
    .select();
  return { data, error };
};

export const markConversationMessagesAsRead = async (threadId, userId) => {
  // Mark all messages in a DM thread as read by the specified user
  const { data, error } = await supabase
    .from('dm_messages')
    .update({ read_at: new Date().toISOString() })
    .eq('thread_id', threadId)
    .neq('sender_id', userId) // Only mark messages sent by the other user
    .is('read_at', null) // Only mark unread messages
    .is('deleted_at', null)
    .select();

  return { data, error };
};

export const getUnreadMessageCount = async (userId) => {
  const { count, error } = await supabase
    .from('dm_messages')
    .select('*', { count: 'exact', head: true })
    .neq('sender_id', userId)
    .is('read_at', null)
    .is('deleted_at', null);

  return { count: count || 0, error };
};

// Functions for file uploads in messages
export const uploadMessageAttachment = async (file, userId) => {
  // Validate file before upload
  const validation = validateFileUpload(file, { maxSize: MAX_ATTACHMENT_SIZE });
  if (!validation.valid) {
    return { data: null, error: { message: validation.error } };
  }

  const fileName = `${userId}/${Date.now()}-${file.name}`;

  const { data, error } = await supabase.storage
    .from('message-attachments')
    .upload(fileName, file);

  if (error) {
    return { data: null, error };
  }

  // P1-SEC: Use signed URL instead of public URL for private bucket
  // message-attachments is a private bucket — getPublicUrl returns a URL
  // that won't be accessible without auth. Signed URLs provide time-limited access.
  const { data: signedUrlData, error: signedUrlError } = await supabase.storage
    .from('message-attachments')
    .createSignedUrl(fileName, 3600); // 1 hour expiry

  const url = signedUrlData?.signedUrl || null;

  return { data: { path: fileName, url }, error: signedUrlError };
};

export const fetchMentors = async () => {
  const { data, error } = await supabase
    .from('mentors')
    .select(`
      *,
      profiles(*)
    `)
    .eq('is_available', true);
  return { data, error };
};

export const createMentorshipRequest = async (requestData) => {
  const { mentor_id, message, goals } = requestData || {};
  const { data, error } = await supabase.rpc('mentorship_request_create', {
    p_mentor_id: mentor_id,
    p_message: message ?? null,
    p_goals: goals ?? null,
  });
  return { data, error };
};

// Networking Groups Functions
// NOTE: Prefer using fetchGroupsRpc from '../api/groups' for new code.
// This function is kept for backward compatibility but the RPC version
// handles role-aware filtering (employer exclusion, alumni_only, etc.) at the DB level.

// Fetch all groups with optional filtering
export const fetchGroups = async (options = {}) => {
  const {
    searchQuery = '',
    tags = [],
    sortBy = 'created_at',
    sortOrder = 'desc',
    limit = 100,
    isAdmin = false,
    currentUserId = null,
    userRole = null,
  } = options;

  // Base selection without profiles embed (avoid RLS errors). If you need creator identity, hydrate from alumni_directory_public at call site.
  // Include alumni_only column for frontend filtering
  const baseSelect = `*`;

  // Admin path: fetch all groups
  if (isAdmin) {
    let adminQ = supabase
      .schema('public').from('groups')
      .select(baseSelect)
      .eq('is_archived', false)
      .order(sortBy, { ascending: sortOrder === 'asc' })
      .limit(limit);
    if (searchQuery) adminQ = adminQ.ilike('name', `%${searchQuery}%`);
    if (tags && tags.length > 0) adminQ = adminQ.contains('tags', tags);
    const { data, error } = await adminQ;
    return { data, error };
  }

  // Special case: Employers only see groups they are explicitly invited to (i.e., where they are members)
  if (userRole === 'employer') {
    if (!currentUserId) return { data: [], error: null };
    const { data: memRows, error: memErr } = await supabase
      .schema('public').from('group_members')
      .select('group_id')
      .eq('user_id', currentUserId);
    if (memErr) return { data: null, error: memErr };
    const groupIds = (memRows || []).map(r => r.group_id);
    if (groupIds.length === 0) return { data: [], error: null };
    let q = supabase
      .schema('public').from('groups')
      .select(`*`)
      .in('id', groupIds)
      .order(sortBy, { ascending: sortOrder === 'asc' })
      .limit(limit);
    if (searchQuery) q = q.ilike('name', `%${searchQuery}%`);
    if (tags && tags.length > 0) q = q.contains('tags', tags);
    const { data, error } = await q;
    // mark is_member true
    const flagged = (data || []).map(g => ({ ...g, is_member: true }));
    return { data: flagged, error };
  }

  // Non-admin path: public groups + private groups where user is a member
  let publicQ = supabase
    .schema('public').from('groups')
    .select(baseSelect)
    .eq('is_private', false)
    .order(sortBy, { ascending: sortOrder === 'asc' })
    .limit(limit);
  if (searchQuery) publicQ = publicQ.ilike('name', `%${searchQuery}%`);
  if (tags && tags.length > 0) publicQ = publicQ.contains('tags', tags);

  const [{ data: pub, error: pubErr }, memberRes] = await Promise.all([
    publicQ,
    (async () => {
      if (!currentUserId) return { data: [], error: null };
      // Step 1: fetch membership group ids only (avoid nested embeds that can trip RLS recursion)
      const { data: memRows, error: memErr } = await supabase
        .schema('public').from('group_members')
        .select('group_id')
        .eq('user_id', currentUserId);
      if (memErr) return { data: null, error: memErr };
      const groupIds = (memRows || []).map(r => r.group_id);
      if (groupIds.length === 0) return { data: [], error: null };
      // Step 2: fetch those groups separately with the same base select
      const { data: groups, error: gErr } = await supabase
        .schema('public').from('groups')
        .select(baseSelect)
        .in('id', groupIds);
      if (gErr) return { data: null, error: gErr };
      // Mark membership flag on rows
      const withFlag = (groups || []).map(g => ({ ...g, is_member: true }));
      return { data: withFlag, error: null };
    })()
  ]);

  if (pubErr) return { data: null, error: pubErr };
  if (memberRes.error) return { data: null, error: memberRes.error };

  const membershipMap = new Map();
  (memberRes.data || []).forEach(g => membershipMap.set(g.id, true));

  // Merge public + member groups, prefer member flag
  const merged = [];
  const seen = new Set();
  (pub || []).forEach(g => {
    const is_member = membershipMap.get(g.id) || false;
    merged.push({ ...g, is_member });
    seen.add(g.id);
  });
  (memberRes.data || []).forEach(g => {
    if (!seen.has(g.id)) merged.push(g);
  });

  // Apply client-side filters that weren't applicable to member join select
  // Policy: For non-admins, only show approved, non-archived, public groups (plus any groups the user is a member of)
  let filtered = merged.filter(g => {
    if (isAdmin) return true;
    if (g.is_member) return true;
    return g.is_approved === true && g.is_archived === false && g.is_private === false;
  });
  if (searchQuery) {
    const q = searchQuery.toLowerCase();
    filtered = filtered.filter(g => (g.name || '').toLowerCase().includes(q));
  }
  if (tags && tags.length > 0) {
    filtered = filtered.filter(g => Array.isArray(g.tags) && tags.every(t => g.tags.includes(t)));
  }

  return { data: filtered, error: null };
};

// For backward compatibility
export const fetchPublicGroups = async () => {
  return fetchGroups({ includePrivate: false });
};



// Total member count for hasMore pagination in UI
export const fetchGroupMemberCount = async (groupId) => {
  const { count, error } = await supabase
    .schema('public')
    .from('group_members')
    .select('*', { count: 'exact', head: true })
    .eq('group_id', groupId)
    .eq('status', 'approved');
  return { count: count ?? 0, error };
};

// Create a new group (backend triggers will set creator/admin membership)
export const createGroup = async (groupData) => {
  await guardEmployers();
  await ensureValidSession();
  // Use the secure RPC function to create group and add admin in one step
  const { data, error } = await supabase
    .schema('public')
    .rpc('create_group_and_add_admin', {
      group_name: groupData.name,
      group_description: groupData.description || '',
      group_is_private: groupData.is_private || false,
      group_tags: groupData.tags || [],
    });
  return { data, error };
};

// Legacy group membership helpers (joinGroup, leaveGroup, requestGroupMembership)
// have been deprecated in favor of the RPC-based helpers in src/api/groups.js.
// New code should import from '../api/groups' instead.

/**
 * @deprecated Use joinGroupRpc from '../api/groups' instead.
 * Direct inserts to group_members are blocked by RLS for security.
 * The RPC handles employer exclusion, alumni_only checks, and duplicate prevention.
 */
export const addGroupMember = async (groupId, userId, role = 'member') => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public').from('group_members')
    .insert([{ group_id: groupId, user_id: userId, role }])
    .select()
    .single();
  return { data, error };
};

// Fetch posts from a specific group
export const fetchGroupPosts = async (groupId, options = {}) => {
  const { cursor = null, limit = 10 } = options;
  let q = supabase
    .schema('public').from('group_posts')
    .select(`
      *,
      user_id:author_id,
      author:profiles!group_posts_author_id_fkey(id, full_name, avatar_url, headline)
    `)
    .eq('group_id', groupId)
    .is('parent_post_id', null)
    .order('created_at', { ascending: false })
    .limit(limit);
  if (cursor) {
    q = q.lt('created_at', cursor.created_at || new Date().toISOString());
  }
  const { data, error } = await q;
  return { data, error };
};

// Fetch comments (replies) for a post (legacy helper; CommentsThread uses api/comments.js)
export const fetchPostComments = async (postId) => {
  const { data, error } = await supabase
    .schema('public').from('group_comments')
    .select(`
      *,
      author:profiles!group_comments_author_id_fkey(id, full_name, avatar_url, headline)
    `)
    .eq('post_id', postId)
    .order('created_at', { ascending: true });
  return { data, error };
};

// Create a new post in a group (postData may contain legacy user_id instead of author_id)
export const createGroupPost = async (postData) => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public').from('group_posts')
    .insert([postData])
    .select('*, user_id:author_id, author:profiles!group_posts_author_id_fkey(id, full_name, avatar_url, headline)')
    .single();
  return { data, error };
};

// Delete a post from a group
export const deleteGroupPost = async (postId) => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public').from('group_posts')
    .delete()
    .eq('id', postId);
  return { data, error };
};

// Update a post in a group (content and/or image)
export const updateGroupPost = async (postId, updates) => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public').from('group_posts')
    .update(updates)
    .eq('id', postId)
    .select('*, user_id:author_id, author:profiles!group_posts_author_id_fkey(id, full_name, avatar_url, headline)')
    .single();
  return { data, error };
};

/**
 * @deprecated Use removeMemberRpc from '../api/groups' instead.
 * The RPC enforces last-admin safety and proper authorization.
 */
export const removeGroupMember = async (groupId, userId) => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public')
    .rpc('remove_member', { p_group_id: groupId, p_user_id: userId });
  return { data, error };
};

// Update group details
export const updateGroupDetails = async (groupId, updates) => {
  await guardEmployers();
  const { data, error } = await supabase
    .schema('public').from('groups')
    .update(updates)
    .eq('id', groupId)
    .select()
    .single();
  return { data, error };
};

// Helper to guard employer role for group mutations
// UX-ONLY: This is a defense-in-depth client-side check. The source of truth
// for employer restrictions is RLS policies on the backend. Do not rely on
// this function alone for security — it can be bypassed by modifying client
// requests. All employer-restricted operations must have matching RLS policies.
export async function guardEmployers() {
  const { data: auth, error: authError } = await supabase.auth.getUser();
  if (authError) throw authError;
  const uid = auth?.user?.id;
  if (!uid) {
    const err = new Error('Not authenticated');
    err.code = 'AUTH_REQUIRED';
    throw err;
  }
  // Resolve role via the canonical app_role_of() RPC (profiles has no `role` column in V2 schema).
  const { data: role, error: roleError } = await supabase
    .schema('public')
    .rpc('app_role_of', { p_user_id: uid });
  if (roleError) throw roleError;
  if (role === 'employer') {
    const err = new Error('Employers cannot perform this action.');
    err.code = 'EMPLOYER_POLICY';
    throw err;
  }
}

/**
 * @deprecated Use setMemberRoleRpc from '../api/groups' instead.
 * The RPC enforces last-admin safety and proper authorization.
 */
export const setMemberRole = async (groupId, userId, role) => {
  const { data, error } = await supabase
    .schema('public')
    .rpc('set_member_role', { p_group_id: groupId, p_user_id: userId, p_role: role });
  return { data, error };
};

/**
 * @deprecated Use deleteGroupRpc from '../api/groups' instead.
 * The RPC enforces proper authorization and cascades deletes safely.
 */
export const deleteGroup = async (groupId) => {
  const { data, error } = await supabase
    .schema('public').from('groups')
    .delete()
    .eq('id', groupId)
    .select()
    .single();
  return { data, error };
};

/**
 * Fetch a compact summary of the current user's most recent group memberships.
 * Uses the canonical group_members table for both active and pending states.
 * Annotates each row with a membership state: 'active' | 'pending'.
 */
export async function fetchMyGroupsSummary(limit = 3, userId) {
  if (!userId) return { data: [], error: null };

  const max = Math.max(1, limit || 1);

  // Fetch active memberships and pending requests in parallel from canonical table
  const [activeRes, pendingRes] = await Promise.all([
    supabase
      .schema('public').from('group_members')
      .select('group_id, joined_at, created_at')
      .eq('user_id', userId)
      .eq('status', 'approved')
      .order('joined_at', { ascending: false })
      .limit(max * 2),
    supabase
      .schema('public').from('group_members')
      .select('group_id, status, created_at')
      .eq('user_id', userId)
      .eq('status', 'pending')
      .order('created_at', { ascending: false })
      .limit(max * 2),
  ]);

  if (activeRes.error) return { data: [], error: activeRes.error };
  if (pendingRes.error) return { data: [], error: pendingRes.error };

  const combinedMap = new Map();

  // Active memberships take precedence for a group
  (activeRes.data || []).forEach((m) => {
    const ts = m.joined_at || m.created_at;
    combinedMap.set(m.group_id, {
      group_id: m.group_id,
      ts,
      state: 'active',
    });
  });

  // Pending memberships only fill in groups where there is no active membership
  (pendingRes.data || []).forEach((m) => {
    if (!combinedMap.has(m.group_id)) {
      const ts = m.created_at;
      combinedMap.set(m.group_id, {
        group_id: m.group_id,
        ts,
        state: 'pending',
      });
    }
  });

  const combinedList = Array.from(combinedMap.values())
    .sort((a, b) => {
      const ta = a.ts ? new Date(a.ts).getTime() : 0;
      const tb = b.ts ? new Date(b.ts).getTime() : 0;
      return tb - ta;
    })
    .slice(0, max);

  if (combinedList.length === 0) return { data: [], error: null };

  const ids = combinedList.map((m) => m.group_id);

  // Hydrate group metadata
  const { data: groups, error: gErr } = await supabase
    .schema('public').from('groups')
    .select('id, name, group_avatar_url, is_private, is_archived, is_admin_only_posts, is_approved, approval_status, tags, created_at')
    .in('id', ids);
  if (gErr) return { data: [], error: gErr };

  const byId = Object.fromEntries((groups || []).map((g) => [g.id, g]));
  const merged = combinedList
    .map((m) => {
      const g = byId[m.group_id];
      if (!g) return null; // RLS may hide some groups
      return { ...g, joined_at: m.ts, state: m.state };
    })
    .filter(Boolean);

  return { data: merged, error: null };
}

// Upload group avatar
export const uploadGroupAvatar = async (file, groupId) => {
  try {
    // Validate file before upload
    const validation = validateFileUpload(file, { maxSize: MAX_IMAGE_SIZE });
    if (!validation.valid) {
      return { error: { message: validation.error } };
    }

    const fileExt = getFileExtension(file.name);
    const filePath = `${groupId}/avatar.${fileExt}`;
    const bucketName = 'group_avatars';

    const { error: uploadError } = await supabase.storage
      .from(bucketName)
      .upload(filePath, file, {
        cacheControl: '3600',
        upsert: false,
        contentType: file.type || 'image/png',
      });

    if (uploadError) {
      logger.error('Upload error:', uploadError);
      return { error: uploadError };
    }

    const { data: urlData } = supabase.storage
      .from(bucketName)
      .getPublicUrl(filePath);

    // Update group with new avatar URL
    const { data, error } = await updateGroupDetails(groupId, {
      group_avatar_url: urlData.publicUrl
    });

    return { data, error, url: urlData.publicUrl };
  } catch (err) {
    logger.error('Error in uploadGroupAvatar:', err);
    return { error: err };
  }
};

// Upload post image to group_posts/{groupId}/{postId}/...
export const uploadPostImage = async (file, groupId, postId) => {
  try {
    // Validate file before upload
    const validation = validateFileUpload(file, { maxSize: MAX_IMAGE_SIZE });
    if (!validation.valid) {
      return { error: { message: validation.error } };
    }

    const safeName = file.name.replace(/[^a-zA-Z0-9_.-]/g, '_');
    const filePath = `${groupId}/${postId}/${Date.now()}-${safeName}`;
    const bucketName = 'group_posts';
    const { error: uploadError } = await supabase.storage
      .from(bucketName)
      .upload(filePath, file, {
        cacheControl: '3600',
        upsert: false,
        contentType: file.type || 'image/png',
      });
    if (uploadError) {
      return { error: uploadError };
    }
    const { data: urlData } = supabase.storage
      .from(bucketName)
      .getPublicUrl(filePath);
    return { url: urlData.publicUrl, error: null };
  } catch (err) {
    return { error: err };
  }
};

export const fetchMentorshipRequests = async (userId) => {
  const [sentRes, receivedRes] = await Promise.all([
    supabase
      .from('v_my_mentorship_requests')
      .select('*')
      .eq('mentee_id', userId),
    supabase
      .from('v_my_mentorship_dashboard')
      .select('*')
      .eq('mentor_id', userId),
  ]);

  if (sentRes.error) return { data: null, error: sentRes.error };
  if (receivedRes.error) return { data: null, error: receivedRes.error };

  const sentRows = sentRes.data || [];
  const receivedRows = receivedRes.data || [];

  const data = [
    ...receivedRows.map((r) => ({
      id: r.id,
      status: r.status,
      created_at: r.created_at,
      mentor_id: r.mentor_id,
      mentee_id: r.mentee_id,
      mentor: { id: r.mentor_id },
      mentee: { id: r.mentee_id },
    })),
    ...sentRows.map((r) => ({
      id: r.id,
      status: r.status,
      created_at: r.created_at,
      mentor_id: r.mentor_id,
      mentee_id: r.mentee_id,
      mentor: { id: r.mentor_id },
      mentee: { id: r.mentee_id },
    })),
  ];

  return { data, error: null };
};

/**
 * Check if two users are connected (accepted/connected status)
 * @param {string} currentUserId - Current user's ID
 * @param {string} peerId - Other user's ID
 * @returns {Promise<boolean>} - True if connected, false otherwise
 */
export const checkConnectionStatus = async (currentUserId, peerId) => {
  if (!currentUserId || !peerId || currentUserId === peerId) {
    return false;
  }

  try {
    // Try RPC function first (most efficient)
    const { data, error } = await supabase.rpc('are_users_connected', {
      a: currentUserId,
      b: peerId
    });

    if (!error && data !== null) {
      return data;
    }

    // Fallback: direct query if RPC not available
    const { data: connection, error: connError } = await supabase
      .from('connections')
      .select('id, status')
      .or(`and(requester_id.eq.${currentUserId},recipient_id.eq.${peerId}),and(requester_id.eq.${peerId},recipient_id.eq.${currentUserId})`)
      .in('status', ['accepted', 'connected'])
      .maybeSingle();

    if (connError) {
      logger.error('Error checking connection status:', connError);
      return false;
    }

    return !!connection;
  } catch (err) {
    logger.error('Error in checkConnectionStatus:', err);
    return false;
  }
};

