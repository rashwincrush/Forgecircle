import React, { useState, useRef, useEffect } from 'react';
import PropTypes from 'prop-types';
import { createPortal } from 'react-dom';
import Avatar from '../../common/Avatar';
import { getAccountStatus, ACCOUNT_STATUS_META } from '../../../utils/accountStatus';
import {
  UsersIcon,
  MapPinIcon,
  EyeIcon,
  PencilIcon,
  CheckCircleIcon,
  XCircleIcon,
  DocumentArrowDownIcon,
  DocumentArrowUpIcon,
  TrashIcon,
  EllipsisVerticalIcon,
} from '@heroicons/react/24/outline';

const ROLE_MAPPINGS = {
  alumni: 'Alumni',
  mentor: 'Mentor',
  employer: 'Employer',
  mentee_student: 'Mentee/Student',
  student: 'Mentee/Student',
  admin: 'Admin',
  super_admin: 'Super Admin',
};

function getRoleBadge(role) {
  switch (role) {
    case 'admin':
    case 'super_admin':
      return 'bg-slate-100 text-slate-800';
    case 'mentor':
      return 'bg-blue-50 text-blue-700';
    case 'employer':
      return 'bg-amber-50 text-amber-700';
    case 'mentee_student':
    case 'student':
      return 'bg-blue-50 text-blue-700';
    case 'placement':
      return 'bg-emerald-50 text-emerald-700';
    default:
      return 'bg-slate-100 text-slate-600';
  }
}

function getRoleLabel(role) {
  return ROLE_MAPPINGS[role] || 'Unknown';
}

function StatusBadge({ value }) {
  if (!value) {
    return (
      <span className="inline-flex items-center gap-1.5 rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-medium text-slate-600">
        <span className="w-1.5 h-1.5 rounded-full bg-slate-400" />
        Not set
      </span>
    );
  }

  const normalized = value.toLowerCase();
  const styles =
    normalized === 'approved'
      ? { bg: 'bg-emerald-50', text: 'text-emerald-700', dot: 'bg-emerald-500' }
      : normalized === 'pending'
      ? { bg: 'bg-amber-50', text: 'text-amber-700', dot: 'bg-amber-500' }
      : normalized === 'rejected'
      ? { bg: 'bg-rose-50', text: 'text-rose-700', dot: 'bg-rose-500' }
      : { bg: 'bg-slate-50', text: 'text-slate-700', dot: 'bg-slate-400' };

  const label = normalized.charAt(0).toUpperCase() + normalized.slice(1);

  return (
    <span className={`inline-flex items-center gap-1.5 rounded-full ${styles.bg} px-2.5 py-0.5 text-xs font-medium ${styles.text}`}>
      <span className={`w-1.5 h-1.5 rounded-full ${styles.dot}`} />
      {label}
    </span>
  );
}

