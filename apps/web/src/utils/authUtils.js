/**
 * authUtils.js — Pure utility functions and constants extracted from AuthContext.
 *
 * These functions have no React state dependencies and are safe to use outside
 * the AuthProvider. Extracted as part of P1-4 (AuthContext decomposition).
 *
 * SECURITY: These functions handle JWT tokens but only extract metadata
 * (session_id, expiry). They never decode or expose token secrets.
 */

import { isAdminLike } from './roles';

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
 * Base permissions for each role (full capabilities when fully approved).
 *
 * Design note: "mentor" and "mentee" are NOT separate roles — they are profile flags
 * (is_mentor, is_mentee boolean columns on profiles). This is intentional: a user can
 * be both mentor and mentee simultaneously, and mentorship capabilities are gated by
 * the request:mentorship and manage:mentorship permissions on their base role.
 *
 * Canonical role additions: viewer, institute_owner, platform_owner, platform_admin,
 * implementation_officer. These are offline fallbacks while AuthContext migrates to
 * get_my_permissions() RPC results.
 */
export const BASE_PERMISSIONS = {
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

/**
 * Derive the effective permission set for a user based on role, approval status,
 * and read-only account flag.
 *
 * - Admin/super_admin/placement_officer always keep full permissions
 * - Rejected users get empty permissions
 * - Fully approved users get full base permissions
 * - Pending users get a restricted subset (access + view only)
 * - Read-only/blocked users get only access:dashboard
 */
export function derivePermissions(role, approvalFlags, isReadOnlyAccount) {
  const base = BASE_PERMISSIONS[role] || [];
  const approvalStatus = approvalFlags?.approvalStatus || 'pending';
  const isFullyApproved = approvalFlags?.isFullyApproved ?? false;

  // Admin, super_admin, and placement_officer always keep full permissions
  if (isAdminLike(role)) {
    return base;
  }

  // If rejected, return an empty permission set (they are normally redirected)
  if (approvalStatus === 'rejected') {
    return [];
  }

  // If fully approved -> full base permissions
  if (isFullyApproved) {
    return base;
  }

  // Pending logic per role
  if (role === 'student' || role === 'alumni') {
    return [
      'access:dashboard',
      'access:profile_settings',
      // Allow read-only listings, including browsing the alumni directory
      'view:jobs',
      'access:events',
      'view:alumni_directory',
    ];
  }

  if (role === 'employer') {
    return [
      'access:dashboard',
      'view:jobs',
      'access:events',
      'access:profile_settings',
      'message:users',
    ];
  }

  // Default: fallback to base permissions
  let permissions = [...base];

  if (!isFullyApproved) {
    permissions = permissions.filter((perm) => {
      if (perm.startsWith('access:')) return true;
      if (perm.startsWith('view:')) return true;
      if (perm === 'access:profile_settings') return true;
      return false;
    });
  }

  if (isReadOnlyAccount && !isAdminLike(role)) {
    // BLOCKED_USER_FULLY_RESTRICTED: read-only/blocked users can only access dashboard
    // to view account status/blocked banner. All other protected routes redirect to /access-denied.
    permissions = ['access:dashboard'];
  }

  return permissions;
}
