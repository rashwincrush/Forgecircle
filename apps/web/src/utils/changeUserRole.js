import { toast } from 'react-hot-toast';
import { supabase } from './supabase';

// Canonical constituent roles (profiles.primary_role — UI/data only, NOT authz).
// profiles.role was dropped during SSOT migration; primary_role is the non-authoritative
// profile classification field that replaced it.
const CONSTITUENT_ROLES = ['alumni', 'student', 'employer', 'recruiter', 'mentor', 'faculty'];

// Legacy-to-canonical authz role mapping (for assign_tenant_role RPC).
// 'super_admin' is a legacy UI label; the canonical tenant authz equivalent
// is 'institute_owner'. 'admin' maps directly to the canonical 'admin' enum.
const LEGACY_TO_CANONICAL_TENANT_ROLE = {
  admin: 'admin',
  super_admin: 'institute_owner',
  placement_officer: 'placement_officer',
  moderator: 'moderator',
  staff: 'staff',
  tenant_admin: 'tenant_admin',
  institute_owner: 'institute_owner',
};

// All roles accepted by the legacy ALLOWED_ROLES (kept for backward compat).
const ALLOWED_ROLES = [
  ...CONSTITUENT_ROLES,
  'admin',
  'super_admin',
  'placement_officer',
];

/**
 * Shared helper for changing a user's role safely.
 * - Constituent roles (alumni/student/employer/...) → updates profiles.primary_role
 * - Authz roles (admin/super_admin/placement_officer) → calls assign_tenant_role RPC
 *   which enforces canonical hierarchy via can_assign_tenant_role (P2).
 * - Enforces "no self-role-change" guard as defense in depth.
 *
 * @param {Object} params
 * @param {string} params.userId - Target user ID
 * @param {string} params.currentUserId - Requester user ID (for self-change guard)
 * @param {string} params.oldRole - Previous role (legacy string, for audit/logging)
 * @param {string} params.newRole - New role (legacy or canonical string)
 * @param {string} [params.tenantId] - Tenant ID for authz role changes.
 *   Required for authz roles. If omitted, attempts to resolve from session.
 * @returns {Promise<{success: boolean, error?: string}>}
 */
export async function changeUserRole({ userId, currentUserId, oldRole, newRole, tenantId }) {
  if (!userId) {
    const message = 'Missing user id.';
    toast.error(message);
    return { success: false, error: message };
  }

  if (!ALLOWED_ROLES.includes(newRole)) {
    const message = 'Invalid role';
    toast.error(message);
    return { success: false, error: message };
  }

  // Defense in depth: prevent any self-role-change
  if (currentUserId && userId === currentUserId) {
    const message = 'You cannot change your own role.';
    toast.error(message);
    return { success: false, error: message };
  }

  // Path 1: Constituent role change → update profiles.primary_role directly.
  // This is a data field (UI/persona), NOT an authorization grant.
  if (CONSTITUENT_ROLES.includes(newRole)) {
    const { error: updateError } = await supabase
      .from('profiles')
      .update({ primary_role: newRole })
      .eq('id', userId);

    if (updateError) {
      const message = updateError.message || 'Failed to update user role.';
      toast.error(message);
      return { success: false, error: message };
    }

    toast.success(`User role updated to ${newRole}.`);
    return { success: true };
  }

  // Path 2: Authz role change → call canonical assign_tenant_role RPC.
  // The RPC enforces hierarchy via can_assign_tenant_role (P2) and logs to
  // role_assignment_log. No client-side super_admin count needed — the RPC
  // has the last-super-admin guard server-side.
  const canonicalRole = LEGACY_TO_CANONICAL_TENANT_ROLE[newRole];
  if (!canonicalRole) {
    const message = `Cannot map role '${newRole}' to a canonical tenant role.`;
    toast.error(message);
    return { success: false, error: message };
  }

  if (!tenantId) {
    // Try to resolve from session via get_app_context RPC
    const { data: ctx, error: ctxError } = await supabase.rpc('get_app_context');
    if (ctxError || !ctx?.active_tenant_id) {
      const message = 'Tenant ID is required for authorization role changes.';
      toast.error(message);
      return { success: false, error: message };
    }
    tenantId = ctx.active_tenant_id;
  }

  const { error: roleError } = await supabase.rpc('assign_tenant_role', {
    p_tenant_id: tenantId,
    p_target_user_id: userId,
    p_new_role: canonicalRole,
  });

  if (roleError) {
    const message = roleError.message || 'Failed to update user role.';
    toast.error(message);
    return { success: false, error: message };
  }

  toast.success(`User assigned as ${newRole}.`);
  return { success: true };
}
