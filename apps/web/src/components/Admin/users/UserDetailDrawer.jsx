import React, { useState } from 'react';
import PropTypes from 'prop-types';
import { Dialog, Transition } from '@headlessui/react';
import { XMarkIcon, CheckCircleIcon, XCircleIcon, TrashIcon, ArrowPathIcon } from '@heroicons/react/24/outline';
import { getAccountStatus } from '../../../utils/accountStatus';
import { getEffectiveRole } from '../../../utils/roleRouting';
import { ROLE_LABELS as CANONICAL_ROLE_LABELS } from '../../../utils/roleLabels';
import { isAdmin } from '../../../utils/roleIdentity';
import './admin-users-v3.css';

function getRoleBadgeClass(role) {
  const effective = getEffectiveRole(role) || role;
  if (effective === 'platform_owner' || effective === 'platform_admin' || effective === 'institute_owner') return 'au-role-badge super_admin';
  if (effective === 'admin' || effective === 'tenant_admin' || effective === 'customer_success_manager' || effective === 'account_manager' || effective === 'implementation_officer') return 'au-role-badge admin';
  if (effective === 'platform_support') return 'au-role-badge admin';
  if (effective === 'mentor') return 'au-role-badge mentor';
  if (effective === 'employer' || effective === 'recruiter') return 'au-role-badge employer';
  if (effective === 'alumni') return 'au-role-badge alumni';
  if (effective === 'placement_officer' || effective === 'placement') return 'au-role-badge placement';
  return 'au-role-badge student';
}

function getStatusBadgeClass(statusCode) {
  switch (statusCode) {
    case 'approved': return 'au-status-badge approved';
    case 'pending': return 'au-status-badge pending';
    case 'rejected': return 'au-status-badge rejected';
    case 'deleted': return 'au-status-badge deleted';
    default: return 'au-status-badge pending';
  }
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
      return 'blue';
  }
}

function getInitials(name) {
  if (!name) return '?';
  const parts = name.trim().split(/\s+/);
  if (parts.length >= 2) return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  return parts[0].slice(0, 2).toUpperCase();
}

