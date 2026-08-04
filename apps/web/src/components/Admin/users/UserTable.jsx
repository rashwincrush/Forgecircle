import React, { useState, useRef, useEffect } from 'react';
import PropTypes from 'prop-types';
import { createPortal } from 'react-dom';
import { getAccountStatus } from '../../../utils/accountStatus';
import { getEffectiveRole } from '../../../utils/roleRouting';
import { ROLE_LABELS as CANONICAL_ROLE_LABELS } from '../../../utils/roleLabels';
import { isAdmin } from '../../../utils/roleIdentity';
import './admin-users-v3.css';
import {
  PencilIcon,
  CheckCircleIcon,
  XCircleIcon,
  TrashIcon,
  ArrowPathIcon,
  DocumentArrowDownIcon,
  DocumentArrowUpIcon,
  EllipsisVerticalIcon,
} from '@heroicons/react/24/outline';

function getRoleBadgeClass(role) {
  // Map canonical roles to legacy badge class names
  const effective = getEffectiveRole(role) || role;
  if (effective === 'platform_owner' || effective === 'platform_admin') return 'au-role-badge super_admin';
  if (effective === 'institute_owner' || effective === 'admin' || effective === 'tenant_admin' || effective === 'customer_success_manager' || effective === 'account_manager' || effective === 'implementation_officer') return 'au-role-badge admin';
  if (effective === 'platform_support') return 'au-role-badge admin';
  if (effective === 'mentor') return 'au-role-badge mentor';
  if (effective === 'employer' || effective === 'recruiter') return 'au-role-badge employer';
  if (effective === 'alumni') return 'au-role-badge alumni';
  if (effective === 'placement_officer' || effective === 'placement') return 'au-role-badge placement';
  // students → blue (prototype: student = blue)
  return 'au-role-badge student';
}

function getRoleLabel(role) {
  return CANONICAL_ROLE_LABELS[role] || CANONICAL_ROLE_LABELS[getEffectiveRole(role)] || role || 'Unknown';
}

function getAvatarColorClass(role) {
  if (isAdmin(role)) return 'teal';
  switch (getEffectiveRole(role) || role) {
    case 'mentor':
      return 'blue';
    case 'employer':
    case 'recruiter':
      return 'amber';
    case 'alumni':
      return 'purple';
    case 'placement':
    case 'placement_officer':
      return 'green';
    default:
      return 'blue'; // students
  }
}

function getInitials(name) {
  if (!name) return '?';
  const parts = name.trim().split(/\s+/);
  if (parts.length >= 2) return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  return parts[0].slice(0, 2).toUpperCase();
}

// Map account status to prototype status-badge class
function getStatusBadgeClass(statusCode) {
  switch (statusCode) {
    case 'approved':
      return 'au-status-badge approved';
    case 'pending':
      return 'au-status-badge pending';
    case 'rejected':
      return 'au-status-badge rejected';
    case 'deleted':
      return 'au-status-badge deleted';
    default:
      return 'au-status-badge pending';
  }
}

function getStatusLabel(statusCode) {
  return statusCode || 'pending';
}

// Mentor status display
function MentorStatus({ user, deriveMentorStatus }) {
  const mentorStatus = deriveMentorStatus ? deriveMentorStatus(user) : user.mentor_status;
  if (!mentorStatus) {
    // Alumni with no mentor status → "Not set"; others → "—"
    if (getEffectiveRole(user.role) === 'alumni') {
      return <span className="au-mentor-status not_set">Not set</span>;
    }
    return <span className="au-mentor-status not_set">—</span>;
  }
  const normalized = mentorStatus.toLowerCase();
  return (
    <span className={`au-mentor-status ${normalized}`}>
      {normalized}
    </span>
  );
}

