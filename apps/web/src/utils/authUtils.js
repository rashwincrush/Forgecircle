/**
 * authUtils.js — Pure utility functions and constants extracted from AuthContext.
 *
 * These functions have no React state dependencies and are safe to use outside
 * the AuthProvider. Extracted as part of P1-4 (AuthContext decomposition).
 *
 * SECURITY: These functions handle JWT tokens but only extract metadata
 * (session_id, expiry). They never decode or expose token secrets.
 */

/**
 * Create a non-reversible fingerprint hash of a token for logging/debugging.
 * Returns format: "h<length>_<hex_hash>" — safe to log, cannot reverse to token.
 */
export const fingerprintToken = (token) => {
  if (!token) return null;
  try {
    let hash = 0;
    const str = String(token);
    for (let i = 0; i < str.length; i += 1) {
      hash = (hash * 31 + str.charCodeAt(i)) | 0;
    }
    const hex = (hash >>> 0).toString(16);
    return `h${str.length}_${hex}`;
  } catch (_) {
    return null;
  }
};

/**
 * Extract the session_id (UUID) from a Supabase JWT access_token.
 * Supabase JWTs include a `session_id` claim that uniquely identifies the session.
 */
export const extractSessionId = (accessToken) => {
  if (!accessToken || typeof accessToken !== 'string') return null;
  try {
    const parts = accessToken.split('.');
    if (parts.length !== 3) return null;
    const payload = JSON.parse(atob(parts[1]));
    return payload?.session_id || null;
  } catch (_) {
    return null;
  }
};

/**
 * Extract the JWT expiry timestamp (seconds since epoch) from the access_token.
 */
export const extractJwtExpiry = (accessToken) => {
  if (!accessToken || typeof accessToken !== 'string') return null;
  try {
    const parts = accessToken.split('.');
    if (parts.length !== 3) return null;
    const payload = JSON.parse(atob(parts[1]));
    return payload?.exp || null;
  } catch (_) {
    return null;
  }
};

/**
 * PREVIEW-ONLY mock permissions for role preview and local auth bypass.
 *
 * *** NOT A PRODUCTION AUTHORITY — DO NOT USE FOR ACCESS CONTROL ***
 * This constant is used ONLY for:
 *   1. Dev auth bypass (local development mock sessions, hard-blocked in production)
 *   2. Admin "View As Role" preview (UI-only rendering; backend RLS enforces real perms)
 *
 * Renamed from DEV_MOCK_PERMISSIONS to PREVIEW_MOCK_PERMISSIONS on 2026-07-28 to
 * make the intent explicit: this is for preview mode only, not development auth.
 *
 * The production authorization path uses canonicalPermissions from get_app_context()
 * / get_my_permissions() RPC results exclusively. See AuthContext.hasPermission().
 *
 * Design note: "mentor" and "mentee" are NOT separate roles — they are profile flags
 * (is_mentor, is_mentee boolean columns on profiles). This is intentional: a user can
 * be both mentor and mentee simultaneously, and mentorship capabilities are gated by
 * the request:mentorship and manage:mentorship permissions on their base role.
 */
export const PREVIEW_MOCK_PERMISSIONS = {
  // Alumni role permissions
  alumni: [
    'access:dashboard',
    'view:jobs',
    'apply:jobs',
    'view:job_applications',
    'access:events',
    'view:alumni_directory',
    'request:mentorship',
    'become:mentor',
    'access:groups',
    'access:news',
    'message:users',
    'access:profile_settings',
    'manage:mentor_profile',
    'manage:mentee_requests',
    'chat:mentees',
    'manage:mentoring_slots',
  ],
  employer: [
    'access:dashboard',
    'view:jobs',            // allow Job Portal menu visibility
    'post:jobs',
    'manage:jobs',
    'view:job_applications',
    'manage:company_profile',
    'access:events',
    'events:create',        // allow employers to create recruitment events
    'access:news',
    'access:profile_settings',
    'message:users',        // allow employers to message candidates
  ],
  admin: [
    'access:all',
    'access:events',
    'events:create',
  ],
  super_admin: [
    'access:all',
    'access:events',
    'events:create',
    'view:feedback_reports',
    'manage_settings',
  ],
  institute_owner: [
    'access:all',
    'access:events',
    'events:create',
    'view:feedback_reports',
    'manage_settings',
  ],
  student: [
    'access:dashboard',
    'view:jobs',
    'apply:jobs',
    'access:events',
    'view:alumni_directory',
    'request:mentorship',
    'access:groups',
    'access:news',
    'message:users',
    'access:profile_settings',
  ],
  placement_officer: [
    'access:dashboard',
    'access:placement',
    'manage:company_crm',
    'manage:placement_drives',
    'view:placement_reports',
    'view:jobs',
    'access:events',
    'access:groups',
    'message:users',
    'access:profile_settings',
  ],
  viewer: [
    'access:dashboard',
    'view:jobs',
    'access:events',
    'view:alumni_directory',
    'access:news',
    'access:profile_settings',
  ],
  platform_owner: [
    'access:all',
    'view:feedback_reports',
    'manage_settings',
  ],
  platform_admin: [
    'access:all',
    'view:feedback_reports',
    'manage_settings',
  ],
  implementation_officer: [
    'access:all',
    'access:events',
    'events:create',
  ],
};

// derivePermissions() was removed as part of SSOT migration gap closure.
// It was dead code (never imported) and used PREVIEW_MOCK_PERMISSIONS (formerly BASE_PERMISSIONS)
// as an authority, which violated the SSOT invariant. The production authorization path uses
// canonicalPermissions from get_app_context() exclusively.
