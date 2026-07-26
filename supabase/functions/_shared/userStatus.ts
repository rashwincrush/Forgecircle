/**
 * Shared user status helpers for Supabase Edge Functions.
 *
 * Guards notification delivery to active, approved, non-deleted users.
 * Security/system-critical notifications should bypass these checks.
 */

export interface UserStatus {
  isDeleted: boolean;
  approvalStatus: string;
}

const INACTIVE_APPROVAL_STATUSES = new Set([
  'pending',
  'rejected',
  'blocked',
  'suspended',
]);

export async function getUserStatus(
  supabase: any,
  userId: string
): Promise<UserStatus | null> {
  try {
    const { data, error } = await supabase
      .from('profiles')
      .select('is_deleted, lifecycle_status')
      .eq('id', userId)
      .maybeSingle();

    if (error) {
      console.error(`User status lookup failed for ${userId}:`, error);
      return null;
    }

    if (!data) return null;

    return {
      isDeleted: data.is_deleted === true,
      approvalStatus: String(data.lifecycle_status || '').toLowerCase(),
    };
  } catch (err) {
    console.error(`Unexpected error checking user status ${userId}:`, err);
    return null;
  }
}

export function isActiveUser(status: UserStatus | null): boolean {
  if (!status) return false;
  if (status.isDeleted) return false;
  return !INACTIVE_APPROVAL_STATUSES.has(status.approvalStatus);
}
