// acl.test.ts — Permission-based ACL function tests
//
// Tests the canonical permission-based variants introduced in the P0-4 fix
// (2026-07-28): isSiteAdminByPerms, isPlacementStaffByPerms, canCreateGroupByPerms,
// canCommentOnGroupByPerms, canViewGroupContentByPerms, and getGroupStatus.

import {
  isSiteAdminByPerms,
  isPlacementStaffByPerms,
  canCreateGroupByPerms,
  canCommentOnGroupByPerms,
  canViewGroupContentByPerms,
  getGroupStatus,
} from '../acl';

describe('acl.ts permission-based functions', () => {
  describe('isSiteAdminByPerms', () => {
    it('returns true for admin.console.access permission', () => {
      expect(isSiteAdminByPerms(['admin.console.access'])).toBe(true);
    });

    it('returns true for platform.tenants.manage permission', () => {
      expect(isSiteAdminByPerms(['platform.tenants.manage'])).toBe(true);
    });

    it('returns true when access:all is present (bypass)', () => {
      expect(isSiteAdminByPerms(['access:all'])).toBe(true);
      expect(isSiteAdminByPerms(['access:all', 'some.other.perm'])).toBe(true);
    });

    it('returns false for placement-only permissions', () => {
      expect(isSiteAdminByPerms(['placement.manage'])).toBe(false);
      expect(isSiteAdminByPerms(['tenant.placement.manage'])).toBe(false);
    });

    it('returns false for empty array', () => {
      expect(isSiteAdminByPerms([])).toBe(false);
    });

    it('returns false for null', () => {
      expect(isSiteAdminByPerms(null)).toBe(false);
    });

    it('returns false for undefined', () => {
      expect(isSiteAdminByPerms(undefined)).toBe(false);
    });

    it('returns false for non-array input', () => {
      expect(isSiteAdminByPerms('admin.console.access' as any)).toBe(false);
      expect(isSiteAdminByPerms({} as any)).toBe(false);
    });
  });

  describe('isPlacementStaffByPerms', () => {
    it('returns true for placement_drives.manage permission', () => {
      expect(isPlacementStaffByPerms(['placement_drives.manage'])).toBe(true);
    });

    it('returns true for company.crm.manage permission', () => {
      expect(isPlacementStaffByPerms(['company.crm.manage'])).toBe(true);
    });

    it('returns true for placement_reports.view permission', () => {
      expect(isPlacementStaffByPerms(['placement_reports.view'])).toBe(true);
    });

    it('returns true for tenant.placement.manage permission', () => {
      expect(isPlacementStaffByPerms(['tenant.placement.manage'])).toBe(true);
    });

    it('returns true when access:all is present (bypass)', () => {
      expect(isPlacementStaffByPerms(['access:all'])).toBe(true);
    });

    it('returns false for admin-only permissions', () => {
      expect(isPlacementStaffByPerms(['admin.console.access'])).toBe(false);
    });

    it('returns false for empty array', () => {
      expect(isPlacementStaffByPerms([])).toBe(false);
    });

    it('returns false for null', () => {
      expect(isPlacementStaffByPerms(null)).toBe(false);
    });

    it('returns false for undefined', () => {
      expect(isPlacementStaffByPerms(undefined)).toBe(false);
    });
  });

  describe('canCreateGroupByPerms', () => {
    it('returns true for admin.console.access permission', () => {
      expect(canCreateGroupByPerms(['admin.console.access'])).toBe(true);
    });

    it('returns true for platform.tenants.manage permission', () => {
      expect(canCreateGroupByPerms(['platform.tenants.manage'])).toBe(true);
    });

    it('returns true when access:all is present (bypass)', () => {
      expect(canCreateGroupByPerms(['access:all'])).toBe(true);
    });

    it('returns false for student-level permissions (empty)', () => {
      expect(canCreateGroupByPerms([])).toBe(false);
    });

    it('returns false for placement-only permissions', () => {
      expect(canCreateGroupByPerms(['placement.manage'])).toBe(false);
    });

    it('returns false for null', () => {
      expect(canCreateGroupByPerms(null)).toBe(false);
    });

    it('returns false for undefined', () => {
      expect(canCreateGroupByPerms(undefined)).toBe(false);
    });
  });

  describe('canCommentOnGroupByPerms', () => {
    const publicGroup = { is_private: false, is_archived: false };
    const privateGroup = { is_private: true, is_archived: false };
    const archivedGroup = { is_private: false, is_archived: true };
    const adminPerms = ['admin.console.access'];
    const studentPerms: string[] = [];

    it('returns true for admin permissions on a public group', () => {
      expect(canCommentOnGroupByPerms(publicGroup, adminPerms, false)).toBe(true);
    });

    it('returns true for admin permissions even when not a member', () => {
      expect(canCommentOnGroupByPerms(privateGroup, adminPerms, false)).toBe(true);
    });

    it('returns true for a member with student permissions', () => {
      expect(canCommentOnGroupByPerms(publicGroup, studentPerms, true)).toBe(true);
    });

    it('returns true for a member of a private group', () => {
      expect(canCommentOnGroupByPerms(privateGroup, studentPerms, true)).toBe(true);
    });

    it('returns false for a non-member with student permissions', () => {
      expect(canCommentOnGroupByPerms(publicGroup, studentPerms, false)).toBe(false);
    });

    it('returns false for a non-member of a private group', () => {
      expect(canCommentOnGroupByPerms(privateGroup, studentPerms, false)).toBe(false);
    });

    it('returns false for an archived group even with admin permissions', () => {
      expect(canCommentOnGroupByPerms(archivedGroup, adminPerms, false)).toBe(false);
    });

    it('returns false for an archived group even as a member', () => {
      expect(canCommentOnGroupByPerms(archivedGroup, studentPerms, true)).toBe(false);
    });

    it('returns true when access:all is present (bypass) on public group', () => {
      expect(canCommentOnGroupByPerms(publicGroup, ['access:all'], false)).toBe(true);
    });

    it('returns false for null group', () => {
      expect(canCommentOnGroupByPerms(null, adminPerms, true)).toBe(false);
    });

    it('returns false for undefined group', () => {
      expect(canCommentOnGroupByPerms(undefined, adminPerms, true)).toBe(false);
    });

    it('returns false for null permissions and non-member', () => {
      expect(canCommentOnGroupByPerms(publicGroup, null, false)).toBe(false);
    });

    it('returns true for member even with null permissions', () => {
      expect(canCommentOnGroupByPerms(publicGroup, null, true)).toBe(true);
    });
  });

  describe('canViewGroupContentByPerms', () => {
    const publicGroup = { is_private: false, is_approved: true, is_archived: false };
    const privateGroup = { is_private: true, is_approved: true, is_archived: false };
    const archivedGroup = { is_private: false, is_approved: true, is_archived: true };
    const pendingGroup = { is_private: false, is_approved: false, approval_status: 'pending' as const, is_archived: false };
    const adminPerms = ['admin.console.access'];
    const studentPerms: string[] = [];

    it('returns true for admin permissions on any group', () => {
      expect(canViewGroupContentByPerms(publicGroup, 'admin', adminPerms, false)).toBe(true);
      expect(canViewGroupContentByPerms(privateGroup, 'admin', adminPerms, false)).toBe(true);
      expect(canViewGroupContentByPerms(archivedGroup, 'admin', adminPerms, false)).toBe(true);
    });

    it('returns false for employer role even with admin permissions', () => {
      expect(canViewGroupContentByPerms(publicGroup, 'employer', adminPerms, false)).toBe(false);
      expect(canViewGroupContentByPerms(privateGroup, 'employer', adminPerms, false)).toBe(false);
    });

    it('returns true for a member of a group', () => {
      expect(canViewGroupContentByPerms(publicGroup, 'student', studentPerms, true)).toBe(true);
      expect(canViewGroupContentByPerms(privateGroup, 'student', studentPerms, true)).toBe(true);
    });

    it('returns false for a non-member of a private group', () => {
      expect(canViewGroupContentByPerms(privateGroup, 'student', studentPerms, false)).toBe(false);
    });

    it('returns true for a non-member of a public approved non-archived group', () => {
      expect(canViewGroupContentByPerms(publicGroup, 'student', studentPerms, false)).toBe(true);
    });

    it('returns false for a non-member of an archived group', () => {
      expect(canViewGroupContentByPerms(archivedGroup, 'student', studentPerms, false)).toBe(false);
    });

    it('returns false for a non-member of a pending group', () => {
      expect(canViewGroupContentByPerms(pendingGroup, 'student', studentPerms, false)).toBe(false);
    });

    it('returns true when access:all is present (bypass)', () => {
      expect(canViewGroupContentByPerms(privateGroup, 'student', ['access:all'], false)).toBe(true);
      expect(canViewGroupContentByPerms(archivedGroup, 'student', ['access:all'], false)).toBe(true);
    });

    it('returns false for null group', () => {
      expect(canViewGroupContentByPerms(null, 'admin', adminPerms, false)).toBe(false);
    });

    it('returns false for undefined group', () => {
      expect(canViewGroupContentByPerms(undefined, 'admin', adminPerms, false)).toBe(false);
    });

    it('returns false for employer even with access:all', () => {
      expect(canViewGroupContentByPerms(publicGroup, 'employer', ['access:all'], false)).toBe(false);
    });
  });

  describe('getGroupStatus', () => {
    it('returns Unknown status for null group', () => {
      const status = getGroupStatus(null);
      expect(status.isPending).toBe(false);
      expect(status.isApproved).toBe(false);
      expect(status.isRejected).toBe(false);
      expect(status.isArchived).toBe(false);
      expect(status.isActive).toBe(false);
      expect(status.statusLabel).toBe('Unknown');
      expect(status.statusColor).toBe('gray');
    });

    it('returns Unknown status for undefined group', () => {
      const status = getGroupStatus(undefined);
      expect(status.statusLabel).toBe('Unknown');
      expect(status.statusColor).toBe('gray');
    });

    it('returns Active status for an approved, non-archived group', () => {
      const status = getGroupStatus({ is_approved: true, is_archived: false, approval_status: 'approved' });
      expect(status.isApproved).toBe(true);
      expect(status.isActive).toBe(true);
      expect(status.isArchived).toBe(false);
      expect(status.isPending).toBe(false);
      expect(status.isRejected).toBe(false);
      expect(status.statusLabel).toBe('Active');
      expect(status.statusColor).toBe('green');
    });

    it('returns Pending Approval status for a pending group', () => {
      const status = getGroupStatus({ is_approved: false, is_archived: false, approval_status: 'pending' });
      expect(status.isPending).toBe(true);
      expect(status.isApproved).toBe(false);
      expect(status.isActive).toBe(false);
      expect(status.statusLabel).toBe('Pending Approval');
      expect(status.statusColor).toBe('yellow');
    });

    it('returns Pending Approval status when is_approved is false and no explicit approval_status', () => {
      const status = getGroupStatus({ is_approved: false, is_archived: false });
      expect(status.isPending).toBe(true);
      expect(status.statusLabel).toBe('Pending Approval');
      expect(status.statusColor).toBe('yellow');
    });

    it('returns Rejected status for a rejected group', () => {
      const status = getGroupStatus({ is_approved: false, is_archived: false, approval_status: 'rejected' });
      expect(status.isRejected).toBe(true);
      expect(status.isApproved).toBe(false);
      expect(status.isActive).toBe(false);
      expect(status.statusLabel).toBe('Rejected');
      expect(status.statusColor).toBe('red');
    });

    it('returns Archived status for an archived group (overrides approved)', () => {
      const status = getGroupStatus({ is_approved: true, is_archived: true, approval_status: 'approved' });
      expect(status.isArchived).toBe(true);
      expect(status.isApproved).toBe(true);
      expect(status.isActive).toBe(false);
      expect(status.statusLabel).toBe('Archived');
      expect(status.statusColor).toBe('gray');
    });

    it('returns Archived status for an archived group (overrides pending)', () => {
      const status = getGroupStatus({ is_approved: false, is_archived: true, approval_status: 'pending' });
      expect(status.isArchived).toBe(true);
      expect(status.isPending).toBe(true);
      expect(status.isActive).toBe(false);
      expect(status.statusLabel).toBe('Archived');
      expect(status.statusColor).toBe('gray');
    });

    it('treats is_approved: true as approved even without explicit approval_status', () => {
      const status = getGroupStatus({ is_approved: true, is_archived: false });
      expect(status.isApproved).toBe(true);
      expect(status.isActive).toBe(true);
      expect(status.statusLabel).toBe('Active');
      expect(status.statusColor).toBe('green');
    });
  });
});
