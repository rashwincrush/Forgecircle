import { toast } from 'react-hot-toast';
import { supabase } from './supabase';

const ALLOWED_ROLES = ['alumni', 'student', 'employer', 'admin', 'super_admin', 'placement_officer'];

/**
 * Shared helper for changing a user's role safely.
 * - Uses safe_change_user_role RPC
 * - Enforces "last super_admin" guard on demotions
 * - Enforces "no self-role-change" guard as defense in depth
 *
 * Manual test cases:
 * 1) With 2 super_admins, demote one to admin -> should succeed.
 * 2) With 1 super_admin, attempt demotion -> should show error toast and not change role.
 * 3) Change a non-super_admin role (e.g. alumni -> employer) -> should succeed.
 * 4) Attempt to change your own role -> should show error toast and not change role.
 */
export async function changeUserRole({ userId, currentUserId, oldRole, newRole }) {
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

  // Defense in depth: prevent any self-role-change (promotion or demotion)
  if (currentUserId && userId === currentUserId) {
    const message = 'You cannot change your own role.';
    toast.error(message);
    return { success: false, error: message };
  }

  // Guard: do not demote the last super_admin
  if (oldRole === 'super_admin' && newRole !== 'super_admin') {
    const { count, error: countError } = await supabase
      .from('profiles')
      .select('id', { count: 'exact', head: true })
      .eq('role', 'super_admin');

    if (countError) {
      const message = countError.message || 'Failed to verify super admin count.';
      toast.error(message);
      return { success: false, error: message };
    }

    if ((count ?? 0) <= 1) {
      const message = 'You cannot demote the last super admin.';
      toast.error(message);
      return { success: false, error: message };
    }
  }

  // Defense-in-depth: use safe_change_user_role RPC which enforces last-super-admin guard server-side
  const { data: safeResult, error: roleError } = await supabase.rpc('safe_change_user_role', {
    p_user_id: userId,
    p_new_role: newRole,
  });

  if (roleError) {
    const message = roleError.message || 'Failed to update user role.';
    toast.error(message);
    return { success: false, error: message };
  }

  if (!safeResult?.success) {
    const message = safeResult?.error || 'Failed to update user role.';
    toast.error(message);
    return { success: false, error: message };
  }

  toast.success(safeResult?.message || 'User role updated successfully.');
  return { success: true };
}