function RowActionsMenu({
  user,
  status,
  onApprove,
  onReject,
  onSoftDelete,
  onRestoreUser,
  onMenteeAction,
  onMentorAction,
  currentUserId,
  onPurge,
  onDeleteAuth,
  canPurge,
  canHardDelete,
}) {
  const [isOpen, setIsOpen] = useState(false);
  const buttonRef = useRef(null);
  const [menuPosition, setMenuPosition] = useState({ top: 0, right: 0 });

  useEffect(() => {
    if (!isOpen || !buttonRef.current) return;

    const rect = buttonRef.current.getBoundingClientRect();

    const preferredTop = rect.bottom + 8; // open downward by default
    const menuHeight = 320; // approximate max menu height in px
    const viewportHeight = window.innerHeight || document.documentElement.clientHeight;

    let top = preferredTop;

    // If there isn't enough space below, open above the button instead.
    if (preferredTop + menuHeight > viewportHeight && rect.top - 8 > menuHeight) {
      top = rect.top - 8 - menuHeight;
    }

    const right = (window.innerWidth || document.documentElement.clientWidth) - rect.right - 8;

    setMenuPosition({ top, right: Math.max(right, 8) });
  }, [isOpen]);

  if (!onApprove || !onReject || !onSoftDelete) return null;

  return (
    <div className="relative">
      <button
        title="User actions"
        ref={buttonRef}
        onClick={() => setIsOpen((prev) => !prev)}
        className="inline-flex items-center justify-center w-[40px] h-[40px] rounded-lg text-gray-400 hover:text-ocean-600 hover:bg-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
      >
        <EllipsisVerticalIcon className="w-4 h-4" />
      </button>
      {isOpen &&
        createPortal(
          <>
            <div
              className="fixed inset-0 z-40"
              onClick={() => setIsOpen(false)}
            />
            <div
              className="fixed z-50 w-56 max-h-[320px] overflow-y-auto origin-top-right rounded-lg bg-white shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none"
              style={{ top: menuPosition.top, right: menuPosition.right }}
            >
            <div className="py-1">
              <div className="px-3 py-2 text-xs font-semibold text-gray-500 border-b border-gray-100">
                Account moderation
              </div>
              <button
                onClick={() => {
                  if (status.code === 'approved') return;
                  onApprove(user);
                  setIsOpen(false);
                }}
                disabled={status.code === 'approved'}
                className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed hover:bg-gray-50 text-gray-700"
              >
                <CheckCircleIcon className="w-4 h-4 text-green-600" />
                Approve user
              </button>
              <button
                onClick={() => {
                  if (status.code === 'rejected') return;
                  onReject(user);
                  setIsOpen(false);
                }}
                disabled={status.code === 'rejected'}
                className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed hover:bg-gray-50 text-gray-700"
              >
                <XCircleIcon className="w-4 h-4 text-red-600" />
                Reject user
              </button>
              {!user.is_deleted && user.id !== currentUserId && (
                <button
                  title="Soft delete: close the account but keep all data. User becomes read-only and cannot perform new actions. Contact your administrator for more information."
                  onClick={() => {
                    onSoftDelete(user);
                    setIsOpen(false);
                  }}
                  className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 hover:bg-gray-50 text-gray-700"
                >
                  <TrashIcon className="w-4 h-4 text-red-600" />
                  Soft delete user
                </button>
              )}
              {user.is_deleted && user.id !== currentUserId && onRestoreUser && (
                <button
                  title="Restore: re-enable a soft-deleted user."
                  onClick={() => {
                    onRestoreUser(user);
                    setIsOpen(false);
                  }}
                  className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 hover:bg-gray-50 text-gray-700"
                >
                  <UsersIcon className="w-4 h-4 text-ocean-600" />
                  Restore user
                </button>
              )}
              {user.is_deleted && user.id !== currentUserId && (canPurge || canHardDelete) && (
                <>
                  <div className="px-3 py-2 text-xs font-semibold text-gray-500 border-b border-t border-gray-100 mt-1">
                    Danger zone
                  </div>
                  {canPurge && onPurge && (
                    <button
                      title="Purge data: permanently remove this user's data from the app. This cannot be undone. Contact your administrator for more information."
                      onClick={() => {
                        onPurge(user);
                        setIsOpen(false);
                      }}
                      className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 hover:bg-red-50 text-red-700"
                    >
                      <DocumentArrowDownIcon className="w-4 h-4" />
                      Purge data
                    </button>
                  )}
                  {canHardDelete && onDeleteAuth && (
                    <button
                      title="Delete Auth user: remove this user's login from the system. This cannot be undone. Contact your administrator for more information."
                      onClick={() => {
                        onDeleteAuth(user);
                        setIsOpen(false);
                      }}
                      className="w-full text-left px-4 py-2 text-sm flex items-center gap-2 hover:bg-red-50 text-red-800"
                    >
                      <DocumentArrowUpIcon className="w-4 h-4" />
                      Delete Auth user
                    </button>
                  )}
                </>
              )}
            </div>
            </div>
          </>,
          document.body
        )}
    </div>
  );
}

