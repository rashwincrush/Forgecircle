/**
 * @fileoverview Unit tests for Groups ACL utility
 * Covers: role checks, group management permissions, post/comment eligibility, join rules
 * Personas: @QAEngineer + @SecurityAudit + @DebugDeep
 */

import {
  canCreateGroup,
  isSiteAdmin,
  canManageGroup,
  canPostToGroup,
  canCommentOnGroup,
  canJoinGroup,
  getGroupStatus,
  isEmployer,
  isStudent,
  isAlumni,
} from '../acl';

describe('Groups ACL', () => {
  describe('canCreateGroup', () => {
    test('allows alumni, admin, super_admin', () => {
      expect(canCreateGroup('alumni')).toBe(true);
      expect(canCreateGroup('admin')).toBe(true);
      expect(canCreateGroup('super_admin')).toBe(true);
    });
    test('denies student, employer, guest', () => {
      expect(canCreateGroup('student')).toBe(false);
      expect(canCreateGroup('employer')).toBe(false);
      expect(canCreateGroup('')).toBe(false);
      expect(canCreateGroup(null)).toBe(false);
    });
  });

  describe('isSiteAdmin', () => {
    test('returns true for admin and super_admin', () => {
      expect(isSiteAdmin('admin')).toBe(true);
      expect(isSiteAdmin('super_admin')).toBe(true);
    });
    test('returns false for other roles', () => {
      expect(isSiteAdmin('alumni')).toBe(false);
      expect(isSiteAdmin('student')).toBe(false);
      expect(isSiteAdmin('employer')).toBe(false);
    });
  });

  describe('canManageGroup', () => {
    test('allows site admin unconditionally', () => {
      expect(canManageGroup(true, false, null)).toBe(true);
    });
    test('allows creator unconditionally', () => {
      expect(canManageGroup(false, true, null)).toBe(true);
    });
    test('allows group admin membership', () => {
      expect(canManageGroup(false, false, { role: 'admin', status: 'active' })).toBe(true);
      expect(canManageGroup(false, false, { role: 'owner', status: 'active' })).toBe(true);
    });
    test('denies regular member', () => {
      expect(canManageGroup(false, false, { role: 'member', status: 'active' })).toBe(false);
    });
    test('denies pending admin', () => {
      expect(canManageGroup(false, false, { role: 'admin', status: 'pending' })).toBe(false);
    });
  });

  describe('canPostToGroup', () => {
    test('denies posting to archived group', () => {
      expect(canPostToGroup({ is_archived: true }, false, { role: 'member' })).toBe(false);
    });
    test('denies non-admin when admin-only posts enabled', () => {
      expect(canPostToGroup({ is_admin_only_posts: true }, false, { role: 'member' })).toBe(false);
      expect(canPostToGroup({ is_admin_only_posts: true }, true, { role: 'member' })).toBe(true);
    });
    test('allows any active member when admin-only is off', () => {
      expect(canPostToGroup({ is_admin_only_posts: false }, false, { role: 'member' })).toBe(true);
    });
    test('denies non-member', () => {
      expect(canPostToGroup({}, false, null)).toBe(false);
    });
  });

  describe('canCommentOnGroup', () => {
    test('allows employers when they are members', () => {
      expect(canCommentOnGroup({}, 'employer', true)).toBe(true);
    });
    test('denies employers when they are not members', () => {
      expect(canCommentOnGroup({}, 'employer', false)).toBe(false);
    });
    test('allows admin/super_admin even if not member', () => {
      expect(canCommentOnGroup({}, 'admin', false)).toBe(true);
      expect(canCommentOnGroup({}, 'super_admin', false)).toBe(true);
    });
    test('requires membership for alumni/student', () => {
      expect(canCommentOnGroup({}, 'alumni', true)).toBe(true);
      expect(canCommentOnGroup({}, 'alumni', false)).toBe(false);
      expect(canCommentOnGroup({}, 'student', true)).toBe(true);
    });
    test('denies null role', () => {
      expect(canCommentOnGroup({}, null, true)).toBe(false);
    });
  });

  describe('canJoinGroup', () => {
    test('allows joining active public group', () => {
      const result = canJoinGroup({ is_approved: true, is_archived: false, approval_status: 'approved' }, 'alumni', false);
      expect(result.allowed).toBe(true);
    });
    test('denies if already member', () => {
      const result = canJoinGroup({ is_approved: true }, 'alumni', true);
      expect(result.allowed).toBe(false);
      expect(result.reason).toMatch(/Already a member/);
    });
    test('allows employers to join public approved groups', () => {
      const result = canJoinGroup({ is_approved: true }, 'employer', false);
      expect(result.allowed).toBe(true);
    });
    test('denies archived groups', () => {
      const result = canJoinGroup({ is_archived: true }, 'alumni', false);
      expect(result.allowed).toBe(false);
      expect(result.reason).toMatch(/archived/);
    });
    test('denies rejected groups', () => {
      const result = canJoinGroup({ approval_status: 'rejected' }, 'alumni', false);
      expect(result.allowed).toBe(false);
      expect(result.reason).toMatch(/rejected/);
    });
    test('denies pending groups', () => {
      const result = canJoinGroup({ is_approved: false, approval_status: 'pending' }, 'alumni', false);
      expect(result.allowed).toBe(false);
      expect(result.reason).toMatch(/pending approval/);
    });
    test('denies students for alumni-only groups', () => {
      const result = canJoinGroup({ is_approved: true, alumni_only: true }, 'student', false);
      expect(result.allowed).toBe(false);
      expect(result.reason).toMatch(/alumni only/);
    });
    test('allows alumni for alumni-only groups', () => {
      const result = canJoinGroup({ is_approved: true, alumni_only: true }, 'alumni', false);
      expect(result.allowed).toBe(true);
    });
  });

  describe('getGroupStatus', () => {
    test('returns active for approved non-archived group', () => {
      const s = getGroupStatus({ is_approved: true, is_archived: false });
      expect(s.isActive).toBe(true);
      expect(s.isApproved).toBe(true);
      expect(s.statusLabel).toBe('Active');
      expect(s.statusColor).toBe('green');
    });
    test('returns archived for archived group', () => {
      const s = getGroupStatus({ is_archived: true });
      expect(s.isArchived).toBe(true);
      expect(s.statusLabel).toBe('Archived');
      expect(s.statusColor).toBe('gray');
    });
    test('returns rejected for rejected group', () => {
      const s = getGroupStatus({ approval_status: 'rejected' });
      expect(s.isRejected).toBe(true);
      expect(s.statusLabel).toBe('Rejected');
      expect(s.statusColor).toBe('red');
    });
    test('returns pending for pending group', () => {
      const s = getGroupStatus({ is_approved: false, approval_status: 'pending' });
      expect(s.isPending).toBe(true);
      expect(s.statusLabel).toBe('Pending Approval');
      expect(s.statusColor).toBe('yellow');
    });
    test('handles null/undefined group gracefully', () => {
      const s = getGroupStatus(null);
      expect(s.statusLabel).toBe('Unknown');
      expect(s.statusColor).toBe('gray');
    });
  });

  describe('role type helpers', () => {
    test('isEmployer', () => {
      expect(isEmployer('employer')).toBe(true);
      expect(isEmployer('alumni')).toBe(false);
    });
    test('isStudent', () => {
      expect(isStudent('student')).toBe(true);
      expect(isStudent('alumni')).toBe(false);
    });
    test('isAlumni', () => {
      expect(isAlumni('alumni')).toBe(true);
      expect(isAlumni('student')).toBe(false);
    });
  });
});