// Inline row actions matching the prototype exactly
function RowActions({
  user,
  status,
  onApprove,
  onReject,
  onEditRole,
  onToggleActive,
  onSoftDelete,
  onRestoreUser,
  onPurge,
  onDeleteAuth,
  canPurge,
  canHardDelete,
  currentUserId,
}) {
  const [showMore, setShowMore] = useState(false);
  const buttonRef = useRef(null);
  const [menuPos, setMenuPos] = useState({ top: 0, right: 0 });
  const isSelf = currentUserId && user.id === currentUserId;
  const isDeleted = !!user.is_deleted;
  const isActive = user.is_active !== false;

  useEffect(() => {
    if (!showMore || !buttonRef.current) return;
    const rect = buttonRef.current.getBoundingClientRect();
    const viewportH = window.innerHeight;
    const menuH = 280;
    let top = rect.bottom + 8;
    if (top + menuH > viewportH && rect.top - 8 > menuH) {
      top = rect.top - 8 - menuH;
    }
    const right = window.innerWidth - rect.right - 8;
    setMenuPos({ top, right: Math.max(right, 8) });
  }, [showMore]);

  // Pending → Approve + Reject buttons
  if (status.code === 'pending') {
    return (
      <div className="au-row-actions">
        <button
          className="au-btn-row approve"
          onClick={(e) => { e.stopPropagation(); onApprove(user); }}
          title="Approve user"
        >
          <CheckCircleIcon />
          Approve
        </button>
        <button
          className="au-btn-row reject"
          onClick={(e) => { e.stopPropagation(); onReject(user); }}
          title="Reject user"
        >
          <XCircleIcon />
        </button>
      </div>
    );
  }

  // Deleted → Restore button
  if (isDeleted) {
    return (
      <div className="au-row-actions">
        <button
          className="au-btn-row au-btn-restore"
          onClick={(e) => { e.stopPropagation(); onRestoreUser?.(user); }}
          title="Restore user"
        >
          <ArrowPathIcon />
          Restore
        </button>
        {(canPurge || canHardDelete) && (
          <button
            ref={buttonRef}
            className="au-btn-row icon-only"
            onClick={(e) => { e.stopPropagation(); setShowMore(!showMore); }}
            onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); e.stopPropagation(); setShowMore(!showMore); } }}
            aria-expanded={showMore}
            aria-haspopup="menu"
            aria-label="More actions"
            title="More actions"
          >
            <EllipsisVerticalIcon />
          </button>
        )}
        {showMore && createPortal(
          <>
            <div className="fixed inset-0 z-40" onClick={() => setShowMore(false)} />
            <div
              role="menu"
              aria-label="User actions"
              onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setShowMore(false); buttonRef.current?.focus(); } }}
              className="fixed z-50 w-56 rounded-lg shadow-lg ring-1 ring-black ring-opacity-5"
              style={{
                top: menuPos.top,
                right: menuPos.right,
                background: 'var(--fc-surface)',
                border: '1px solid var(--fc-border)',
                borderRadius: '12px',
                padding: '4px',
              }}
            >
              {canPurge && onPurge && (
                <button
                  role="menuitem"
                  onClick={(e) => { e.stopPropagation(); onPurge(user); setShowMore(false); }}
                  className="w-full text-left px-3 py-2 text-sm rounded-lg flex items-center gap-2 hover:bg-red-50 text-red-700"
                >
                  <DocumentArrowDownIcon className="w-4 h-4" />
                  Purge data
                </button>
              )}
              {canHardDelete && onDeleteAuth && (
                <button
                  role="menuitem"
                  onClick={(e) => { e.stopPropagation(); onDeleteAuth(user); setShowMore(false); }}
                  className="w-full text-left px-3 py-2 text-sm rounded-lg flex items-center gap-2 hover:bg-red-50 text-red-800"
                >
                  <DocumentArrowUpIcon className="w-4 h-4" />
                  Delete Auth user
                </button>
              )}
            </div>
          </>,
          document.body
        )}
      </div>
    );
  }

  // Normal → icon-only buttons (edit role, toggle active, soft delete) + more menu
  return (
    <div className="au-row-actions">
      <button
        className="au-btn-row icon-only"
        onClick={(e) => { e.stopPropagation(); onEditRole(user); }}
        title="Edit Role"
      >
        <PencilIcon />
      </button>
      <button
        className="au-btn-row icon-only"
        onClick={(e) => { e.stopPropagation(); onToggleActive(user); }}
        title={isActive ? 'Deactivate user' : 'Activate user'}
        disabled={isSelf}
        style={isSelf ? { opacity: 0.4, cursor: 'not-allowed' } : undefined}
      >
        {isActive ? (
          <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M18.364 18.364A9 9 0 005.636 5.636m12.728 12.728A9 9 0 015.636 5.636m12.728 12.728L5.636 5.636" /></svg>
        ) : (
          <svg fill="none" stroke="currentColor" strokeWidth={2} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
        )}
      </button>
      <button
        className="au-btn-row icon-only"
        onClick={(e) => { e.stopPropagation(); onSoftDelete(user); }}
        title="Soft Delete"
        disabled={isSelf}
        style={isSelf ? { opacity: 0.4, cursor: 'not-allowed' } : undefined}
      >
        <TrashIcon />
      </button>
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
      <div className="au-table-card">
        <div className="au-loading-row">Loading users…</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="au-table-card">
        <div className="au-empty-state">
          <div className="au-empty-state-title">Failed to load users</div>
          <div className="au-empty-state-text">Please try again or check your connection.</div>
        </div>
      </div>
    );
  }

  if (!rows.length) {
    return (
      <div className="au-table-card">
        <div className="au-empty-state">
          <svg className="au-empty-state-icon" fill="none" stroke="currentColor" strokeWidth={1.5} viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" /></svg>
          <div className="au-empty-state-title">No users found</div>
          <div className="au-empty-state-text">Try adjusting your search or filters to find what you're looking for.</div>
        </div>
      </div>
    );
  }

  return (
    <div className="au-table-card">
      <div className="overflow-x-auto">
        <table className="au-user-table">
          <thead>
            <tr>
              <th className="checkbox-col">
                <div
                  className={`au-checkbox ${rows.length > 0 && selectedIds.length === rows.length ? 'checked' : ''}`}
                  onClick={onToggleSelectAll}
                />
              </th>
              <th>User</th>
              <th>Role</th>
              <th>Status</th>
              <th>Mentor</th>
              <th>Joined</th>
              <th className="actions-col">Actions</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((user) => {
              const selected = selectedIds.includes(user.id);
              const status = getAccountStatus(user);
              const avatarColor = getAvatarColorClass(user.role);
              const joinedDate = user.created_at
                ? new Date(user.created_at).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })
                : '—';

              return (
                <tr
                  key={user.id}
                  className={selected ? 'selected' : ''}
                  onClick={() => onView(user)}
                >
                  <td className="checkbox-col" onClick={(e) => e.stopPropagation()}>
                    <div
                      className={`au-checkbox ${selected ? 'checked' : ''}`}
                      onClick={() => onToggleSelect(user.id)}
                    />
                  </td>
                  <td>
                    <div className="au-user-cell">
                      <div className={`au-user-avatar ${avatarColor}`}>
                        {user.avatar_url ? (
                          <img src={user.avatar_url} alt={user.full_name || 'User'} />
                        ) : (
                          getInitials(user.full_name)
                        )}
                      </div>
                      <div className="au-user-info">
                        <div className="au-user-name">{user.full_name || 'N/A'}</div>
                        <div className="au-user-email">{user.email}</div>
                      </div>
                    </div>
                  </td>
                  <td>
                    <span className={getRoleBadgeClass(user.role)}>
                      {getRoleLabel(user.role)}
                    </span>
                  </td>
                  <td>
                    <span className={getStatusBadgeClass(status.code)}>
                      {getStatusLabel(status.code)}
                    </span>
                  </td>
                  <td>
                    <MentorStatus user={user} deriveMentorStatus={deriveMentorStatus} />
                  </td>
                  <td style={{ fontSize: '12px', color: 'var(--fc-text-muted)', whiteSpace: 'nowrap' }}>
                    {joinedDate}
                  </td>
                  <td className="actions-col">
                    <RowActions
                      user={user}
                      status={status}
                      onApprove={onApprove}
                      onReject={onReject}
                      onEditRole={onEditRole}
                      onToggleActive={onToggleActive}
                      onSoftDelete={onSoftDelete}
                      onRestoreUser={onRestoreUser}
                      onPurge={onPurge}
                      onDeleteAuth={onDeleteAuth}
                      canPurge={canPurge}
                      canHardDelete={canHardDelete}
                      currentUserId={currentUserId}
                    />
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      {/* Pagination */}
      <div className="au-pagination">
        <div className="au-pagination-info">
          {hasTotalCount && totalCount > 0 ? (
            <>Showing <strong>{pageStartIndex}</strong>–<strong>{pageEndIndex}</strong> of <strong>{totalCount}</strong></>
          ) : (
            <>Page <strong>{page}</strong>{totalPages ? <> / <strong>{totalPages}</strong></> : null}</>
          )}
        </div>
        <div className="au-pagination-controls">
          <button
            className="au-page-btn"
            onClick={() => onPageChange(Math.max(1, page - 1))}
            disabled={page === 1}
          >
            ‹
          </button>
          <span className="au-page-btn active">{page}</span>
          {totalPages && page < totalPages && (
            <>
              {page + 1 <= totalPages && (
                <button className="au-page-btn" onClick={() => onPageChange(page + 1)}>
                  {page + 1}
                </button>
              )}
              {page + 2 < totalPages && <span className="au-page-ellipsis">…</span>}
              {page + 1 < totalPages && (
                <button className="au-page-btn" onClick={() => onPageChange(totalPages)}>
                  {totalPages}
                </button>
              )}
            </>
          )}
          <button
            className="au-page-btn"
            onClick={() => onPageChange(page + 1)}
            disabled={!canGoNext}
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
