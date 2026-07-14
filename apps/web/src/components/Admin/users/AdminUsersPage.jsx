import React, { useState, useEffect } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useAuth } from '../../../contexts/AuthContext';
import { toast } from 'react-hot-toast';
import { getFriendlyErrorMessage } from '../../../utils/errors';
import logger from '../../../utils/logger';
import { sendAccountApprovedEmail, sendAccountRejectedEmail } from '../../../utils/emailService';
import { getAccountStatus, ACCOUNT_STATUS_CODES } from '../../../utils/accountStatus';
import { useAdminUsersGrid } from '../../../hooks/useAdminUsersGrid';
import { changeUserRole } from '../../../utils/changeUserRole';
import EditUserModal from '../EditUserModal';
import UserFiltersBar from './UserFiltersBar';
import UserTable from './UserTable';
import UserDetailDrawer from './UserDetailDrawer';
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

const PAGE_SIZE = 20;

export default function AdminUsersPage() {
  const { user: currentUser, role, getUserRole } = useAuth();
  const canHardDelete = role === 'super_admin';
  const canPurge = role === 'super_admin';
  const canSoftDelete = role === 'admin' || role === 'super_admin';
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
    if (user.role !== 'alumni') return null;
    // If there's an actual mentor record, return its status
    if (user.mentor_profile_status) return user.mentor_profile_status;
    if (user.mentor_status) return user.mentor_status;
    // No mentor application exists — not "pending", just not set
    return null;
  };

  // Client-side filters for role, status (including deleted), and mentorship statuses.
  // This makes the grid behavior deterministic even if server-side filters change.
  const filteredRows = rows.filter((u) => {
    // Role filter: "Admin" in the UI should match both admin and super_admin.
    if (filters.role && filters.role !== 'all') {
      if (filters.role === 'admin') {
        if (u.role !== 'admin' && u.role !== 'super_admin') {
          return false;
        }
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

    if (!window.confirm(confirmLabel)) return;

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

  const handleRestoreUser = async (user) => {
    if (!user?.id) return;
    if (!user.is_deleted) return;
    if (!window.confirm(`Restore ${user.email || user.full_name || 'this user'}?`)) return;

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

  return (
    <div className="min-h-screen p-4 sm:p-6 lg:p-8" style={{ background: 'var(--fc-bg, #f0f4f8)' }}>
      <div className="max-w-7xl mx-auto">
        {/* ─── PAGE HEADER (prototype: no card, clean text + action) ─── */}
        <div className="mb-6 flex items-start justify-between gap-4">
          <div>
            <h1 className="text-2xl sm:text-[28px] font-extrabold text-slate-900 tracking-tight leading-tight">
              User Management
            </h1>
            <p className="mt-1 text-sm text-slate-500 font-medium">
              Oversee, manage, and moderate all users on the platform
            </p>
          </div>
          <button
            className="hidden sm:inline-flex items-center gap-1.5 rounded-[10px] border border-slate-200 bg-white px-3.5 py-2 text-[13px] font-semibold text-slate-600 hover:border-slate-400 hover:text-slate-900 transition-colors shadow-sm"
            onClick={() => toast.info('Invite user coming soon')}
          >
            <svg className="w-4 h-4" fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M12 4v16m8-8H4" /></svg>
            Invite User
          </button>
        </div>

        {/* ─── STAT ROW (prototype: 4 clickable cards with icons) ─── */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
          <button
            onClick={() => setFilters(prev => ({ ...prev, status: 'pending' }))}
            className={`text-left bg-white border rounded-xl p-[18px] flex flex-col gap-1 transition-all hover:shadow-md hover:border-slate-400 ${
              filters.status === 'pending' ? 'border-slate-900 ring-[3px] ring-slate-900/10' : 'border-slate-200'
            }`}
          >
            <div className="flex items-center gap-2.5 mb-1.5">
              <div className="w-8 h-8 rounded-lg bg-amber-50 flex items-center justify-center">
                <svg className="w-[18px] h-[18px] text-amber-600" fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
              </div>
            </div>
            <span className="text-[28px] font-extrabold text-slate-900 leading-none tracking-tight">
              {counts.pending}
            </span>
            <span className="text-[13px] font-semibold text-slate-500">Pending Approval</span>
            <span className="text-xs font-semibold text-amber-600 mt-0.5">Needs review</span>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: 'approved' }))}
            className={`text-left bg-white border rounded-xl p-[18px] flex flex-col gap-1 transition-all hover:shadow-md hover:border-slate-400 ${
              filters.status === 'approved' ? 'border-slate-900 ring-[3px] ring-slate-900/10' : 'border-slate-200'
            }`}
          >
            <div className="flex items-center gap-2.5 mb-1.5">
              <div className="w-8 h-8 rounded-lg bg-emerald-50 flex items-center justify-center">
                <svg className="w-[18px] h-[18px] text-emerald-600" fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
              </div>
            </div>
            <span className="text-[28px] font-extrabold text-slate-900 leading-none tracking-tight">
              {counts.approved}
            </span>
            <span className="text-[13px] font-semibold text-slate-500">Approved Users</span>
            <span className="text-xs font-semibold text-emerald-600 mt-0.5">Active</span>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: 'rejected' }))}
            className={`text-left bg-white border rounded-xl p-[18px] flex flex-col gap-1 transition-all hover:shadow-md hover:border-slate-400 ${
              filters.status === 'rejected' ? 'border-slate-900 ring-[3px] ring-slate-900/10' : 'border-slate-200'
            }`}
          >
            <div className="flex items-center gap-2.5 mb-1.5">
              <div className="w-8 h-8 rounded-lg bg-rose-50 flex items-center justify-center">
                <svg className="w-[18px] h-[18px] text-rose-600" fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M6 18L18 6M6 6l12 12" /></svg>
              </div>
            </div>
            <span className="text-[28px] font-extrabold text-slate-900 leading-none tracking-tight">
              {counts.rejected}
            </span>
            <span className="text-[13px] font-semibold text-slate-500">Rejected</span>
            <span className="text-xs font-semibold text-slate-400 mt-0.5">—</span>
          </button>

          <button
            onClick={() => setFilters(prev => ({ ...prev, status: 'deleted' }))}
            className={`text-left bg-white border rounded-xl p-[18px] flex flex-col gap-1 transition-all hover:shadow-md hover:border-slate-400 ${
              filters.status === 'deleted' ? 'border-slate-900 ring-[3px] ring-slate-900/10' : 'border-slate-200'
            }`}
          >
            <div className="flex items-center gap-2.5 mb-1.5">
              <div className="w-8 h-8 rounded-lg bg-slate-100 flex items-center justify-center">
                <svg className="w-[18px] h-[18px] text-slate-600" fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" /></svg>
              </div>
            </div>
            <span className="text-[28px] font-extrabold text-slate-900 leading-none tracking-tight">
              {counts.deleted}
            </span>
            <span className="text-[13px] font-semibold text-slate-500">Deleted</span>
            <span className="text-xs font-semibold text-slate-400 mt-0.5">Soft-deleted</span>
          </button>
        </div>

        {/* ─── FILTERS BAR (prototype: single-row card) ─── */}
        <div className="bg-white border border-slate-200 rounded-xl p-4 mb-4 flex items-center gap-3 flex-wrap">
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
        </div>

        {/* ─── BULK ACTION BAR (prototype: primary-soft with solid buttons) ─── */}
        {selectedIds.length > 0 && (
          <div className="bg-slate-900/[0.06] border border-slate-900 rounded-xl px-[18px] py-3 mb-4 flex items-center justify-between gap-3 flex-wrap">
            <p className="text-sm font-semibold text-slate-700">
              {selectedIds.length} user{selectedIds.length > 1 && 's'} selected
            </p>
            <div className="flex items-center gap-2 flex-wrap">
              <button
                onClick={() => handleBulkAction('approve')}
                className="inline-flex items-center gap-1 rounded-lg bg-emerald-600 px-3.5 py-1.5 text-[13px] font-semibold text-white hover:brightness-90 transition"
              >
                <CheckCircleIcon className="w-3.5 h-3.5" /> Approve
              </button>
              <button
                onClick={() => handleBulkAction('reject')}
                className="inline-flex items-center gap-1 rounded-lg bg-amber-500 px-3.5 py-1.5 text-[13px] font-semibold text-white hover:brightness-90 transition"
              >
                <XCircleIcon className="w-3.5 h-3.5" /> Reject
              </button>
              <button
                onClick={() => handleBulkAction('delete')}
                className="inline-flex items-center gap-1 rounded-lg bg-rose-600 px-3.5 py-1.5 text-[13px] font-semibold text-white hover:brightness-90 transition"
              >
                <TrashIcon className="w-3.5 h-3.5" /> Delete
              </button>
            </div>
          </div>
        )}

        {/* ─── USER TABLE (prototype: table-card with overflow hidden) ─── */}
        <div className="bg-white border border-slate-200 rounded-2xl overflow-hidden">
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
        </div>
      </div>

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
        isSuperAdminActor={getUserRole && getUserRole() === 'super_admin'}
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
    </div>
  );
}

