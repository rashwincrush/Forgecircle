// src/api/apiHelpers.js
// Shared API error handler, response standardizer, and auth guards.

import { supabase } from '../utils/supabase';

export const DEFAULT_PAGE_SIZE = 20;

const ADMIN_TENANT_ROLES = ['tenant_owner', 'tenant_admin', 'super_admin', 'institute_owner'];
const ADMIN_PLATFORM_ROLES = ['platform_owner', 'platform_admin'];

/**
 * Client-side admin guard for api/*.js helpers.
 * Checks canonical tenant/platform memberships in the forge schema.
 */
const SUPER_ADMIN_TENANT_ROLES = ['super_admin', 'tenant_owner', 'institute_owner'];
const SUPER_ADMIN_PLATFORM_ROLES = ['platform_owner'];

export async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    const err = new Error('Not authenticated');
    err.code = 'UNAUTHORIZED';
    throw err;
  }

  const { data: membership } = await supabase
    .schema('public')
    .from('tenant_memberships')
    .select('tenant_role')
    .eq('user_id', user.id)
    .eq('is_active', true)
    .in('tenant_role', ADMIN_TENANT_ROLES)
    .maybeSingle();

  if (membership) return membership.tenant_role;

  const { data: platform } = await supabase
    .schema('public')
    .from('platform_memberships')
    .select('platform_role')
    .eq('user_id', user.id)
    .eq('is_active', true)
    .in('platform_role', ADMIN_PLATFORM_ROLES)
    .maybeSingle();

  if (platform) return platform.platform_role;

  const err = new Error('Admin access required for this operation.');
  err.code = 'ADMIN_REQUIRED';
  throw err;
}

/**
 * Client-side super-admin guard for api/*.js helpers.
 */
export async function requireSuperAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    const err = new Error('Not authenticated');
    err.code = 'UNAUTHORIZED';
    throw err;
  }

  const { data: membership } = await supabase
    .schema('public')
    .from('tenant_memberships')
    .select('tenant_role')
    .eq('user_id', user.id)
    .eq('is_active', true)
    .in('tenant_role', SUPER_ADMIN_TENANT_ROLES)
    .maybeSingle();

  if (membership) return membership.tenant_role;

  const { data: platform } = await supabase
    .schema('public')
    .from('platform_memberships')
    .select('platform_role')
    .eq('user_id', user.id)
    .eq('is_active', true)
    .in('platform_role', SUPER_ADMIN_PLATFORM_ROLES)
    .maybeSingle();

  if (platform) return platform.platform_role;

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
