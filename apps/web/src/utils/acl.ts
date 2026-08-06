import { getEffectiveRole } from './roleRouting';

export type AppRole =
  | 'alumni'
  | 'student'
  | 'employer'
  | 'admin'
  | 'platform_owner'
  | 'placement_officer'
  | 'institute_admin'
  | 'institute_owner'
  | 'platform_owner'
  | 'platform_admin'
  | 'customer_success_manager'
  | 'account_manager'
  | 'implementation_officer'
  | 'platform_support';

// ─────────────────────────────────────────────────────────────────────────────
// Permission-based checks (canonical — P0-4 fix 2026-07-28)
//
// These functions accept a permissions array (from get_app_context() / AuthContext)
// and check canonical permission keys. They replace the legacy role string
// comparisons below. New code should use these variants.
// ─────────────────────────────────────────────────────────────────────────────

const ADMIN_CONSOLE_PERMS = ['admin.console.access', 'platform.tenants.manage'];
const PLACEMENT_STAFF_PERMS = [
  'placement_drives.manage',
  'placement_reports.view',
  'company.crm.manage',
  'tenant.placement.manage',
  'access:all',
];

/** Check if permissions grant admin-level access (replaces isSiteAdmin(role)). */
export const isSiteAdminByPerms = (permissions?: string[] | null): boolean => {
  if (!permissions || !Array.isArray(permissions)) return false;
  if (permissions.includes('access:all')) return true;
  return ADMIN_CONSOLE_PERMS.some((p) => permissions.includes(p));
};

/** Check if permissions grant placement-staff access (replaces isPlacementStaff(role)). */
export const isPlacementStaffByPerms = (permissions?: string[] | null): boolean => {
  if (!permissions || !Array.isArray(permissions)) return false;
  if (permissions.includes('access:all')) return true;
  return PLACEMENT_STAFF_PERMS.some((p) => permissions.includes(p));
};

/** Check if permissions allow group creation (replaces canCreateGroup(role)). */
export const canCreateGroupByPerms = (permissions?: string[] | null): boolean => {
  if (!permissions || !Array.isArray(permissions)) return false;
  if (permissions.includes('access:all')) return true;
  return ADMIN_CONSOLE_PERMS.some((p) => permissions.includes(p));
};

// ─────────────────────────────────────────────────────────────────────────────
// Role Checks (legacy — prefer permission-based variants above)
//
// These functions now accept either a canonical role string OR a
// permissions array / appContext object. When a permissions source is supplied,
// they delegate to the canonical permission-based variants. When a role string
// is supplied, they check canonical roles directly — no more collapsing to
// legacy 'platform_owner' / 'admin' aliases.
// New code should still prefer the ByPerms variants.
// ─────────────────────────────────────────────────────────────────────────────

// Canonical admin-level roles (used by legacy role-string checks)
const ADMIN_LEVEL_ROLES = new Set([
  'admin',
  'institute_admin',
  'institute_owner',
  'customer_success_manager',
  'account_manager',
  'implementation_officer',
]);

// Canonical super-admin-level roles
const SUPER_ADMIN_LEVEL_ROLES = new Set([
  'platform_owner',
  'platform_admin',
  'institute_owner',
]);

type RoleOrPermissions = AppRole | string[] | { permissions?: string[] } | null | undefined;

const asPermissions = (input: RoleOrPermissions): string[] | null => {
  if (Array.isArray(input)) return input;
  if (input && typeof input === 'object' && 'permissions' in input && Array.isArray((input as any).permissions)) {
    return (input as any).permissions;
  }
  return null;
};

const asCanonicalRole = (input: RoleOrPermissions): string | null => {
  const perms = asPermissions(input);
  if (perms) return null; // caller should use ByPerms path
  if (typeof input === 'string') return getEffectiveRole(input) || input;
  return null;
};

export const isSiteAdmin = (roleOrPermissions?: RoleOrPermissions) => {
  const perms = asPermissions(roleOrPermissions);
  if (perms) return isSiteAdminByPerms(perms);
  const role = asCanonicalRole(roleOrPermissions);
  if (!role) return false;
  return ADMIN_LEVEL_ROLES.has(role) || SUPER_ADMIN_LEVEL_ROLES.has(role);
};

export const isPlacementStaff = (roleOrPermissions?: RoleOrPermissions) => {
  const perms = asPermissions(roleOrPermissions);
  if (perms) return isPlacementStaffByPerms(perms);
  const role = asCanonicalRole(roleOrPermissions);
  if (!role) return false;
  return ADMIN_LEVEL_ROLES.has(role) || SUPER_ADMIN_LEVEL_ROLES.has(role) || role === 'placement_officer';
};