export default function UserDetailDrawer({
  user,
  open,
  onClose,
  onApproveUser,
  onRejectUser,
  onToggleActiveUser,
  onSoftDeleteUser,
  onRestoreUser,
  onPurgeUser,
  onHardDeleteUser,
  onDeleteAuthUser,
  canPurge,
  canHardDelete,
  currentUserId,
  onMentorAction,
  isBusy,
}) {
  const [pendingAction, setPendingAction] = useState(null);
  if (!user) return null;

  const status = getAccountStatus(user);
  const isSelf = currentUserId && user.id === currentUserId;
  const isDeleted = !!user.is_deleted;
  const isActive = user.is_active !== false;
  const mentorStatus = (user.mentor_profile_status || user.mentor_status || '').toLowerCase();
  const hasPendingMentorRequest =
    Boolean(user.mentor_profile_status && user.mentor_profile_status.toLowerCase() === 'pending');

  const executeAction = async (key, actionFn) => {
    if (!actionFn || pendingAction) return;
    setPendingAction(key);
    try {
      await actionFn();
    } finally {
      setPendingAction(null);
    }
  };

  const isDisabled = (key) => pendingAction === key || pendingAction !== null;

  const avatarColor = getAvatarColorClass(user.role);
  const joinedDate = user.created_at
    ? new Date(user.created_at).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })
    : '—';
  const lastActive = user.last_sign_in_at
    ? new Date(user.last_sign_in_at).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })
    : 'Never';

  return (
    <Transition.Root show={open} as={React.Fragment}>
      <Dialog as="div" className="relative z-[60]" onClose={onClose}>
        <Transition.Child
          as={React.Fragment}
          enter="ease-out duration-300"
          enterFrom="opacity-0"
          enterTo="opacity-100"
          leave="ease-in duration-200"
          leaveFrom="opacity-100"
          leaveTo="opacity-0"
        >
          <div className="au-drawer-overlay" />
        </Transition.Child>

        <div className="fixed inset-0 overflow-hidden">
          <div className="absolute inset-0 overflow-hidden">
            <div className="pointer-events-none fixed inset-y-0 right-0 flex max-w-full pl-10">
              <Transition.Child
                as={React.Fragment}
                enter="transform transition ease-out duration-300"
                enterFrom="translate-x-full"
                enterTo="translate-x-0"
                leave="transform transition ease-in duration-200"
                leaveFrom="translate-x-0"
                leaveTo="translate-x-full"
              >
                <Dialog.Panel className="pointer-events-auto au-drawer">
                  {/* Drawer header */}
                  <div className="au-drawer-header">
                    <div className="au-drawer-header-content">
                      <div className={`au-drawer-avatar ${avatarColor}`}>
                        {user.avatar_url ? (
                          <img src={user.avatar_url} alt={user.full_name || 'User'} />
                        ) : (
                          getInitials(user.full_name)
                        )}
                      </div>
                      <div>
                        <div className="au-drawer-name">{user.full_name || 'N/A'}</div>
                        <div className="au-drawer-email">{user.email}</div>
                      </div>
                    </div>
                    <button className="au-drawer-close" onClick={onClose}>
                      <XMarkIcon />
                    </button>
                  </div>

                  {/* Drawer body */}
                  <div className="au-drawer-body">
                    {/* Profile section */}
                    <div className="au-drawer-section">
                      <div className="au-drawer-section-title">Profile</div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Full Name</div>
                        <div className="au-drawer-field-value">{user.full_name || 'N/A'}</div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Email</div>
                        <div className="au-drawer-field-value">{user.email}</div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Role</div>
                        <div className="au-drawer-field-value">
                          <span className={getRoleBadgeClass(user.role)}>
                            {CANONICAL_ROLE_LABELS[getEffectiveRole(user.role) || user.role] || 'Unknown'}
                          </span>
                        </div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Account Status</div>
                        <div className="au-drawer-field-value">
                          <span className={getStatusBadgeClass(status.code)}>
                            {status.code || 'pending'}
                          </span>
                        </div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Mentor Status</div>
                        <div className="au-drawer-field-value">
                          {mentorStatus || (user.role === 'alumni' ? 'Not set' : 'Not applicable')}
                        </div>
                      </div>
                    </div>

                    {/* Details section */}
                    <div className="au-drawer-section">
                      <div className="au-drawer-section-title">Details</div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Joined</div>
                        <div className="au-drawer-field-value">{joinedDate}</div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Last Active</div>
                        <div className="au-drawer-field-value">{lastActive}</div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Location</div>
                        <div className="au-drawer-field-value">{user.location || 'N/A'}</div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Active</div>
                        <div className="au-drawer-field-value">{isActive ? 'Yes' : 'No'}</div>
                      </div>
                      {user.current_position && (
                        <div className="au-drawer-field">
                          <div className="au-drawer-field-label">Position</div>
                          <div className="au-drawer-field-value">{user.current_position}</div>
                        </div>
                      )}
                    </div>

                    {/* Admin Actions Log section */}
                    <div className="au-drawer-section">
                      <div className="au-drawer-section-title">Admin Actions Log</div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Profile approval</div>
                        <div className="au-drawer-field-value">
                          {status.code === 'approved' ? 'Approved' : status.code === 'rejected' ? 'Rejected' : 'Pending review'}
                        </div>
                      </div>
                      <div className="au-drawer-field">
                        <div className="au-drawer-field-label">Deleted</div>
                        <div className="au-drawer-field-value">{isDeleted ? 'Yes' : 'No'}</div>
                      </div>
                      {hasPendingMentorRequest && (
                        <div className="au-drawer-field">
                          <div className="au-drawer-field-label">Mentor request</div>
                          <div className="au-drawer-field-value">Pending review</div>
                        </div>
                      )}
                    </div>
                  </div>

                  {/* Drawer actions */}
                  <div className="au-drawer-actions">
                    {isDeleted ? (
                      <button
                        className="au-btn-drawer primary"
                        disabled={!onRestoreUser || isBusy || isSelf || isDisabled('restore')}
                        onClick={() => executeAction('restore', () => onRestoreUser?.(user))}
                      >
                        <ArrowPathIcon />
                        {pendingAction === 'restore' ? 'Restoring…' : 'Restore'}
                      </button>
                    ) : (
                      <button
                        className="au-btn-drawer success"
                        disabled={!onApproveUser || isBusy || status.code === 'approved' || isDisabled('approve')}
                        onClick={() => executeAction('approve', () => onApproveUser?.(user))}
                      >
                        <CheckCircleIcon />
                        {pendingAction === 'approve' ? 'Approving…' : 'Approve'}
                      </button>
                    )}
                    {!isDeleted && (
                      <button
                        className="au-btn-drawer ghost"
                        disabled={!onRejectUser || isBusy || status.code === 'rejected' || isDisabled('reject')}
                        onClick={() => executeAction('reject', () => onRejectUser?.(user))}
                      >
                        <XCircleIcon />
                        {pendingAction === 'reject' ? 'Rejecting…' : 'Reject'}
                      </button>
                    )}
                    {!isDeleted && (
                      <button
                        className="au-btn-drawer ghost"
                        disabled={!onToggleActiveUser || isBusy || isSelf || isDisabled('toggle')}
                        onClick={() => executeAction('toggle', () => onToggleActiveUser?.(user))}
                      >
                        {isActive ? 'Deactivate' : 'Activate'}
                      </button>
                    )}
                    {!isDeleted && (
                      <button
                        className="au-btn-drawer danger"
                        disabled={!onSoftDeleteUser || isBusy || isSelf || isDisabled('soft-delete')}
                        onClick={() => executeAction('soft-delete', () => onSoftDeleteUser?.(user))}
                      >
                        <TrashIcon />
                        {pendingAction === 'soft-delete' ? 'Deleting…' : 'Soft Delete'}
                      </button>
                    )}
                    {isDeleted && canPurge && onPurgeUser && (
                      <button
                        className="au-btn-drawer danger"
                        disabled={isBusy || isSelf || isDisabled('purge')}
                        onClick={() => executeAction('purge', () => onPurgeUser?.(user))}
                      >
                        Purge Data
                      </button>
                    )}
                    {isDeleted && canHardDelete && onDeleteAuthUser && (
                      <button
                        className="au-btn-drawer danger"
                        disabled={isBusy || isSelf || isDisabled('delete-auth')}
                        onClick={() => executeAction('delete-auth', () => onDeleteAuthUser?.(user))}
                      >
                        Delete Auth
                      </button>
                    )}
                  </div>
                </Dialog.Panel>
              </Transition.Child>
            </div>
          </div>
        </div>
      </Dialog>
    </Transition.Root>
  );
}

UserDetailDrawer.propTypes = {
  user: PropTypes.object,
  open: PropTypes.bool,
  onClose: PropTypes.func,
  onApproveUser: PropTypes.func,
  onRejectUser: PropTypes.func,
  onToggleActiveUser: PropTypes.func,
  onSoftDeleteUser: PropTypes.func,
  onRestoreUser: PropTypes.func,
  onPurgeUser: PropTypes.func,
  onHardDeleteUser: PropTypes.func,
  onDeleteAuthUser: PropTypes.func,
  canPurge: PropTypes.bool,
  canHardDelete: PropTypes.bool,
  currentUserId: PropTypes.string,
  onMentorAction: PropTypes.func,
  isBusy: PropTypes.bool,
};
