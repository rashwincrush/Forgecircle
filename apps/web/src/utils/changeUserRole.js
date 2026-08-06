import { toast } from 'react-hot-toast';
import { supabase } from './supabase';

// Canonical tenant roles. Everything else is either a profile capability
// (mentor) or a group/company persona (recruiter, faculty) — not a tenant role.
const CANONICAL_TENANT_ROLES = [
  'student',
  'alumni',
  'employer',
  'placement_officer',
  'admin',
  'institute_admin',
  'institute_owner',
];

// UI may still use 'super_admin' as a legacy label for the top-level tenant owner.
const LEGACY_TO_CANONICAL = {
  super_admin: 'institute_owner',
};

/**
 * Shared helper for changing a user's tenant role safely.
 * - Only canonical tenant roles are accepted.
 * - Calls the assign_tenant_role RPC, which enforces hierarchy.
 * - Enforces "no self-role-change" guard as defense in depth.
 */
export async function changeUserRole({ userId, currentUserId, newRole, tenantId }) {
  if (!userId) {
    const message = 'Missing user id.';
    toast.error(message);
    return { success: false, error: message };
  }

  const canonicalRole = LEGACY_TO_CANONICAL[newRole] || newRole;
  if (!CANONICAL_TENANT_ROLES.includes(canonicalRole)) {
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

  if (!tenantId) {
    const { data: ctx, error: ctxError } = await supabase.rpc('get_app_context');
    if (ctxError || !ctx?.active_tenant_id) {
      const message = 'Institution ID is required for authorization role changes.';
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
