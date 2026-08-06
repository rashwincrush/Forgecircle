import React, { useState, useEffect, useCallback } from 'react';
import {
  UserPlusIcon,
  EnvelopeIcon,
  ShieldCheckIcon,
  ArrowPathIcon,
  TrashIcon,
  ClockIcon,
  CheckCircleIcon,
  XCircleIcon,
  ExclamationTriangleIcon,
} from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import { usePermissions } from '../../hooks/usePermissions';
import {
  adminCreateInvitation,
  adminListInvitations,
  adminRevokeInvitation,
  adminResendInvitation,
} from '../../api/admin';
import { sendAdminInviteEmail } from '../../utils/emailService';
import { getFriendlyErrorMessage } from '../../utils/errors';
import logger from '../../utils/logger';
import { ConfirmationDialog } from '../../components/shared/ConfirmationDialog';

const INVITE_ROLES = [
  { value: 'placement_officer', label: 'Placement Officer' },
  { value: 'admin', label: 'Program Admin' },
  { value: 'institute_admin', label: 'Institute Admin' },
  { value: 'institute_owner', label: 'Institute Owner' },
];

const STATUS_STYLES = {
  pending: { icon: ClockIcon, color: 'text-slate-600', bg: 'bg-slate-50', label: 'Pending' },
  accepted: { icon: CheckCircleIcon, color: 'text-green-600', bg: 'bg-green-50', label: 'Accepted' },
  revoked: { icon: XCircleIcon, color: 'text-red-600', bg: 'bg-red-50', label: 'Revoked' },
  expired: { icon: ExclamationTriangleIcon, color: 'text-gray-500', bg: 'bg-gray-50', label: 'Expired' },
};

