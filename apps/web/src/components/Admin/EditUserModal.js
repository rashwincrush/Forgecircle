import React, { useState, useEffect } from 'react';
import PropTypes from 'prop-types';
import { Dialog, Transition } from '@headlessui/react';
import { XMarkIcon } from '@heroicons/react/24/outline';
import { blockUser, endAllMentorshipsWithUser } from '../../api/mentorshipApi';
import { toast } from 'react-hot-toast';
import { ConfirmationDialog } from '../../components/shared/ConfirmationDialog';

const EditUserModal = ({ user, isOpen, onClose, onSave, isSuperAdminActor = false }) => {
  const [selectedRole, setSelectedRole] = useState('');
  const [actionLoading, setActionLoading] = useState(false);
  const [roleError, setRoleError] = useState('');
  const [confirmDialog, setConfirmDialog] = useState(null);
  const [blockReason, setBlockReason] = useState('Admin action — policy violation');
  const [endMentorshipsReason, setEndMentorshipsReason] = useState('Admin-initiated bulk end');

  // VULN-025: All 7 canonical tenant roles must be available for assignment.
  // The admin role is package-adaptive: displayed as Alumni Coordinator, Placement
  // Coordinator, or Program Admin depending on the tenant's active package.
  const ALL_ROLES = [
    { name: 'institute_owner', description: 'Institute Owner — owns the institute, delegates authority' },
    { name: 'institute_admin', description: 'Institute Admin — full institute control, appoints coordinators' },
    { name: 'admin', description: 'Coordinator (Alumni/Placement/Program) — manages programs based on package' },
    { name: 'placement_officer', description: 'Placement Officer — executes placement drives, contacts companies' },
    { name: 'student', description: 'Mentee/Student' },
    { name: 'alumni', description: 'Alumni' },
    { name: 'employer', description: 'Employer' },
  ];

  useEffect(() => {
    // When the modal opens, reset the selected role.
    if (isOpen) {
      setSelectedRole('');
      setRoleError('');
    }
  }, [isOpen]);

  if (!user) return null;

  const handleRoleChange = (e) => {
    setSelectedRole(e.target.value);
  };

  const handleSave = () => {
    if (!selectedRole) {
      setRoleError('Please select a new role.');
      return;
    }
    onSave(user.id, selectedRole);
    onClose();
  };

  const handleBlockUser = () => {
    setBlockReason('Admin action — policy violation');
    setConfirmDialog({
      type: 'block',
      title: 'Block User',
      description: `Block ${user.full_name}? This will disconnect all their mentorship relationships. Enter a reason (visible in audit logs):`,
      confirmText: 'Block User',
      variant: 'danger',
      itemName: user.full_name,
    });
  };

  const runBlockUser = async () => {
    const reason = blockReason?.trim();
    if (!reason) return;
    setConfirmDialog(prev => ({ ...prev, loading: true }));
    setActionLoading(true);
    try {
      await blockUser(user.id, reason);
      toast.success(`Blocked ${user.full_name} and disconnected mentorships`);
      setConfirmDialog(null);
    } catch (err) {
      toast.error(err.message || 'Failed to block user');
      setConfirmDialog(null);
    } finally {
      setActionLoading(false);
    }
  };

  const handleEndAllMentorships = () => {
    setEndMentorshipsReason('Admin-initiated bulk end');
    setConfirmDialog({
      type: 'end-mentorships',
      title: 'End All Mentorships',
      description: `End all mentorship relationships for ${user.full_name}? This will disconnect them from all active mentorships.`,
      confirmText: 'End All',
      variant: 'warning',
      itemName: user.full_name,
    });
  };

  const runEndAllMentorships = async () => {
    const reason = endMentorshipsReason?.trim() || 'Admin-initiated bulk end';
    setConfirmDialog(prev => ({ ...prev, loading: true }));
    setActionLoading(true);
    try {
      await endAllMentorshipsWithUser(user.id, reason);
      toast.success(`Ended all mentorships for ${user.full_name}`);
      setConfirmDialog(null);
    } catch (err) {
      toast.error(err.message || 'Failed to end mentorships');
      setConfirmDialog(null);
    } finally {
      setActionLoading(false);
    }
  };

  // Filter out the user's current role from the list of options
  const availableRoles = ALL_ROLES.filter(r => r.name !== user.role);

  return (
    <Transition appear show={isOpen} as={React.Fragment}>
      <Dialog as="div" className="relative z-20" onClose={onClose}>
        <Transition.Child as={React.Fragment} enter="ease-out duration-300" enterFrom="opacity-0" enterTo="opacity-100" leave="ease-in duration-200" leaveFrom="opacity-100" leaveTo="opacity-0">
          <div className="fixed inset-0 bg-black bg-opacity-30" />
        </Transition.Child>
        <div className="fixed inset-0 overflow-y-auto">
          <div className="flex min-h-full items-center justify-center p-4 text-center">
            <Transition.Child as={React.Fragment} enter="ease-out duration-300" enterFrom="opacity-0 scale-95" enterTo="opacity-100 scale-100" leave="ease-in duration-200" leaveFrom="opacity-100 scale-100" leaveTo="opacity-0 scale-95">
              <Dialog.Panel className="w-full max-w-lg transform overflow-hidden rounded-2xl bg-white p-6 text-left align-middle shadow-xl transition-all">
                <Dialog.Title as="h3" className="text-lg font-medium leading-6 text-gray-900 flex justify-between items-center">
                  <span>Edit Role for: {user.full_name}</span>
                  <button onClick={onClose} aria-label="Close" className="text-gray-400 hover:text-gray-600"><XMarkIcon className="h-6 w-6" /></button>
                </Dialog.Title>
                <div className="mt-4 space-y-4">
                  <p className="text-sm text-gray-500">Current Role: <span className="font-semibold text-gray-800">{user.role}</span></p>
                  <div className="space-y-2 pt-2" data-testid="role-selection-group">
                    <p className="text-sm font-medium text-gray-700">Assign New Role</p>
                    <div className="space-y-2" data-testid="role-options">
                      {availableRoles.map(role => (
                        <div key={role.name} className="flex items-center" data-testid={`role-option-${role.name}`}>
                          <input
                            id={role.name}
                            name="role"
                            type="radio"
                            value={role.name}
                            checked={selectedRole === role.name}
                            onChange={handleRoleChange}
                            data-testid={`role-radio-${role.name}`}
                            className="h-4 w-4 border-gray-300 text-indigo-600 focus:ring-indigo-500"
                          />
                          <label htmlFor={role.name} className="ml-3 block text-sm font-medium text-gray-700" data-testid={`role-label-${role.name}`}>
                            {role.description}
                          </label>
                        </div>
                      ))}
                    </div>
                    {selectedRole === 'admin' && (
                      <div className="mt-2 rounded-lg bg-blue-50 border border-blue-200 p-3">
                        <p className="text-xs text-blue-800">
                          This person will be a <strong>Coordinator</strong> — their exact title
                          (Alumni Coordinator, Placement Coordinator, or Program Admin) depends on
                          the institute's current package. They can manage programs but cannot
                          change institute settings.
                        </p>
                      </div>
                    )}
                  </div>
                  {roleError && (
                    <p className="text-sm text-red-600" data-testid="role-error">{roleError}</p>
                  )}
                </div>

                {/* Admin Safety Actions */}
                <div className="mt-4 pt-4 border-t border-gray-200">
                  <p className="text-sm font-medium text-gray-700 mb-2">Admin Safety Actions</p>
                  <div className="flex flex-wrap gap-2">
                    <button
                      type="button"
                      onClick={handleEndAllMentorships}
                      disabled={actionLoading}
                      className="inline-flex items-center justify-center px-3 py-1.5 text-xs font-medium text-slate-700 bg-slate-50 border border-slate-200 rounded-md hover:bg-slate-100 disabled:opacity-50"
                    >
                      {actionLoading ? 'Working...' : 'End All Mentorships'}
                    </button>
                    <button
                      type="button"
                      onClick={handleBlockUser}
                      disabled={actionLoading}
                      className="inline-flex items-center justify-center px-3 py-1.5 text-xs font-medium text-red-700 bg-red-50 border border-red-200 rounded-md hover:bg-red-100 disabled:opacity-50"
                    >
                      {actionLoading ? 'Working...' : 'Block User'}
                    </button>
                  </div>
                  <p className="text-xs text-gray-400 mt-1">These actions are audit-logged.</p>
                </div>

                <div className="mt-6 flex justify-end space-x-3">
                  <button type="button" className="inline-flex justify-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 shadow-sm hover:bg-gray-50" onClick={onClose}>Cancel</button>
                  <button type="button" className="inline-flex items-center justify-center min-h-[44px] px-4 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white text-sm font-medium hover:from-ocean-600 hover:to-ocean-700 transition-[colors,opacity,transform,shadow] duration-200 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed" onClick={handleSave} disabled={!selectedRole}>Save Changes</button>
                </div>
              </Dialog.Panel>
            </Transition.Child>
          </div>
        </div>
      </Dialog>
      <ConfirmationDialog
        isOpen={!!confirmDialog}
        onClose={() => setConfirmDialog(null)}
        onConfirm={confirmDialog?.type === 'block' ? runBlockUser : runEndAllMentorships}
        title={confirmDialog?.title || ''}
        description={confirmDialog?.description || ''}
        confirmText={confirmDialog?.confirmText || 'Confirm'}
        variant={confirmDialog?.variant || 'danger'}
        itemName={confirmDialog?.itemName}
        loading={confirmDialog?.loading}
      >
        <label className="block text-sm font-medium text-gray-700 mb-1">
          Reason
        </label>
        <textarea
          value={confirmDialog?.type === 'block' ? blockReason : endMentorshipsReason}
          onChange={(e) => confirmDialog?.type === 'block' ? setBlockReason(e.target.value) : setEndMentorshipsReason(e.target.value)}
          placeholder="Enter a reason for this action..."
          rows={3}
          className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Reason for action"
        />
      </ConfirmationDialog>
    </Transition>
  );
};

export default EditUserModal;

EditUserModal.propTypes = {
  user: PropTypes.object,
  isOpen: PropTypes.bool,
  onClose: PropTypes.func,
  onSave: PropTypes.func,
  isSuperAdminActor: PropTypes.bool,
};
