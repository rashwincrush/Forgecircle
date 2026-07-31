// tenantAccess.js — API module for consent-based tenant access requests
//
// Used by platform_support agents to request access to tenant data,
// and by tenant admins to approve/deny/revoke access.
//
// Flow:
//   1. Support agent calls requestTenantAccess() → tenant admins get notified
//   2. Tenant admin calls approveTenantAccess() → support agent gets notified
//   3. Support agent starts view-as (Phase 6 will gate start_impersonation on this)
//   4. Tenant admin can revokeTenantAccess() at any time → session ends immediately
//   5. Access auto-expires after duration (default 60 min)

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

/**
 * Request access to a tenant (support agent only).
 * @param {{ tenantId: string, reason: string, requestedRole?: string, metadata?: object }} params
 * @returns {Promise<{ success: boolean, requestId?: string, error?: string }>}
 */
export async function requestTenantAccess({ tenantId, reason, requestedRole, metadata }) {
  try {
    const { data, error } = await supabase.rpc('request_tenant_access', {
      p_tenant_id: tenantId,
      p_reason: reason,
      p_requested_role: requestedRole || null,
      p_metadata: metadata || {},
    });
    if (error) throw error;
    return {
      success: data?.success ?? false,
      requestId: data?.request_id,
      error: data?.success ? undefined : data?.error,
    };
  } catch (err) {
    logger.error('requestTenantAccess failed:', err);
    return { success: false, error: err.message };
  }
}

/**
 * Approve a pending access request (tenant admin only).
 * @param {{ requestId: string, durationMinutes?: number }} params
 * @returns {Promise<{ success: boolean, expiresAt?: string, error?: string }>}
 */
export async function approveTenantAccess({ requestId, durationMinutes = 60 }) {
  try {
    const { data, error } = await supabase.rpc('approve_tenant_access', {
      p_request_id: requestId,
      p_duration_minutes: durationMinutes,
    });
    if (error) throw error;
    return {
      success: data?.success ?? false,
      expiresAt: data?.expires_at,
      error: data?.success ? undefined : data?.error,
    };
  } catch (err) {
    logger.error('approveTenantAccess failed:', err);
    return { success: false, error: err.message };
  }
}

/**
 * Deny a pending access request (tenant admin only).
 * @param {{ requestId: string, denialReason?: string }} params
 * @returns {Promise<{ success: boolean, error?: string }>}
 */
export async function denyTenantAccess({ requestId, denialReason }) {
  try {
    const { data, error } = await supabase.rpc('deny_tenant_access', {
      p_request_id: requestId,
      p_denial_reason: denialReason || null,
    });
    if (error) throw error;
    return {
      success: data?.success ?? false,
      error: data?.success ? undefined : data?.error,
    };
  } catch (err) {
    logger.error('denyTenantAccess failed:', err);
    return { success: false, error: err.message };
  }
}

/**
 * Revoke active access immediately (tenant admin only).
 * Also ends any linked impersonation session.
 * @param {{ requestId: string }} params
 * @returns {Promise<{ success: boolean, error?: string }>}
 */
export async function revokeTenantAccess({ requestId }) {
  try {
    const { data, error } = await supabase.rpc('revoke_tenant_access', {
      p_request_id: requestId,
    });
    if (error) throw error;
    return {
      success: data?.success ?? false,
      error: data?.success ? undefined : data?.error,
    };
  } catch (err) {
    logger.error('revokeTenantAccess failed:', err);
    return { success: false, error: err.message };
  }
}

/**
 * Get access requests for the current tenant (tenant admin view).
 * @param {{ status?: string, limit?: number, offset?: number }} params
 * @returns {Promise<Array<object>>}
 */
export async function getMyTenantAccessRequests({ status, limit = 20, offset = 0 } = {}) {
  try {
    const { data, error } = await supabase.rpc('get_my_tenant_access_requests', {
      p_status: status || null,
      p_limit: limit,
      p_offset: offset,
    });
    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('getMyTenantAccessRequests failed:', err);
    return [];
  }
}

/**
 * Get the current support agent's access requests (all statuses).
 * @param {{ status?: string, limit?: number, offset?: number }} params
 * @returns {Promise<Array<object>>}
 */
export async function getMyAccessRequests({ status, limit = 20, offset = 0 } = {}) {
  try {
    const { data, error } = await supabase.rpc('get_my_access_requests', {
      p_status: status || null,
      p_limit: limit,
      p_offset: offset,
    });
    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('getMyAccessRequests failed:', err);
    return [];
  }
}

/**
 * Check if there's an active (approved, not expired) access request
 * for a given tenant. Used by the view-as UI to determine if access is granted.
 * @param {{ tenantId: string }} params
 * @returns {Promise<object|null>} Active request or null
 */
export async function getActiveAccessRequest({ tenantId }) {
  try {
    const { data, error } = await supabase.rpc('get_active_access_request', {
      p_tenant_id: tenantId,
    });
    if (error) throw error;
    return data && data.length > 0 ? data[0] : null;
  } catch (err) {
    logger.error('getActiveAccessRequest failed:', err);
    return null;
  }
}

/**
 * Subscribe to real-time changes on tenant_access_requests for the
 * current tenant. Used by tenant admins to see new requests instantly.
 * @param {{ tenantId: string, onChange: (payload) => void }} params
 * @returns {() => void} Unsubscribe function
 */
export function subscribeToTenantAccessRequests({ tenantId, onChange }) {
  const channel = supabase
    .channel(`tenant_access_requests:${tenantId}`)
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'tenant_access_requests',
        filter: `tenant_id=eq.${tenantId}`,
      },
      (payload) => onChange(payload)
    )
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}

/**
 * Subscribe to real-time changes on the current user's access requests.
 * Used by support agents to see approval/denial/revocation instantly.
 * @param {{ requesterId: string, onChange: (payload) => void }} params
 * @returns {() => void} Unsubscribe function
 */
export function subscribeToMyAccessRequests({ requesterId, onChange }) {
  const channel = supabase
    .channel(`my_access_requests:${requesterId}`)
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'tenant_access_requests',
        filter: `requester_id=eq.${requesterId}`,
      },
      (payload) => onChange(payload)
    )
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}