const InviteUsersPage = () => {
  const { isSuperAdmin } = usePermissions();

  const [invitations, setInvitations] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showInviteForm, setShowInviteForm] = useState(false);
  const [filterStatus, setFilterStatus] = useState('all');
  const [submitting, setSubmitting] = useState(false);

  // Confirmation dialog state
  const [confirmDialog, setConfirmDialog] = useState(null);

  // Form state
  const [formData, setFormData] = useState({
    email: '',
    role: 'placement_officer',
    firstName: '',
    lastName: '',
  });

  const availableRoles = isSuperAdmin
    ? INVITE_ROLES
    : INVITE_ROLES.filter((r) => r.value !== 'institute_owner');

  const fetchInvitations = useCallback(async () => {
    setLoading(true);
    try {
      const data = await adminListInvitations({
        status: filterStatus === 'all' ? null : filterStatus,
      });
      setInvitations(Array.isArray(data) ? data : []);
    } catch (err) {
      logger.error('Failed to fetch invitations:', err);
      toast.error(getFriendlyErrorMessage(err, 'Failed to load invitations.'));
    } finally {
      setLoading(false);
    }
  }, [filterStatus]);

  useEffect(() => {
    fetchInvitations();
  }, [fetchInvitations]);

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
  };

  const handleCreateInvite = async (e) => {
    e.preventDefault();
    if (!formData.email.trim() || !formData.role) {
      toast.error('Email and role are required.');
      return;
    }

    setSubmitting(true);
    try {
      const result = await adminCreateInvitation({
        email: formData.email.trim().toLowerCase(),
        role: formData.role,
        firstName: formData.firstName.trim() || null,
        lastName: formData.lastName.trim() || null,
      });

      if (result && result.token) {
        // Send invite email
        let emailFailed = false;
        try {
          await sendAdminInviteEmail({
            email: formData.email.trim().toLowerCase(),
            first_name: formData.firstName.trim() || 'there',
            role: formData.role,
            invite_token: result.token,
          });
        } catch (emailErr) {
          emailFailed = true;
          logger.error('Invite email failed:', emailErr);
          toast.success('Invitation created, but email delivery failed. Share the link manually.');
        }

        if (!emailFailed) {
          toast.success(`Invitation sent to ${formData.email.trim()}`);
        }
        setFormData({ email: '', role: 'placement_officer', firstName: '', lastName: '' });
        setShowInviteForm(false);
        fetchInvitations();
      }
    } catch (err) {
      logger.error('Failed to create invitation:', err);
      toast.error(getFriendlyErrorMessage(err, 'Failed to create invitation.'));
    } finally {
      setSubmitting(false);
    }
  };

  const handleRevoke = (invitationId, email) => {
    setConfirmDialog({
      title: 'Revoke Invitation',
      description: `Revoke invitation for ${email}?`,
      confirmText: 'Revoke',
      variant: 'danger',
      itemName: email,
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          await adminRevokeInvitation({ invitationId });
          toast.success('Invitation revoked.');
          fetchInvitations();
        } catch (err) {
          logger.error('Failed to revoke:', err);
          toast.error(getFriendlyErrorMessage(err, 'Failed to revoke invitation.'));
        }
      },
    });
  };

  const handleResend = async (invitationId, email) => {
    try {
      const result = await adminResendInvitation({ invitationId });
      if (result && result.token) {
        try {
          await sendAdminInviteEmail({
            email,
            first_name: 'there',
            role: result.role,
            invite_token: result.token,
          });
        } catch (emailErr) {
          logger.error('Resend email failed:', emailErr);
        }
        toast.success(`Invitation resent to ${email}`);
        fetchInvitations();
      }
    } catch (err) {
      logger.error('Failed to resend:', err);
      toast.error(getFriendlyErrorMessage(err, 'Failed to resend invitation.'));
    }
  };

  const formatDate = (dateStr) => {
    if (!dateStr) return '—';
    return new Date(dateStr).toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });
  };

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      {/* Header */}
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2">
            <UserPlusIcon className="h-7 w-7 text-ocean-600" />
            Invite Users
          </h1>
          <p className="text-sm text-gray-500 mt-1">
            Send role-specific invitations for placement officers, admins, and other privileged roles.
          </p>
        </div>
        <button
          onClick={() => setShowInviteForm(!showInviteForm)}
          className="inline-flex items-center gap-2 rounded-lg bg-ocean-600 px-4 py-2 text-sm font-medium text-white hover:bg-ocean-700 transition-colors"
        >
          <UserPlusIcon className="h-5 w-5" />
          New Invitation
        </button>
      </div>

      {/* Invite Form */}
      {showInviteForm && (
        <div className="mb-6 rounded-xl border border-ocean-200 bg-ocean-50/50 p-6">
          <h2 className="text-lg font-semibold text-gray-800 mb-4">Send New Invitation</h2>
          <form onSubmit={handleCreateInvite} className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Email Address <span className="text-red-500">*</span>
              </label>
              <input
                type="email"
                name="email"
                value={formData.email}
                onChange={handleInputChange}
                required
                placeholder="user@example.com"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Role <span className="text-red-500">*</span>
              </label>
              <select
                name="role"
                value={formData.role}
                onChange={handleInputChange}
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm bg-white focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              >
                {availableRoles.map((r) => (
                  <option key={r.value} value={r.value}>{r.label}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">First Name (optional)</label>
              <input
                type="text"
                name="firstName"
                value={formData.firstName}
                onChange={handleInputChange}
                placeholder="John"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Last Name (optional)</label>
              <input
                type="text"
                name="lastName"
                value={formData.lastName}
                onChange={handleInputChange}
                placeholder="Doe"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>
            <div className="md:col-span-2 flex items-center gap-3 mt-2">
              <button
                type="submit"
                disabled={submitting}
                className="inline-flex items-center gap-2 rounded-lg bg-ocean-600 px-5 py-2 text-sm font-medium text-white hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {submitting ? (
                  <>
                    <ArrowPathIcon className="h-4 w-4 animate-spin" />
                    Sending...
                  </>
                ) : (
                  <>
                    <EnvelopeIcon className="h-4 w-4" />
                    Send Invitation
                  </>
                )}
              </button>
              <button
                type="button"
                onClick={() => setShowInviteForm(false)}
                className="rounded-lg border border-gray-300 px-5 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50"
              >
                Cancel
              </button>
            </div>
          </form>
          <div className="mt-4 rounded-lg bg-blue-50 border border-blue-200 p-3">
            <p className="text-xs text-blue-800">
              <ShieldCheckIcon className="h-4 w-4 inline mr-1" />
              The invitee will receive an email with a secure link. They must register using that link to get the assigned role.
              Invitations expire after 7 days. You can resend or revoke at any time.
            </p>
          </div>
        </div>
      )}

      {/* Filter Tabs */}
      <div className="flex items-center gap-2 mb-4">
        {['all', 'pending', 'accepted', 'revoked', 'expired'].map((s) => (
          <button
            key={s}
            onClick={() => setFilterStatus(s)}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium capitalize transition-colors ${
              filterStatus === s
                ? 'bg-ocean-600 text-white'
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            {s}
          </button>
        ))}
      </div>

      {/* Invitations Table */}
      {loading ? (
        <div className="flex items-center justify-center py-12">
          <ArrowPathIcon className="h-6 w-6 animate-spin text-gray-400" />
          <span className="ml-2 text-gray-500">Loading invitations...</span>
        </div>
      ) : invitations.length === 0 ? (
        <div className="text-center py-12">
          <UserPlusIcon className="h-12 w-12 text-gray-300 mx-auto mb-3" />
          <p className="text-gray-500">No invitations found. Click "New Invitation" to send one.</p>
        </div>
      ) : (
        <div className="overflow-x-auto rounded-xl border border-gray-200">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Email</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Role</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Invited By</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Created</th>
                <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Expires</th>
                <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {invitations.map((inv) => {
                const statusStyle = STATUS_STYLES[inv.status] || STATUS_STYLES.pending;
                const StatusIcon = statusStyle.icon;
                return (
                  <tr key={inv.id} className="hover:bg-gray-50">
                    <td className="px-4 py-3 text-sm text-gray-900">
                      {inv.email}
                      {inv.first_name || inv.last_name ? (
                        <span className="text-gray-400 ml-1">({[inv.first_name, inv.last_name].filter(Boolean).join(' ')})</span>
                      ) : null}
                    </td>
                    <td className="px-4 py-3 text-sm text-gray-700 capitalize">
                      {inv.role?.replace(/_/g, ' ')}
                    </td>
                    <td className="px-4 py-3">
                      <span className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium ${statusStyle.bg} ${statusStyle.color}`}>
                        <StatusIcon className="h-3 w-3" />
                        {statusStyle.label}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-sm text-gray-500">
                      {inv.inviter_email || '—'}
                    </td>
                    <td className="px-4 py-3 text-sm text-gray-500">
                      {formatDate(inv.created_at)}
                    </td>
                    <td className="px-4 py-3 text-sm text-gray-500">
                      {formatDate(inv.expires_at)}
                    </td>
                    <td className="px-4 py-3 text-right">
                      {inv.status === 'pending' && (
                        <div className="flex items-center justify-end gap-2">
                          <button
                            onClick={() => handleResend(inv.id, inv.email)}
                            title="Resend"
                            className="rounded-lg p-1.5 text-gray-400 hover:bg-blue-50 hover:text-blue-600"
                          >
                            <ArrowPathIcon className="h-4 w-4" />
                          </button>
                          <button
                            onClick={() => handleRevoke(inv.id, inv.email)}
                            title="Revoke"
                            className="rounded-lg p-1.5 text-gray-400 hover:bg-red-50 hover:text-red-600"
                          >
                            <TrashIcon className="h-4 w-4" />
                          </button>
                        </div>
                      )}
                      {inv.status === 'expired' && (
                        <button
                          onClick={() => handleResend(inv.id, inv.email)}
                          title="Resend"
                          className="rounded-lg p-1.5 text-gray-400 hover:bg-blue-50 hover:text-blue-600"
                        >
                          <ArrowPathIcon className="h-4 w-4" />
                        </button>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      <ConfirmationDialog
        isOpen={!!confirmDialog}
        onClose={() => setConfirmDialog(null)}
        onConfirm={confirmDialog?.onConfirm}
        title={confirmDialog?.title || ''}
        description={confirmDialog?.description || ''}
        confirmText={confirmDialog?.confirmText || 'Confirm'}
        variant={confirmDialog?.variant || 'danger'}
        itemName={confirmDialog?.itemName}
        loading={confirmDialog?.loading}
      >
        {confirmDialog?.children}
      </ConfirmationDialog>
    </div>
  );
};

export default InviteUsersPage;
