// src/api/apiHelpers.js
// Shared API error handler, response standardizer, and auth guards.
//
// SSOT: Client-side guards use canonical permission checks via get_app_context()
// and has_tenant_permission / has_platform_permission RPCs. These are UI-level
// defense-in-depth only — backend RLS + protected RPCs remain the sole security
// authority. No hardcoded role arrays.

import { supabase } from '../utils/supabase';

export const DEFAULT_PAGE_SIZE = 20;

// Canonical permission keys for admin-level guards.
const ADMIN_PERMISSIONS = ['admin.console.access', 'tenant.members.manage', 'platform.tenants.manage', 'platform.tenants.manage.io', 'platform.tenants.manage.csm', 'platform.tenants.manage.am'];
const SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage', 'platform.tenants.manage.io', 'platform.tenants.manage.csm', 'platform.tenants.manage.am', 'platform.users.invite'];

/**
 * Client-side admin guard for api/*.js helpers.
 * Uses canonical permission checks via has_tenant_permission / has_platform_permission RPCs.
 * Returns the first matching permission key, or throws ADMIN_REQUIRED.
 */
export async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    const err = new Error('Not authenticated');
    err.code = 'UNAUTHORIZED';
    throw err;
  }

  // Check platform-level admin permissions first
  for (const perm of ADMIN_PERMISSIONS) {
    const { data: hasPerm } = await supabase.rpc('has_platform_permission', { p_permission_name: perm });
    if (hasPerm === true) return perm;
  }

  // Resolve current tenant ID for tenant-level permission checks
  const { data: tenantId } = await supabase.rpc('current_tenant_id');
  if (tenantId) {
    for (const perm of ADMIN_PERMISSIONS) {
      const { data: hasPerm } = await supabase.rpc('has_tenant_permission', {
        p_tenant_id: tenantId,
        p_permission_name: perm,
      });
      if (hasPerm === true) return perm;
    }
  }

  const err = new Error('Admin access required for this operation.');
  err.code = 'ADMIN_REQUIRED';
  throw err;
}

/**
 * Client-side super-admin guard for api/*.js helpers.
 * Uses canonical platform permission checks via has_platform_permission RPC.
 * Returns the first matching permission key, or throws SUPER_ADMIN_REQUIRED.
 */
export async function requireSuperAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    const err = new Error('Not authenticated');
    err.code = 'UNAUTHORIZED';
    throw err;
  }

  for (const perm of SUPER_ADMIN_PERMISSIONS) {
    const { data: hasPerm } = await supabase.rpc('has_platform_permission', { p_permission_name: perm });
    if (hasPerm === true) return perm;
  }

  const err = new Error('Super admin access required for this operation.');
  err.code = 'SUPER_ADMIN_REQUIRED';
  throw err;
}

/**
 * Wrap an async API function so it always returns a standard envelope.
 * On success: { data, error: null }
 * On failure: { data: null, error: { message, code } }
 * @template T
 * @param {(...args: any[]) => Promise<T>} fn
 * @returns {(...args: any[]) => Promise<{ data: T|null, error: { message: string, code: string|null }|null }>}
 */
export function withErrorHandler(fn) {
  return async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      const safe = sanitizeError(error);
      return { data: null, error: safe };
    }
  };
}

/**
 * Strip sensitive info (stack traces, hints, details) from Supabase/Postgrest
 * errors before exposing them to the UI. Returns a minimal { message, code }.
 * @param {Error & { code?: string, hint?: string, details?: string }} error
 * @returns {{ message: string, code: string|null }}
 */
export function sanitizeError(error) {
  const raw = String(error?.message || 'Unknown error');
  // Drop Postgrest hint/details which may leak schema info.
  const message = raw.split('\n')[0].slice(0, 300);
  // Use explicit code if present, otherwise map the PostgREST code.
  const code = error?.code ? mapPostgrestCode(error.code) : ERROR_CODES.INTERNAL_ERROR;
  return { message, code };
}

export const ERROR_CODES = {
  PERMISSION_DENIED: 'PERMISSION_DENIED',
  NOT_FOUND: 'NOT_FOUND',
  VALIDATION_ERROR: 'VALIDATION_ERROR',
  RATE_LIMIT_EXCEEDED: 'RATE_LIMIT_EXCEEDED',
  NETWORK_ERROR: 'NETWORK_ERROR',
  TIMEOUT: 'TIMEOUT',
  CONFLICT: 'CONFLICT',
  UNAUTHORIZED: 'UNAUTHORIZED',
  INTERNAL_ERROR: 'INTERNAL_ERROR',
};

// Map PostgREST error codes to our error codes
export function mapPostgrestCode(code) {
  if (!code) return ERROR_CODES.INTERNAL_ERROR;
  const map = {
    '42501': ERROR_CODES.PERMISSION_DENIED,
    '23505': ERROR_CODES.CONFLICT,
    '23514': ERROR_CODES.VALIDATION_ERROR,
    '42P01': ERROR_CODES.NOT_FOUND,
    'P0002': ERROR_CODES.NOT_FOUND,
  };
  return map[code] || ERROR_CODES.INTERNAL_ERROR;
}

/**
 * Clamp pagination params to safe defaults.
 * limit: 1..100 (default DEFAULT_PAGE_SIZE), offset: >= 0 (default 0).
 * @param {{ limit?: number, offset?: number }} [params]
 * @returns {{ limit: number, offset: number }}
 */
export function validatePagination({ limit, offset } = {}) {
  const safeLimit = Math.min(Math.max(Number(limit) || DEFAULT_PAGE_SIZE, 1), 100);
  const safeOffset = Math.max(Number(offset) || 0, 0);
  return { limit: safeLimit, offset: safeOffset };
}