export default function UserTable({
  rows,
  loading,
  error,
  page,
  pageSize,
  totalCount,
  selectedIds,
  onToggleSelect,
  onToggleSelectAll,
  onView,
  onEditRole,
  onApprove,
  onReject,
  onToggleActive,
  onSoftDelete,
  onRestoreUser,
  onPurge,
  onDeleteAuth,
  canPurge,
  canHardDelete,
  currentUserId,
  onPageChange,
  onMenteeAction,
  onMentorAction,
  deriveMentorStatus,
}) {
  const hasTotalCount = typeof totalCount === 'number';
  const totalPages = hasTotalCount
    ? Math.max(1, Math.ceil(totalCount / pageSize))
    : null;
  const canGoNext = hasTotalCount
    ? page < totalPages
    : rows.length === pageSize;

  const pageStartIndex = rows.length ? (page - 1) * pageSize + 1 : 0;
  const pageEndIndex = rows.length ? pageStartIndex + rows.length - 1 : 0;

  if (loading && !rows.length) {
    return (
      <div className="flex items-center justify-center py-12 text-sm text-gray-500">
        Loading users...
      </div>
    );
  }

  if (error) {
    return (
      <div className="rounded-lg border border-red-200 bg-red-50 p-4 text-sm text-red-700">
        Failed to load users. Please try again.
      </div>
    );
  }

  if (!rows.length) {
    return (
      <div className="rounded-lg border border-gray-200 bg-white p-8 text-center text-sm text-gray-600">
        <UsersIcon className="w-8 h-8 mx-auto mb-3 text-gray-400" />
        <p>No users found for the current filters.</p>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <div className="overflow-x-auto">
        <table className="min-w-full divide-y divide-slate-100">
          <thead className="bg-slate-50 border-b border-slate-200">
            <tr>
              <th scope="col" className="relative py-3 pl-4 pr-3 text-left sm:pl-6 w-10">
                <input
                  type="checkbox"
                  className="absolute left-4 top-1/2 -mt-2 h-[18px] w-[18px] rounded-[5px] border-slate-300 text-slate-900 focus:ring-slate-900/20"
                  checked={rows.length > 0 && selectedIds.length === rows.length}
                  onChange={onToggleSelectAll}
                />
              </th>
              <th scope="col" className="py-3 pl-2 pr-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em] sm:pl-3">
                User
              </th>
              <th scope="col" className="px-4 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                Role
              </th>
              <th scope="col" className="px-2 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                <span className="sr-only">Edit role</span>
              </th>
              <th scope="col" className="px-4 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                Status
              </th>
              <th scope="col" className="hidden md:table-cell px-4 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                Mentor
              </th>
              <th scope="col" className="hidden md:table-cell px-4 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                Location
              </th>
              <th scope="col" className="hidden md:table-cell px-4 py-3 text-left text-[11px] font-bold text-slate-500 uppercase tracking-[0.08em]">
                Last Login
              </th>
              <th scope="col" className="relative py-3 pl-3 pr-4 sm:pr-6">
                <span className="sr-only">Actions</span>
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((user) => {
              const selected = selectedIds.includes(user.id);
              const status = getAccountStatus(user);
              const statusMeta = ACCOUNT_STATUS_META[status.code] || ACCOUNT_STATUS_META.unknown;

              return (
                <tr
                  key={user.id}
                  className={`transition-colors cursor-pointer hover:bg-slate-50 ${selected ? 'bg-slate-900/[0.04]' : ''}`}
                  onClick={() => onView(user)}
                >
                  <td className="relative py-3.5 pl-4 pr-3 sm:pl-6 w-10" onClick={(e) => e.stopPropagation()}>
                    <input
                      type="checkbox"
                      className="absolute left-4 top-1/2 -mt-2 h-[18px] w-[18px] rounded-[5px] border-slate-300 text-slate-900 focus:ring-slate-900/20"
                      checked={selected}
                      onChange={() => onToggleSelect(user.id)}
                    />
                  </td>
                  <td className="py-3.5 pl-2 pr-3 text-sm sm:pl-3">
                    <div className="flex items-center gap-3">
                      <div className="h-9 w-9 flex-shrink-0">
                        <Avatar
                          src={user.avatar_url ?? null}
                          alt={user.full_name || 'User'}
                          size={36}
                          rounded="lg"
                        />
                      </div>
                      <div className="min-w-0">
                        <div className="text-[13px] font-semibold text-slate-900 truncate">{user.full_name || 'N/A'}</div>
                        <p className="text-[11px] text-slate-500 truncate">{user.email}</p>
                        {user.current_position && (
                          <p className="text-[11px] text-slate-400 truncate">{user.current_position}</p>
                        )}
                      </div>
                    </div>
                  </td>
                  <td className="py-3.5 px-4" onClick={(e) => e.stopPropagation()}>
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        title="View details"
                        onClick={() => onView(user)}
                        className="inline-flex items-center justify-center w-7 h-7 rounded-full text-slate-400 hover:text-slate-700 hover:bg-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-slate-900/20"
                      >
                        <EyeIcon className="w-4 h-4" />
                      </button>
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[11px] font-semibold capitalize ${getRoleBadge(
                          user.role
                        )}`}
                      >
                        {getRoleLabel(user.role)}
                      </span>
                    </div>
                  </td>
                  <td className="py-3.5 px-2" onClick={(e) => e.stopPropagation()}>
                    <button
                      type="button"
                      title="Edit role"
                      onClick={() => onEditRole(user)}
                      className="inline-flex items-center justify-center w-7 h-7 rounded-full text-slate-400 hover:text-slate-700 hover:bg-slate-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-slate-900/20"
                    >
                      <PencilIcon className="w-4 h-4" />
                    </button>
                  </td>
                  <td className="py-3.5 px-4">
                    <span
                      className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium ${statusMeta.badgeClass}`}
                    >
                      <span className={`w-1.5 h-1.5 rounded-full ${statusMeta.dotClass || 'bg-slate-400'}`} />
                      {statusMeta.label}
                    </span>
                  </td>
                  <td className="hidden md:table-cell py-3.5 px-4">
                    <StatusBadge value={deriveMentorStatus ? deriveMentorStatus(user) : user.mentor_status} />
                  </td>
                  <td className="hidden md:table-cell py-3.5 px-4">
                    <div className="flex items-center text-[13px] text-slate-600">
                      <MapPinIcon className="w-3.5 h-3.5 mr-1 text-slate-400" />
                      {user.location || 'N/A'}
                    </div>
                  </td>
                  <td className="hidden md:table-cell py-3.5 px-4">
                    <span className="text-[13px] text-slate-600" title={user.last_sign_in_at || ''}>
                      {user.last_sign_in_at
                        ? new Date(user.last_sign_in_at).toLocaleString()
                        : 'N/A'}
                    </span>
                  </td>
                  <td className="py-3.5 px-4" onClick={(e) => e.stopPropagation()}>
                    <div className="flex items-center space-x-2">
                      <RowActionsMenu
                        user={user}
                        status={status}
                        onApprove={onApprove}
                        onReject={onReject}
                        onToggleActive={onToggleActive}
                        onSoftDelete={onSoftDelete}
                        onRestoreUser={onRestoreUser}
                        onMenteeAction={onMenteeAction}
                        onMentorAction={onMentorAction}
                        currentUserId={currentUserId}
                        onPurge={onPurge}
                        onDeleteAuth={onDeleteAuth}
                        canPurge={canPurge}
                        canHardDelete={canHardDelete}
                      />
                    </div>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      {/* Pagination — prototype: surface-soft bg, border-top, page buttons */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3 px-[18px] py-3.5 bg-slate-50 border-t border-slate-200">
        <p className="text-xs font-medium text-slate-500">
          {hasTotalCount && totalCount > 0 ? (
            <>
              Showing <span className="font-semibold text-slate-700">{pageStartIndex}</span>
              {'–'}
              <span className="font-semibold text-slate-700">{pageEndIndex}</span>
              {' '}of <span className="font-semibold text-slate-700">{totalCount}</span> users
            </>
          ) : (
            <>
              Page <span className="font-semibold text-slate-700">{page}</span>
              {totalPages && (
                <>
                  {' '} / <span className="font-semibold text-slate-700">{totalPages}</span>
                </>
              )}
            </>
          )}
        </p>
        <div className="flex items-center gap-1.5">
          <button
            onClick={() => onPageChange(Math.max(1, page - 1))}
            disabled={page === 1}
            className="inline-flex items-center justify-center w-8 h-8 rounded-lg border border-slate-200 bg-white text-slate-600 hover:border-slate-400 hover:text-slate-900 disabled:opacity-40 disabled:cursor-not-allowed text-sm transition"
            aria-label="Previous page"
          >
            ‹
          </button>
          {totalPages && totalPages > 1 && (
            <>
              <span className="inline-flex items-center justify-center w-8 h-8 rounded-lg bg-slate-900 text-white text-sm font-semibold">
                {page}
              </span>
              {page < totalPages && (
                <button
                  onClick={() => onPageChange(page + 1)}
                  className="inline-flex items-center justify-center w-8 h-8 rounded-lg border border-slate-200 bg-white text-slate-600 hover:border-slate-400 hover:text-slate-900 text-sm font-semibold transition"
                >
                  {page + 1}
                </button>
              )}
              {page + 1 < totalPages && (
                <span className="text-slate-400 px-1">…</span>
              )}
              {page + 1 < totalPages && (
                <button
                  onClick={() => onPageChange(totalPages)}
                  className="inline-flex items-center justify-center min-w-[32px] h-8 px-2 rounded-lg border border-slate-200 bg-white text-slate-600 hover:border-slate-400 hover:text-slate-900 text-sm font-semibold transition"
                >
                  {totalPages}
                </button>
              )}
            </>
          )}
          <button
            onClick={() => onPageChange(page + 1)}
            disabled={!canGoNext}
            className="inline-flex items-center justify-center w-8 h-8 rounded-lg border border-slate-200 bg-white text-slate-600 hover:border-slate-400 hover:text-slate-900 disabled:opacity-40 disabled:cursor-not-allowed text-sm transition"
            aria-label="Next page"
          >
            ›
          </button>
        </div>
      </div>
    </div>
  );
}

UserTable.propTypes = {
  rows: PropTypes.array,
  loading: PropTypes.bool,
  error: PropTypes.object,
  page: PropTypes.number,
  pageSize: PropTypes.number,
  totalCount: PropTypes.number,
  selectedIds: PropTypes.array,
  onToggleSelect: PropTypes.func,
  onToggleSelectAll: PropTypes.func,
  onView: PropTypes.func,
  onEditRole: PropTypes.func,
  onApprove: PropTypes.func,
  onReject: PropTypes.func,
  onToggleActive: PropTypes.func,
  onSoftDelete: PropTypes.func,
  onRestoreUser: PropTypes.func,
  onPurge: PropTypes.func,
  onDeleteAuth: PropTypes.func,
  canPurge: PropTypes.bool,
  canHardDelete: PropTypes.bool,
  currentUserId: PropTypes.string,
  onPageChange: PropTypes.func,
  onMenteeAction: PropTypes.func,
  onMentorAction: PropTypes.func,
  deriveMentorStatus: PropTypes.func,
};
