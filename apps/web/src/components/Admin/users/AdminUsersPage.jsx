import React, { useState, useEffect } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useAuth } from '../../../contexts/AuthContext';
import { usePermissions } from '../../../hooks/usePermissions';
import { isAdmin, isSuperAdmin as isSuperAdminRole, isAlumni } from '../../../utils/roleIdentity';
import { toast } from 'react-hot-toast';
import { getFriendlyErrorMessage } from '../../../utils/errors';
import logger from '../../../utils/logger';
import { supabase } from '../../../utils/supabase';
import { sendAccountApprovedEmail, sendAccountRejectedEmail } from '../../../utils/emailService';
import { getAccountStatus, ACCOUNT_STATUS_CODES } from '../../../utils/accountStatus';
import { useAdminUsersGrid } from '../../../hooks/useAdminUsersGrid';
import { changeUserRole } from '../../../utils/changeUserRole';
import EditUserModal from '../EditUserModal';
import UserFiltersBar from './UserFiltersBar';
import UserTable from './UserTable';
import UserDetailDrawer from './UserDetailDrawer';
import './admin-users-v3.css';
import {
  CheckCircleIcon,
  XCircleIcon,
  TrashIcon,
} from '@heroicons/react/24/outline';
import {
  adminUsersUpdateProfileApproval,
  adminUsersToggleActive,
  adminUsersSoftDelete,
  adminUsersPurgeData,
  adminUsersHardDelete,
  adminUsersDeleteAuthUser,
  adminUsersRestoreUser,
} from '../../../api/adminUsers';
import {
  adminUpdateMenteeStatus,
  adminUpdateMentorStatus,
} from '../../../services/adminMentorship';
import { ConfirmationDialog } from '../../../components/shared';
import { Breadcrumbs } from '../../../components/common/Breadcrumbs';

const PAGE_SIZE = 20;