export const isEmployer = (roleOrPermissions?: RoleOrPermissions) => {
  const role = asCanonicalRole(roleOrPermissions);
  if (!role) return false;
  return role === 'employer';
};

export const isStudent = (roleOrPermissions?: RoleOrPermissions) => {
  const role = asCanonicalRole(roleOrPermissions);
  return role === 'student';
};

export const isAlumni = (roleOrPermissions?: RoleOrPermissions) => {
  const role = asCanonicalRole(roleOrPermissions);
  return role === 'alumni';
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Creation
// ─────────────────────────────────────────────────────────────────────────────

/** Only alumni and admins can create groups. Employers and students cannot. */
export const canCreateGroup = (roleOrPermissions?: RoleOrPermissions) => {
  const perms = asPermissions(roleOrPermissions);
  if (perms) return canCreateGroupByPerms(perms);
  const role = asCanonicalRole(roleOrPermissions);
  if (!role) return false;
  return role === 'alumni' || ADMIN_LEVEL_ROLES.has(role) || SUPER_ADMIN_LEVEL_ROLES.has(role);
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Membership Helpers
// ─────────────────────────────────────────────────────────────────────────────

export const isGroupAdmin = (m?: { status?: string; role?: 'admin' | 'owner' | 'member' | 'moderator' }) =>
  !!m && (m.status === 'approved' || m.status === undefined) && (m.role === 'admin' || m.role === 'owner');

export const isGroupModerator = (m?: { status?: string; role?: 'admin' | 'owner' | 'member' | 'moderator' }) =>
  !!m && (m.status === 'approved' || m.status === undefined) && m.role === 'moderator';

export const canManageGroupLegacy = (
  me: { id?: string; role?: AppRole },
  group: any,
  myMembership?: { status?: string; role?: 'admin' | 'owner' | 'member' }
) =>
  isSiteAdmin(me?.role) || group?.created_by === me?.id || isGroupAdmin(myMembership);

export const canManageGroup = (
  isSiteAdminFlag: boolean,
  isCreator: boolean,
  m?: { status?: string; role?: 'admin' | 'owner' | 'member' }
) => isSiteAdminFlag || isCreator || isGroupAdmin(m);

// ─────────────────────────────────────────────────────────────────────────────
// Group Joining
// ─────────────────────────────────────────────────────────────────────────────

export interface GroupForJoinCheck {
  is_archived?: boolean;
  is_approved?: boolean;
  approval_status?: 'pending' | 'approved' | 'rejected';
  alumni_only?: boolean;
}

/**
 * Determines if a user can join a group.
 * - Employers cannot join any group.
 * - Students cannot join alumni_only groups.
 * - Archived or unapproved groups cannot be joined.
 */
export const canJoinGroup = (
  group: GroupForJoinCheck | null | undefined,
  role?: AppRole,
  isMember?: boolean
): { allowed: boolean; reason?: string } => {
  if (!group) return { allowed: false, reason: 'Group not found.' };
  if (isMember) return { allowed: false, reason: 'Already a member.' };
  // FC-UI-12R: Employers can now join public groups
  if (group.is_archived) return { allowed: false, reason: 'This group is archived.' };
  if (group.approval_status === 'rejected') return { allowed: false, reason: 'This group has been rejected.' };
  if (!group.is_approved && group.approval_status !== 'approved') {
    // Pending groups can still be joined by the creator (handled elsewhere), but not by others
    return { allowed: false, reason: 'This group is pending approval.' };
  }
  if (group.alumni_only && isStudent(role)) {
    return { allowed: false, reason: 'This group is for alumni only.' };
  }
  return { allowed: true };
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Posting
// ─────────────────────────────────────────────────────────────────────────────

export interface GroupForPostCheck {
  is_archived?: boolean;
  is_admin_only_posts?: boolean;
}

/**
 * Determines if a user can post to a group.
 * - Archived groups: no posting.
 * - Admin-only posts: only site admins or group admins can post.
 * - Otherwise: any member can post.
 */
export const canPostToGroup = (
  group: GroupForPostCheck | null | undefined,
  isSiteAdminFlag: boolean,
  m?: { status?: string; role?: 'admin' | 'owner' | 'member' }
): boolean => {
  if (!group) return false;
  if (group.is_archived) return false;
  if (group.is_admin_only_posts) return isSiteAdminFlag || isGroupAdmin(m);
  // Otherwise members can post
  return !!m;
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Commenting
// ─────────────────────────────────────────────────────────────────────────────

export interface GroupForCommentCheck {
  is_private?: boolean;
  is_archived?: boolean;
}

/**
 * Determines if a user can comment on a group post.
 * - Employers cannot comment.
 * - Archived groups: read-only.
 * - Private groups: only members can comment.
 * - Public groups: only members can comment (non-members can view but not post).
 * - Site admins can always comment (unless archived).
 */
export const canCommentOnGroup = (
  group: GroupForCommentCheck | null | undefined,
  role?: AppRole,
  isMember?: boolean
): boolean => {
  if (!group) return false;
  if (!role) return false;
  // FC-UI-12R: Employers can now comment if they are members
  if (group.is_archived) return false;
  if (isSiteAdmin(role)) return true;
  // Both public and private groups require membership to comment
  return !!isMember;
};

/**
 * Permission-based variant of canCommentOnGroup (P0-4 fix).
 * Accepts a permissions array instead of a role string.
 */
export const canCommentOnGroupByPerms = (
  group: GroupForCommentCheck | null | undefined,
  permissions?: string[] | null,
  isMember?: boolean
): boolean => {
  if (!group) return false;
  if (group.is_archived) return false;
  if (isSiteAdminByPerms(permissions)) return true;
  return !!isMember;
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Visibility
// ─────────────────────────────────────────────────────────────────────────────

export interface GroupForVisibilityCheck {
  is_private?: boolean;
  is_approved?: boolean;
  is_archived?: boolean;
  approval_status?: 'pending' | 'approved' | 'rejected';
}

/**
 * Determines if a user can view a group's content (posts/comments).
 * - Private groups: only members can view.
 * - Public groups: anyone (except employers) can view.
 * - Unapproved/archived groups: only admins and members can view.
 */
export const canViewGroupContent = (
  group: GroupForVisibilityCheck | null | undefined,
  role?: AppRole,
  isMember?: boolean
): boolean => {
  if (!group) return false;
  if (isEmployer(role)) return false;
  if (isSiteAdmin(role)) return true;
  if (isMember) return true;
  // Non-members can only view public, approved, non-archived groups
  if (group.is_private) return false;
  if (group.is_archived) return false;
  if (!group.is_approved && group.approval_status !== 'approved') return false;
  return true;
};

/**
 * Permission-based variant of canViewGroupContent (P0-4 fix).
 * Accepts permissions array + role (for employer identity check) instead of
 * relying solely on role string comparison for admin checks.
 */
export const canViewGroupContentByPerms = (
  group: GroupForVisibilityCheck | null | undefined,
  role?: AppRole,
  permissions?: string[] | null,
  isMember?: boolean
): boolean => {
  if (!group) return false;
  if (isEmployer(role)) return false;
  if (isSiteAdminByPerms(permissions)) return true;
  if (isMember) return true;
  if (group.is_private) return false;
  if (group.is_archived) return false;
  if (!group.is_approved && group.approval_status !== 'approved') return false;
  return true;
};

// ─────────────────────────────────────────────────────────────────────────────
// Group Lifecycle Status Helpers
// ─────────────────────────────────────────────────────────────────────────────

export type GroupApprovalStatus = 'pending' | 'approved' | 'rejected';

export interface GroupStatusInfo {
  isPending: boolean;
  isApproved: boolean;
  isRejected: boolean;
  isArchived: boolean;
  isActive: boolean; // approved and not archived
  statusLabel: string;
  statusColor: 'yellow' | 'green' | 'red' | 'gray';
}

export const getGroupStatus = (group: {
  is_approved?: boolean;
  is_archived?: boolean;
  approval_status?: GroupApprovalStatus;
} | null | undefined): GroupStatusInfo => {
  if (!group) {
    return {
      isPending: false,
      isApproved: false,
      isRejected: false,
      isArchived: false,
      isActive: false,
      statusLabel: 'Unknown',
      statusColor: 'gray',
    };
  }

  const isArchived = !!group.is_archived;
  const isPending = group.approval_status === 'pending' || (!group.is_approved && group.approval_status !== 'rejected');
  const isRejected = group.approval_status === 'rejected';
  const isApproved = group.is_approved === true || group.approval_status === 'approved';
  const isActive = isApproved && !isArchived;

  let statusLabel = 'Active';
  let statusColor: 'yellow' | 'green' | 'red' | 'gray' = 'green';

  if (isArchived) {
    statusLabel = 'Archived';
    statusColor = 'gray';
  } else if (isRejected) {
    statusLabel = 'Rejected';
    statusColor = 'red';
  } else if (isPending) {
    statusLabel = 'Pending Approval';
    statusColor = 'yellow';
  }

  return { isPending, isApproved, isRejected, isArchived, isActive, statusLabel, statusColor };
};