export default function AdminUsersPage() {
  const { user: currentUser } = useAuth();
  const { isSuperAdmin, isAdminLike } = usePermissions();
  const canHardDelete = isSuperAdmin;
  const canPurge = isSuperAdmin;
  const canSoftDelete = isAdminLike;
  const [searchParams] = useSearchParams();

  const [search, setSearch] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [filters, setFilters] = useState({ role: 'all', status: 'all', mentorStatus: 'all' });
  const [page, setPage] = useState(1);

  // Deep-link support: read ?status= from URL on mount
  useEffect(() => {
    const statusParam = searchParams.get('status');
    if (statusParam && ['pending', 'approved', 'rejected', 'deleted', 'all'].includes(statusParam)) {
      setFilters(prev => ({ ...prev, status: statusParam }));
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []); // run once on mount only — intentionally omitting searchParams
  const [selectedIds, setSelectedIds] = useState([]);
  const [selectedUser, setSelectedUser] = useState(null);
  const [roleEditUser, setRoleEditUser] = useState(null);
  const [isRoleModalOpen, setIsRoleModalOpen] = useState(false);

  const [isMutating, setIsMutating] = useState(false);
  const [rejectModal, setRejectModal] = useState({ open: false, user: null, reason: '' });
  const [confirmDialog, setConfirmDialog] = useState(null); // { type, user, ids, count }

  // VULN-026: Invite User modal state
  const [inviteModalOpen, setInviteModalOpen] = useState(false);
  const [inviteForm, setInviteForm] = useState({ email: '', role: 'alumni', message: '' });
  const [inviteLoading, setInviteLoading] = useState(false);

  // VULN-026: All 7 canonical tenant roles for the invite role selector
  const INVITE_ROLES = [
    { value: 'student', label: 'Student' },
    { value: 'alumni', label: 'Alumni' },
    { value: 'employer', label: 'Employer' },
    { value: 'placement_officer', label: 'Placement Officer' },
    { value: 'admin', label: 'Program Admin' },
    { value: 'institute_admin', label: 'Institute Admin' },
    { value: 'institute_owner', label: 'Institute Owner' },
  ];

  // Debounce search to reduce RPC chatter
  useEffect(() => {
    const t = setTimeout(() => setDebouncedSearch(search), 300);
    return () => clearTimeout(t);
  }, [search]);

  // Map UI filters to server-side role/status
  const serverRole = (() => {
    // For 'Admin & Super Admin' UI filter, we do not apply a server-side
    // role constraint and instead filter both roles on the client.
    if (filters.role === 'all' || filters.role === 'admin') return null;
    return filters.role;
  })();

  const serverStatus = (() => {
    if (filters.status === 'all') return null;
    if (filters.status === 'deleted') return null; // deleted handled client-side via flags
    return filters.status;
  })();

  const {
    data,
    isLoading,
    isError,
    error,
    refetch,
  } = useAdminUsersGrid({
    search: debouncedSearch,
    role: serverRole,
    status: serverStatus,
    page,
    pageSize: PAGE_SIZE,
  });

  const rows = data?.rows || [];
  const totalCount = data?.totalCount;

  const deriveMentorStatus = (user) => {
    // Only alumni can be mentors; other roles should show no mentor status
    if (!isAlumni(user.role)) return null;
    // If there's an actual mentor record, return its status
    if (user.mentor_profile_status) return user.mentor_profile_status;
    if (user.mentor_status) return user.mentor_status;
    // No mentor application exists — not "pending", just not set
    return null;
  };

  // Client-side filters for role, status (including deleted), and mentorship statuses.
  // This makes the grid behavior deterministic even if server-side filters change.
  const filteredRows = rows.filter((u) => {
    // Role filter: "Admin" matches all admin-level canonical roles.
    // "Super Admin" matches all super-admin-level canonical roles.
    if (filters.role && filters.role !== 'all') {
      if (filters.role === 'admin') {
        if (!isAdmin(u.role)) return false;
      } else if (filters.role === 'institute_owner') {
        // RC-2 fix (2026-08-02): institute_owner is a tenant role, not a super admin.
        // Match by direct role name, not via isSuperAdminRole.
        if (u.role !== 'institute_owner') return false;
      } else if (u.role !== filters.role) {
        return false;
      }
    }

    // Status filter: use normalized account status so deleted/blocked/pending/approved are consistent.
    if (filters.status && filters.status !== 'all') {
      const status = getAccountStatus(u).code;

      if (
        filters.status === ACCOUNT_STATUS_CODES.DELETED ||
        filters.status === 'deleted'
      ) {
        if (status !== ACCOUNT_STATUS_CODES.DELETED) return false;
      } else if (status !== filters.status) {
        return false;
      }
    }

    // Filter by mentor status (client-side only)
    if (filters.mentorStatus && filters.mentorStatus !== 'all') {
      const userMentorStatus = deriveMentorStatus(u);
      if (filters.mentorStatus === 'not_set') {
        if (userMentorStatus !== null) return false;
      } else {
        const normalized = userMentorStatus ? userMentorStatus.toLowerCase() : 'not_set';
        if (normalized !== filters.mentorStatus.toLowerCase()) {
          return false;
        }
      }
    }

    return true;
  });

  const loading = isLoading || isMutating;

  // Stat row counts — computed from all rows (not filtered) for accurate totals
  const counts = rows.reduce(
    (acc, u) => {
      const status = getAccountStatus(u).code;
      if (status === ACCOUNT_STATUS_CODES.PENDING) acc.pending++;
      else if (status === ACCOUNT_STATUS_CODES.APPROVED) acc.approved++;
      else if (status === ACCOUNT_STATUS_CODES.REJECTED) acc.rejected++;
      else if (status === ACCOUNT_STATUS_CODES.DELETED) acc.deleted++;
      return acc;
    },
    { pending: 0, approved: 0, rejected: 0, deleted: 0 }
  );

  const handleToggleSelect = (id) => {
    setSelectedIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]
    );
  };

  const handleOpenEditRole = (user) => {
    setRoleEditUser(user);
    setIsRoleModalOpen(true);
  };

  const handleSaveRole = async (userId, newRole) => {
    const sourceUser =
      rows.find((u) => u.id === userId) || roleEditUser;

    if (!sourceUser) {
      toast.error('User not found');
      return;
    }

    const oldRole = sourceUser.role;

    setIsMutating(true);
    try {
      const { success, error } = await changeUserRole({
        userId,
        currentUserId: currentUser?.id,
        oldRole,
        newRole,
      });

      if (!success) {
        if (error) {
          logger.error('Failed to change user role:', error);
        }
        return;
      }

      await refetch();
    } catch (err) {
      logger.error('Error updating user role from AdminUsersPage:', err);
      toast.error(
        `Failed to update role: ${getFriendlyErrorMessage(
          err,
          'Unable to update user role.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setIsRoleModalOpen(false);
      setRoleEditUser(null);
    }
  };

  const handleToggleSelectAll = () => {
    if (selectedIds.length === filteredRows.length) {
      setSelectedIds([]);
    } else {
      setSelectedIds(filteredRows.map((u) => u.id));
    }
  };

  const handleApprove = async (user) => {
    setIsMutating(true);
    try {
      await adminUsersUpdateProfileApproval({
        profileId: user.id,
        decision: 'approve',
        notes: null,
      });
      // APR-02: Send email notification to user about approval
      try {
        await sendAccountApprovedEmail({
          email: user.email,
          first_name: user.first_name || user.full_name,
          full_name: user.full_name || user.email,
        });
      } catch (emailErr) {
        logger.warn('Failed to send approval email:', emailErr);
      }
      await refetch();
      toast.success(`${user.full_name || user.email} has been approved.`);
    } catch (err) {
      logger.error('Error approving user:', err);
      toast.error(
        `Failed to approve user: ${getFriendlyErrorMessage(
          err,
          'Unable to approve user.'
        )}`
      );
    } finally {
      setIsMutating(false);
    }
  };

  const handleReject = (user) => {
    setRejectModal({ open: true, user, reason: '' });
  };

  const confirmReject = async () => {
    const { user, reason } = rejectModal;
    if (!user) return;
    setIsMutating(true);
    try {
      await adminUsersUpdateProfileApproval({
        profileId: user.id,
        decision: 'reject',
        notes: reason || null,
      });
      // APR-02: Send email notification to user about rejection
      try {
        await sendAccountRejectedEmail({
          email: user.email,
          first_name: user.first_name || user.full_name,
          full_name: user.full_name || user.email,
        }, reason || 'Your account application did not meet our requirements.');
      } catch (emailErr) {
        logger.warn('Failed to send rejection email:', emailErr);
      }
      await refetch();
      toast.success('User has been rejected.');
    } catch (err) {
      logger.error('Error rejecting user:', err);
      toast.error(
        `Failed to reject user: ${getFriendlyErrorMessage(
          err,
          'Unable to reject user.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setRejectModal({ open: false, user: null, reason: '' });
    }
  };

  const handleToggleActive = async (user) => {
    if (user.is_deleted) return;

    const currentlyActive = user.is_active !== false;
    const confirmLabel = currentlyActive
      ? `Block ${user.email || user.full_name || 'this user'}? They will not be able to use the platform.`
      : `Unblock ${user.email || user.full_name || 'this user'} and allow access again?`;

    setConfirmDialog({
      type: 'toggle-active',
      user,
      currentlyActive,
      confirmLabel,
    });
  };

  const runToggleActive = async () => {
    const user = confirmDialog?.user;
    if (!user) return;
    const currentlyActive = confirmDialog?.currentlyActive;

    setIsMutating(true);
    try {
      await adminUsersToggleActive({
        userId: user.id,
        isActive: !currentlyActive,
        reason: currentlyActive
          ? 'Blocked from Admin Users page'
          : 'Unblocked from Admin Users page',
      });
      await refetch();
      toast.success(currentlyActive ? 'User has been blocked.' : 'User has been unblocked.');
    } catch (err) {
      logger.error('Error toggling user active state:', err);
      toast.error(
        getFriendlyErrorMessage(err, 'Unable to change user active status.')
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const handleSoftDelete = (user) => {
    if (user.id === currentUser?.id) {
      toast.error('You cannot delete your own account.');
      return;
    }

    if (!canSoftDelete) {
      toast.error('Only admins can soft delete users.');
      return;
    }

    setConfirmDialog({
      type: 'soft-delete',
      user,
    });
  };

  const handlePurge = async (user) => {
    if (user.id === currentUser?.id) {
      toast.error('You cannot purge your own account data.');
      return;
    }

    setConfirmDialog({
      type: 'purge',
      user,
    });
  };

  const handleHardDelete = (user) => {
    if (user.id === currentUser?.id) {
      toast.error('You cannot hard delete your own account.');
      return;
    }

    setConfirmDialog({
      type: 'hard-delete',
      user,
    });
  };

  const handleDeleteAuth = (user) => {
    if (user.id === currentUser?.id) {
      toast.error('You cannot delete your own account.');
      return;
    }

    setConfirmDialog({
      type: 'delete-auth',
      user,
    });
  };

  const handleRestoreUser = (user) => {
    if (!user?.id) return;
    if (!user.is_deleted) return;

    setConfirmDialog({
      type: 'restore',
      user,
    });
  };

  const runRestoreUser = async () => {
    const user = confirmDialog?.user;
    if (!user) return;

    setIsMutating(true);
    try {
      await adminUsersRestoreUser({
        userId: user.id,
        reason: 'Restored from Admin Users page',
      });
      await refetch();
      toast.success('User restored');
    } catch (err) {
      logger.error('Error restoring user:', err);
      toast.error(
        `Failed to restore user: ${getFriendlyErrorMessage(
          err,
          'Unable to restore user.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const handleMenteeAction = async (userId, status) => {
    setIsMutating(true);
    try {
      await adminUpdateMenteeStatus(userId, status);
      await refetch();
      toast.success(`Mentee status set to ${status}.`);
    } catch (err) {
      logger.error('Error updating mentee status:', err);
      toast.error(
        `Failed to update mentee status: ${getFriendlyErrorMessage(
          err,
          'Unable to update mentee status.'
        )}`
      );
    } finally {
      setIsMutating(false);
    }
  };

  const handleMentorAction = async (userId, status) => {
    setIsMutating(true);
    try {
      await adminUpdateMentorStatus(userId, status);
      await refetch();
      toast.success(`Mentor status set to ${status}.`);
    } catch (err) {
      logger.error('Error updating mentor status:', err);
      toast.error(
        `Failed to update mentor status: ${getFriendlyErrorMessage(
          err,
          'Unable to update mentor status.'
        )}`
      );
    } finally {
      setIsMutating(false);
    }
  };

  const handleBulkAction = async (action) => {
    if (!selectedIds.length) return;

    if (action === 'approve' || action === 'reject') {
      const newStatus = action === 'approve' ? 'approved' : 'rejected';
      setIsMutating(true);
      const results = await Promise.allSettled(
        selectedIds.map((id) =>
          adminUsersUpdateProfileApproval({
            profileId: id,
            decision: action === 'approve' ? 'approve' : 'reject',
            notes: null,
          })
        )
      );
      const ok = results.filter((r) => r.status === 'fulfilled').length;
      const failed = results.length - ok;
      if (ok) {
        await refetch();
      }
      setSelectedIds([]);
      setIsMutating(false);
      if (ok) toast.success(`${newStatus === 'approved' ? 'Approved' : 'Rejected'} ${ok} user(s).`);
      if (failed) toast.error(`Failed to ${action} ${failed} user(s).`);
      return;
    }

    if (action === 'delete') {
      if (!canSoftDelete) {
        toast.error('Only admins can soft delete users.');
        return;
      }
      setConfirmDialog({
        type: 'bulk-soft-delete',
        ids: selectedIds,
        count: selectedIds.length,
      });
      return;
    }
  };

  const runSoftDelete = async () => {
    const user = confirmDialog?.user;
    if (!user) return;

    setIsMutating(true);
    try {
      await adminUsersSoftDelete({
        userId: user.id,
        reason: 'Soft delete from Admin Users page',
      });
      await refetch();
      toast.success('User soft-deleted');
    } catch (err) {
      logger.error('Error soft-deleting user:', err);
      toast.error(
        `Failed to delete user: ${getFriendlyErrorMessage(
          err,
          'Unable to delete user.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const runPurge = async () => {
    const user = confirmDialog?.user;
    if (!user) return;

    setIsMutating(true);
    try {
      await adminUsersPurgeData({ userId: user.id });
      await refetch();
      toast.success('User data purged (profile retained)');
    } catch (err) {
      logger.error('Error purging user data:', err);
      toast.error(
        `Failed to purge user data: ${getFriendlyErrorMessage(
          err,
          'Unable to purge user data.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const runHardDelete = async () => {
    const user = confirmDialog?.user;
    if (!user) return;

    setIsMutating(true);
    try {
      await adminUsersHardDelete({ userId: user.id });
      await refetch();
      toast.success('User permanently deleted');
    } catch (err) {
      logger.error('Error hard-deleting user:', err);
      toast.error(
        `Failed to hard delete user: ${getFriendlyErrorMessage(
          err,
          'Unable to hard delete user.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const runDeleteAuth = async () => {
    const user = confirmDialog?.user;
    if (!user) return;

    setIsMutating(true);
    try {
      await adminUsersDeleteAuthUser({ userId: user.id });
      await refetch();
      toast.success('Auth user deleted successfully');
    } catch (err) {
      logger.error('Error deleting auth user:', err);
      toast.error(
        `Failed to delete auth user: ${getFriendlyErrorMessage(
          err,
          'Unable to delete auth user.'
        )}`
      );
    } finally {
      setIsMutating(false);
      setConfirmDialog(null);
    }
  };

  const runBulkSoftDelete = async () => {
    const ids = confirmDialog?.ids || [];
    if (!ids.length) return;
    if (ids.includes(currentUser?.id)) {
      toast.error('You cannot delete your own account.');
      return;
    }

    setIsMutating(true);
    const results = await Promise.allSettled(
      ids.map((id) =>
        adminUsersSoftDelete({
          userId: id,
          reason: 'Bulk soft delete from Admin Users page',
        })
      )
    );
    const ok = results.filter((r) => r.status === 'fulfilled').length;
    const failed = results.length - ok;
    setSelectedIds([]);
    setIsMutating(false);
    if (ok) toast.success(`Soft-deleted ${ok} user(s).`);
    if (failed) toast.error(`Failed to delete ${failed} user(s).`);
    await refetch();
    setConfirmDialog(null);
  };

  // ─── VULN-026: Invite User handler ───────────────────────────────
  const handleOpenInviteModal = () => {
    setInviteForm({ email: '', role: 'alumni', message: '' });
    setInviteModalOpen(true);
  };

  const handleInviteSubmit = async () => {
    if (!inviteForm.email || !inviteForm.email.trim()) {
      toast.error('Please enter an email address.');
      return;
    }
    setInviteLoading(true);
    try {
      const { data, error } = await supabase.functions.invoke('admin-invite-user', {
        body: {
          email: inviteForm.email.trim(),
          role: inviteForm.role,
          message: inviteForm.message?.trim() || undefined,
        },
      });
      if (error) throw error;
      toast.success(`Invitation sent to ${inviteForm.email.trim()}.`);
      setInviteModalOpen(false);
      await refetch();
    } catch (err) {
      logger.error('Invite user failed:', err);
      toast.error(
        `Failed to send invitation: ${getFriendlyErrorMessage(
          err,
          'Unable to send invitation.'
        )}`
      );
    } finally {
      setInviteLoading(false);
    }
  };

  return (
    <div className="min-h-screen au-page-bg" style={{ padding: '32px 40px', maxWidth: '1280px', margin: '0 auto' }}>
        <Breadcrumbs items={[{ label: 'Home', href: '/dashboard' }, { label: 'Admin', href: '/admin' }, { label: 'Users' }]} />
        {/* ─── PAGE HEADER ─── */}
        <div className="au-page-header">
          <div className="au-page-header-text">
            <h1>User Management</h1>
            <p>Oversee, manage, and moderate all users on the platform</p>
          </div>
          <div className="au-header-actions">
            <button
              className="au-btn-secondary"
              data-testid="invite-user-button"
              onClick={handleOpenInviteModal}
            >
              <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M12 4v16m8-8H4" /></svg>
              Invite User
            </button>
          </div>
        </div>

        {/* ─── STAT ROW ─── */}
        <div className="au-stat-row">
          <button
            onClick={() => setFilters(prev => ({ ...prev, status: prev.status === 'pending' ? 'all' : 'pending' }))}
            className={`au-stat-card ${filters.status === 'pending' ? 'active' : ''}`}
          >
            <div className="au-stat-card-top">
              <div className="au-stat-icon amber">
                <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
              </div>
            </div>
            <div className="au-stat-value">{counts.pending}</div>
            <div className="au-stat-label">Pending Approval</div>
            <div className="au-stat-change down">
              <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M13 17h8m0 0v-8m0 8l-8-8-4 4-6-6" /></svg>
              Needs review
            </div>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: prev.status === 'approved' ? 'all' : 'approved' }))}
            className={`au-stat-card ${filters.status === 'approved' ? 'active' : ''}`}
          >
            <div className="au-stat-card-top">
              <div className="au-stat-icon green">
                <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
              </div>
            </div>
            <div className="au-stat-value">{counts.approved}</div>
            <div className="au-stat-label">Approved Users</div>
            <div className="au-stat-change up">
              <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M13 7h8m0 0v8m0-8l-8 8-4-4-6 6" /></svg>
              Active
            </div>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: prev.status === 'rejected' ? 'all' : 'rejected' }))}
            className={`au-stat-card ${filters.status === 'rejected' ? 'active' : ''}`}
          >
            <div className="au-stat-card-top">
              <div className="au-stat-icon red">
                <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M6 18L18 6M6 6l12 12" /></svg>
              </div>
            </div>
            <div className="au-stat-value">{counts.rejected}</div>
            <div className="au-stat-label">Rejected</div>
            <div className="au-stat-change neutral">—</div>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: prev.status === 'deleted' ? 'all' : 'deleted' }))}
            className={`au-stat-card ${filters.status === 'deleted' ? 'active' : ''}`}
          >
            <div className="au-stat-card-top">
              <div className="au-stat-icon teal">
                <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" /></svg>
              </div>
            </div>
            <div className="au-stat-value">{counts.deleted}</div>
            <div className="au-stat-label">Deleted</div>
            <div className="au-stat-change neutral">Soft-deleted</div>
          </button>
        </div>

        {/* ─── FILTERS BAR ─── */}
        <UserFiltersBar
          search={search}
          onSearchChange={(val) => {
            setSearch(val);
            setPage(1);
          }}
          filters={filters}
          onFiltersChange={(next) => {
            setFilters(next);
            setPage(1);
          }}
        />

        {/* ─── BULK ACTION BAR ─── */}
        {selectedIds.length > 0 && (
          <div className="au-bulk-bar">
            <div className="au-bulk-bar-text">
              {selectedIds.length} user{selectedIds.length > 1 ? 's' : ''} selected
            </div>
            <div className="au-bulk-bar-actions">
              <button onClick={() => handleBulkAction('approve')} className="au-btn-bulk approve">
                <CheckCircleIcon /> Approve All
              </button>
              <button onClick={() => handleBulkAction('reject')} className="au-btn-bulk reject">
                <XCircleIcon /> Reject All
              </button>
              <button onClick={() => handleBulkAction('delete')} className="au-btn-bulk delete">
                <TrashIcon /> Soft Delete
              </button>
              <button onClick={() => setSelectedIds([])} className="au-btn-bulk ghost">
                Clear
              </button>
            </div>
          </div>
        )}

        {/* ─── USER TABLE ─── */}
        <UserTable
          rows={filteredRows}
          loading={loading}
          error={isError ? error : null}
          page={page}
          pageSize={PAGE_SIZE}
          totalCount={totalCount}
          selectedIds={selectedIds}
          onToggleSelect={handleToggleSelect}
          onToggleSelectAll={handleToggleSelectAll}
          onView={(user) => setSelectedUser(user)}
          onEditRole={handleOpenEditRole}
          onApprove={handleApprove}
          onReject={handleReject}
          onToggleActive={handleToggleActive}
          onSoftDelete={handleSoftDelete}
          onRestoreUser={handleRestoreUser}
          onPurge={handlePurge}
          onDeleteAuth={handleDeleteAuth}
          canPurge={canPurge}
          canHardDelete={canHardDelete}
          currentUserId={currentUser?.id}
          onPageChange={setPage}
          onMenteeAction={handleMenteeAction}
          onMentorAction={handleMentorAction}
          deriveMentorStatus={deriveMentorStatus}
        />

      {/* Confirmation dialogs for destructive actions */}
      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'soft-delete'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runSoftDelete}
        title="Soft delete user"
        description={`You are about to soft delete ${
          confirmDialog?.user?.email || confirmDialog?.user?.full_name || 'this user'
        }.`}
        variant="danger"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>The user will no longer be able to sign in or use the platform.</li>
          <li>Their account will be marked as deleted but retained for audit/history.</li>
        </ul>
      </ConfirmationDialog>

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'purge'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runPurge}
        title="Purge user data"
        description={`Permanently purge in-app data for ${
          confirmDialog?.user?.email || confirmDialog?.user?.full_name || 'this user'
        }. The user account and profile will be retained.`}
        variant="danger"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>Removes messages, posts, applications, event RSVPs, mentorship data, and activity logs.</li>
          <li>The user's profile and account are <strong>retained</strong> (marked as data-purged).</li>
          <li>Intended for GDPR right-to-erasure of personal content while keeping the account shell.</li>
          <li>This operation cannot be undone.</li>
        </ul>
      </ConfirmationDialog>

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'hard-delete'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runHardDelete}
        title="Hard delete user"
        description={`DANGER: permanently delete ALL data AND the profile for ${
          confirmDialog?.user?.email || confirmDialog?.user?.full_name || 'this user'
        }.`}
        variant="danger"
        requireConfirmText="DELETE"
        confirmText="Permanently Delete"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>Removes all user data (messages, posts, applications, mentorship, etc.).</li>
          <li>Also <strong>permanently deletes the profile row</strong> from the database.</li>
          <li>Use this only when the user must be completely erased from the system.</li>
          <li>This operation cannot be undone.</li>
        </ul>
      </ConfirmationDialog>

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'delete-auth'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runDeleteAuth}
        title="Delete Auth user"
        description={`DANGER: delete the Supabase Auth account for ${
          confirmDialog?.user?.email || confirmDialog?.user?.full_name || 'this user'
        }.`}
        variant="danger"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>The user will no longer be able to log in with this account.</li>
          <li>Some data may become orphaned until it is cleaned up.</li>
          <li>This operation cannot be undone.</li>
        </ul>
      </ConfirmationDialog>

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'bulk-soft-delete'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runBulkSoftDelete}
        title="Soft delete multiple users"
        description={`You are about to soft delete ${confirmDialog?.count || 0} user(s).`}
        variant="danger"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>All selected users will lose access to the platform.</li>
          <li>Their accounts will be marked as deleted but retained for audit/history.</li>
        </ul>
      </ConfirmationDialog>

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'toggle-active'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runToggleActive}
        title="Toggle Active Status"
        description={confirmDialog?.confirmLabel || 'Toggle this user\'s active status?'}
        confirmText="Toggle"
        variant="info"
        itemName={confirmDialog?.user?.email || confirmDialog?.user?.full_name}
        loading={isMutating}
      />

      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'restore'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runRestoreUser}
        title="Restore User"
        description={`Restore ${confirmDialog?.user?.email || confirmDialog?.user?.full_name || 'this user'}? They will regain access to the platform.`}
        confirmText="Restore"
        variant="info"
        itemName={confirmDialog?.user?.email || confirmDialog?.user?.full_name}
        loading={isMutating}
      />

      <UserDetailDrawer
        user={selectedUser}
        open={!!selectedUser}
        onClose={() => setSelectedUser(null)}
        onApproveUser={handleApprove}
        onRejectUser={handleReject}
        onToggleActiveUser={handleToggleActive}
        onSoftDeleteUser={handleSoftDelete}
        onRestoreUser={handleRestoreUser}
        onPurgeUser={handlePurge}
        onHardDeleteUser={handleHardDelete}
        onDeleteAuthUser={handleDeleteAuth}
        canPurge={canPurge}
        canHardDelete={canHardDelete}
        currentUserId={currentUser?.id}
        onMentorAction={handleMentorAction}
        isBusy={loading}
      />

      <EditUserModal
        user={roleEditUser}
        isOpen={isRoleModalOpen}
        onClose={() => {
          setIsRoleModalOpen(false);
          setRoleEditUser(null);
        }}
        onSave={handleSaveRole}
        isSuperAdminActor={isSuperAdmin}
      />

      <ConfirmationDialog
        isOpen={rejectModal.open}
        onClose={() => setRejectModal({ open: false, user: null, reason: '' })}
        onConfirm={confirmReject}
        title="Reject User"
        description={`Reject ${rejectModal.user?.first_name || rejectModal.user?.email || 'this user'}? They will be notified of the rejection.`}
        confirmText="Reject User"
        variant="danger"
        loading={isMutating}
        itemName={rejectModal.user?.first_name || rejectModal.user?.email}
      >
        <label className="block text-sm font-medium text-gray-700 mb-1">
          Reason (optional)
        </label>
        <textarea
          value={rejectModal.reason}
          onChange={(e) => setRejectModal(prev => ({ ...prev, reason: e.target.value }))}
          placeholder="e.g. Incomplete profile information"
          rows={3}
          className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Reason for rejection"
        />
      </ConfirmationDialog>

      {/* ─── VULN-026: Invite User Modal ─────────────────────────── */}
      {inviteModalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30"
          data-testid="invite-user-modal"
        >
          <div className="bg-white rounded-xl shadow-xl max-w-lg w-full mx-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-semibold text-gray-900">Invite User</h2>
              <button
                onClick={() => setInviteModalOpen(false)}
                className="text-gray-400 hover:text-gray-600"
                aria-label="Close"
              >
                <XCircleIcon className="w-5 h-5" />
              </button>
            </div>
            <div className="space-y-4">
              {/* Email */}
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Email <span className="text-red-500">*</span>
                </label>
                <input
                  type="email"
                  value={inviteForm.email}
                  onChange={(e) => setInviteForm(prev => ({ ...prev, email: e.target.value }))}
                  placeholder="user@example.com"
                  className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
                  aria-label="Invitee email"
                />
              </div>
              {/* Role selector — all 7 canonical tenant roles */}
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Role <span className="text-red-500">*</span>
                </label>
                <select
                  value={inviteForm.role}
                  onChange={(e) => setInviteForm(prev => ({ ...prev, role: e.target.value }))}
                  className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
                  aria-label="Invitee role"
                >
                  {INVITE_ROLES.map((r) => (
                    <option key={r.value} value={r.value}>{r.label}</option>
                  ))}
                </select>
              </div>
              {/* Optional message */}
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Message (optional)
                </label>
                <textarea
                  value={inviteForm.message}
                  onChange={(e) => setInviteForm(prev => ({ ...prev, message: e.target.value }))}
                  placeholder="Add a personal note to the invitation email..."
                  rows={3}
                  className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
                  aria-label="Optional invitation message"
                />
              </div>
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button
                onClick={() => setInviteModalOpen(false)}
                className="px-4 py-2 rounded-lg text-sm font-medium text-gray-600 hover:bg-gray-100"
              >
                Cancel
              </button>
              <button
                onClick={handleInviteSubmit}
                disabled={inviteLoading || !inviteForm.email.trim()}
                className="px-4 py-2 rounded-lg text-sm font-medium bg-ocean-600 text-white hover:bg-ocean-700 disabled:opacity-50"
              >
                {inviteLoading ? 'Sending...' : 'Send Invitation'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

