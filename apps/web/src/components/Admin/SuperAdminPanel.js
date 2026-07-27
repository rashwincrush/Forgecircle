import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import toast from 'react-hot-toast';
import { toFriendlyToast } from '../../utils/errors';
import logger from '../../utils/logger';
import {
  ShieldCheckIcon,
  KeyIcon,
  ExclamationTriangleIcon,
} from '@heroicons/react/24/outline';

const ManageSuperAdmins = ({ isSuperAdmin }) => {
  const { user } = useAuth();
  const [loading, setLoading] = useState(false);
  const [adminUsers, setAdminUsers] = useState([]);
  const [targetEmail, setTargetEmail] = useState('');
  const [showConfirmation, setShowConfirmation] = useState(false);
  const [selectedUserForRoleChange, setSelectedUserForRoleChange] = useState(null);
  const [mfaVerified, setMfaVerified] = useState(false);

  useEffect(() => {
    if (isSuperAdmin) {
      fetchAdminUsers();
      checkMfaStatus();
      fetchPendingRequests();
    }
  }, [isSuperAdmin]);

  // P1-SEC: Require MFA (AAL2) for super_admin role changes
  const checkMfaStatus = async () => {
    try {
      const { data, error } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
      if (!error && data?.currentLevel === 'aal2') {
        setMfaVerified(true);
      }
    } catch (err) {
      logger.error('MFA check failed:', err);
    }
  };

  const fetchAdminUsers = async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('profiles_with_roles')
        .select('id, first_name, last_name, email, effective_role as role')
        .or('effective_role.eq.admin,effective_role.eq.super_admin')
        .order('updated_at', { ascending: false });
      if (error) throw error;
      setAdminUsers(data || []);
    } catch (err) {
      logger.error('Error fetching admin users:', err);
      toFriendlyToast(toast, err, 'Could not load admin users. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const handleSuperAdminAssignment = async (userIdToUpdate, makeSuperAdmin) => {
    // P1-SEC: Require MFA (AAL2) for super_admin role changes
    if (!mfaVerified) {
      toast.error('Two-factor authentication (AAL2) is required to change super_admin roles. Please enable MFA in your account settings.');
      return;
    }

    setLoading(true);
    try {
      const target =
        adminUsers.find((u) => u.id === userIdToUpdate) || selectedUserForRoleChange;

      const oldRole = target?.role || 'admin';
      const newRole = makeSuperAdmin ? 'super_admin' : 'admin';

      // P0-SEC: Use two-person approval workflow via request_super_admin_change RPC
      const { error: reqError } = await supabase.rpc('request_super_admin_change', {
        p_target_user_id: userIdToUpdate,
        p_old_role: oldRole,
        p_new_role: newRole,
      });

      if (reqError) throw reqError;

      toast.success(
        `Role change request created. Another super admin must approve this change before it takes effect.`,
        { duration: 6000 }
      );

      await fetchAdminUsers();
      await fetchPendingRequests();
    } catch (err) {
      logger.error('Error creating role change request:', err);
      toFriendlyToast(toast, err, 'Failed to create role change request. Please try again.');
    } finally {
      setShowConfirmation(false);
      setSelectedUserForRoleChange(null);
      setLoading(false);
    }
  };

  // P0-SEC: Fetch pending two-person approval requests
  const [pendingRequests, setPendingRequests] = useState([]);

  const fetchPendingRequests = async () => {
    try {
      const { data, error } = await supabase
        .from('super_admin_role_changes')
        .select(`
          id, target_user_id, requested_by, old_role, new_role, status, reason,
          created_at, expires_at,
          target:profiles!super_admin_role_changes_target_user_id_fkey(first_name, last_name, email),
          requester:profiles!super_admin_role_changes_requested_by_fkey(first_name, last_name, email)
        `)
        .eq('status', 'pending')
        .order('created_at', { ascending: false });
      if (error) throw error;
      setPendingRequests(data || []);
    } catch (err) {
      logger.error('Error fetching pending requests:', err);
    }
  };

  // P0-SEC: Approve or reject a pending request
  const handleApproveRequest = async (requestId, approve) => {
    setLoading(true);
    try {
      const { error } = await supabase.rpc('approve_super_admin_change', {
        p_request_id: requestId,
        p_rejection_reason: approve ? null : 'Rejected by reviewer',
      });
      if (error) throw error;

      toast.success(approve ? 'Role change approved and applied.' : 'Role change rejected.');
      await fetchAdminUsers();
      await fetchPendingRequests();
    } catch (err) {
      logger.error('Error approving/rejecting request:', err);
      toFriendlyToast(toast, err, 'Failed to process request. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const findUserByEmailAndPrompt = async () => {
    if (!targetEmail || !targetEmail.includes('@')) {
      toast.error('Please enter a valid email.');
      return;
    }
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('profiles_with_roles')
        .select('id, first_name, last_name, email, effective_role as role')
        .eq('email', targetEmail.trim().toLowerCase())
        .limit(1);
      if (error) throw error;
      if (!data || data.length === 0) {
        toast.error('No user found with this email.');
        return;
      }
      const foundUser = data[0];
      if (foundUser.id === user.id) {
        toast.error('You cannot change your own role.');
        return;
      }
      setSelectedUserForRoleChange(foundUser);
      setShowConfirmation(true);
    } catch (err) {
      logger.error('Error finding user:', err);
      toFriendlyToast(toast, err, 'Search failed. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="space-y-6">
      <div className="bg-[var(--fc-surface)] p-6 rounded-lg shadow-md border border-[var(--fc-border)]">
        <h4 className="text-lg font-semibold text-[var(--fc-text-body)] mb-4 flex items-center">
          <KeyIcon className="h-6 w-6 mr-2 text-[var(--fc-primary)]" /> Assign Super Admin Role
        </h4>
        <div className="flex items-center space-x-3 mb-6">
          <input
            type="email"
            value={targetEmail}
            onChange={(e) => setTargetEmail(e.target.value)}
            placeholder="Enter user's email to find"
            className="form-input flex-grow px-3 py-2 rounded-md border-[var(--fc-border-strong)] focus:border-[var(--fc-primary)] focus:ring-[var(--fc-primary)]"
          />
          <button
            onClick={findUserByEmailAndPrompt}
            disabled={loading}
            className="btn-primary bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] text-[var(--fc-text-on-primary)] px-4 py-2 rounded-md flex items-center justify-center disabled:opacity-50 whitespace-nowrap"
          >
            Find User & Assign
          </button>
        </div>

        <h4 className="text-lg font-semibold text-[var(--fc-text-body)] mb-2">Current Admins & Super Admins</h4>
        {loading && adminUsers.length === 0 ? (
          <div className="flex justify-center items-center py-10">
            <div className="animate-spin rounded-full h-8 w-8 border-t-2 border-b-2 border-[var(--fc-primary)]"></div>
          </div>
        ) : adminUsers.length === 0 ? (
          <p className="text-[var(--fc-text-muted)] text-center py-4">No admin users found.</p>
        ) : (
          <ul className="divide-y divide-[var(--fc-border)]">
            {adminUsers.map((admin) => (
              <li key={admin.id} className="py-4">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="flex items-center">
                      <span className="font-medium text-[var(--fc-text-heading)]">{admin.first_name} {admin.last_name}</span>
                      {admin.role === 'super_admin' && (
                        <span className="ml-2 inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]">
                          Super Admin
                        </span>
                      )}
                       {admin.role === 'admin' && (
                        <span className="ml-2 inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]">
                          Admin
                        </span>
                      )}
                    </div>
                    <p className="text-sm text-[var(--fc-text-muted)] mt-1">{admin.email}</p>
                  </div>
                  {admin.id !== user?.id && (
                    <button
                      onClick={() => {
                        if (admin.role === 'super_admin' && adminUsers.filter(u => u.role === 'super_admin').length <= 1) {
                          toast.error('Cannot revoke the last super admin. Promote another user first.');
                          return;
                        }
                        setSelectedUserForRoleChange(admin);
                        setShowConfirmation(true);
                      }}
                      className={`inline-flex items-center px-3 py-1.5 border text-sm font-medium rounded-md shadow-sm ${
                        admin.role === 'super_admin'
                          ? 'border-[var(--fc-error)] text-[var(--fc-error-text)] bg-[var(--fc-surface)] hover:bg-[var(--fc-error-soft)]'
                          : 'border-[var(--fc-primary)] text-[var(--fc-primary-text)] bg-[var(--fc-surface)] hover:bg-[var(--fc-primary-soft)]'
                      }`}
                    >
                      {admin.role === 'super_admin' ? 'Revoke Super Admin' : 'Make Super Admin'}
                    </button>
                  )}
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>

      {/* P0-SEC: Pending Two-Person Approval Requests */}
      {pendingRequests.length > 0 && (
        <div className="bg-[var(--fc-surface)] p-6 rounded-lg shadow-md border border-[var(--fc-border)]">
          <h4 className="text-lg font-semibold text-[var(--fc-text-body)] mb-4 flex items-center">
            <ExclamationTriangleIcon className="h-6 w-6 mr-2 text-[var(--fc-warning)]" />
            Pending Role Change Requests ({pendingRequests.length})
          </h4>
          <p className="text-sm text-[var(--fc-text-muted)] mb-4">
            The following super admin role changes require approval from a second super admin.
            You cannot approve your own requests.
          </p>
          <ul className="divide-y divide-[var(--fc-border)]">
            {pendingRequests.map((req) => {
              const targetName = req.target ? `${req.target.first_name} ${req.target.last_name}` : 'Unknown';
              const targetEmail = req.target?.email || 'Unknown';
              const requesterName = req.requester ? `${req.requester.first_name} ${req.requester.last_name}` : 'Unknown';
              const isOwnRequest = req.requested_by === user?.id;
              const isPromotion = req.new_role === 'super_admin';
              return (
                <li key={req.id} className="py-4">
                  <div className="flex items-center justify-between">
                    <div>
                      <div className="flex items-center">
                        <span className="font-medium text-[var(--fc-text-heading)]">{targetName}</span>
                        <span className={`ml-2 inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${
                          isPromotion
                            ? 'bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]'
                            : 'bg-[var(--fc-error-soft)] text-[var(--fc-error-text)]'
                        }`}>
                          {isPromotion ? `Promote to ${req.new_role}` : `Demote to ${req.new_role}`}
                        </span>
                      </div>
                      <p className="text-sm text-[var(--fc-text-muted)] mt-1">
                        {targetEmail} — Requested by {requesterName}
                      </p>
                      <p className="text-xs text-[var(--fc-text-muted)] mt-1">
                        Expires: {new Date(req.expires_at).toLocaleString()}
                      </p>
                    </div>
                    <div className="flex space-x-2">
                      {isOwnRequest ? (
                        <span className="text-xs text-[var(--fc-text-muted)] italic">Awaiting approval</span>
                      ) : (
                        <>
                          <button
                            onClick={() => handleApproveRequest(req.id, true)}
                            disabled={loading}
                            className="inline-flex items-center px-3 py-1.5 border text-sm font-medium rounded-md border-[var(--fc-primary)] text-[var(--fc-primary-text)] bg-[var(--fc-surface)] hover:bg-[var(--fc-primary-soft)] disabled:opacity-50"
                          >
                            Approve
                          </button>
                          <button
                            onClick={() => handleApproveRequest(req.id, false)}
                            disabled={loading}
                            className="inline-flex items-center px-3 py-1.5 border text-sm font-medium rounded-md border-[var(--fc-error)] text-[var(--fc-error-text)] bg-[var(--fc-surface)] hover:bg-[var(--fc-error-soft)] disabled:opacity-50"
                          >
                            Reject
                          </button>
                        </>
                      )}
                    </div>
                  </div>
                </li>
              );
            })}
          </ul>
        </div>
      )}

      {showConfirmation && selectedUserForRoleChange && (
        <div className="fixed inset-0 bg-[var(--fc-text-body)] bg-opacity-75 flex items-center justify-center z-50 p-4">
          <div className="bg-[var(--fc-surface)] rounded-lg p-6 max-w-md w-full shadow-xl">
            <h3 className="text-lg font-medium text-[var(--fc-text-heading)] mb-1">Confirm Role Change</h3>
            <p className="text-sm text-[var(--fc-text-body)] mb-2">
              For user: <span className="font-semibold">{selectedUserForRoleChange.email}</span>
            </p>
            <p className="text-sm text-[var(--fc-text-muted)] mt-1">
              Are you sure you want to {
                selectedUserForRoleChange.role === 'super_admin'
                  ? <span className="font-bold text-[var(--fc-error)]">revoke</span>
                  : <span className="font-bold text-[var(--fc-primary)]">grant</span>
              } Super Admin privileges?
            </p>
            <p className="text-xs text-[var(--fc-text-muted)] mt-2">
              {selectedUserForRoleChange.role !== 'super_admin'
                ? 'Granting Super Admin gives complete control over the system. This change requires approval from a second super admin before it takes effect.'
                : 'Revoking Super Admin will demote the user to a regular Admin role. This change requires approval from a second super admin before it takes effect.'}
            </p>
            <div className="flex justify-end space-x-3 mt-6">
              <button
                onClick={() => { setShowConfirmation(false); setSelectedUserForRoleChange(null); }}
                className="px-4 py-2 text-sm font-medium text-[var(--fc-text-body)] bg-[var(--fc-surface)] border border-[var(--fc-border-strong)] rounded-md hover:bg-[var(--fc-surface-soft)] focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-[var(--fc-primary)]"
              >
                Cancel
              </button>
              <button
                onClick={() => {
                  const makeSuperAdmin = selectedUserForRoleChange.role !== 'super_admin';
                  handleSuperAdminAssignment(selectedUserForRoleChange.id, makeSuperAdmin);
                }}
                className={`px-4 py-2 text-sm font-medium text-[var(--fc-text-on-primary)] rounded-md focus:outline-none focus:ring-2 focus:ring-offset-2 ${
                  selectedUserForRoleChange.role === 'super_admin'
                    ? 'bg-[var(--fc-error)] hover:bg-[var(--fc-error)] focus:ring-[var(--fc-error)]'
                    : 'bg-[var(--fc-primary)] hover:bg-[var(--fc-primary-hover)] focus:ring-[var(--fc-primary)]'
                }`}
                disabled={loading}
              >
                {loading ? 'Processing...' : 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

// P0-1/P0-2: ReviewUsers, ReviewJobs, ReviewEvents redirect components REMOVED.
// These were redundant — they just linked to pages already in the sidebar
// (Users, Worklist) and used a dead route (/admin/content-approval).
// The SuperAdminPanel now focuses on its unique purpose: access control.

const SuperAdminPanel = () => {
  const { getUserRole } = useAuth();
  const [activeTab, setActiveTab] = useState('manageSuperAdmins');
  const currentRole = getUserRole();
  const isSuperAdmin = currentRole === 'super_admin';

  if (!isSuperAdmin) {
    return (
      <div className="bg-[var(--fc-error-soft)] border-l-4 border-[var(--fc-error)] text-[var(--fc-error-text)] p-6 rounded-md shadow-md mx-auto max-w-2xl my-10">
        <div className="flex items-center">
          <ExclamationTriangleIcon className="h-8 w-8 mr-3" />
          <div>
            <h3 className="text-xl font-semibold">Access Denied</h3>
            <p className="mt-1">This panel is restricted to Super Administrators only.</p>
          </div>
        </div>
      </div>
    );
  }

  const tabs = [
    { id: 'manageSuperAdmins', label: 'Manage Super Admins', icon: KeyIcon, component: <ManageSuperAdmins isSuperAdmin={isSuperAdmin} /> },
  ];

  return (
    <div className="space-y-6 p-4 md:p-6 bg-[var(--fc-surface-soft)] min-h-screen">
      <div className="bg-[var(--fc-surface)] p-6 rounded-lg shadow-lg border border-[var(--fc-border)]">
        <div className="flex items-center">
          <div className="p-3 bg-[var(--fc-primary-soft)] rounded-full mr-4">
            <ShieldCheckIcon className="h-8 w-8 text-[var(--fc-primary)]" />
          </div>
          <div>
            <h2 className="text-3xl font-bold text-[var(--fc-text-body)]">Super Admin Dashboard</h2>
            <p className="text-md text-[var(--fc-text-body)] mt-1">
              Oversee critical system settings, user roles, and content approvals.
            </p>
          </div>
        </div>
      </div>

      <div className="bg-[var(--fc-surface)] rounded-lg shadow-md">
        <div className="flex border-b border-[var(--fc-border)] px-2 pt-2">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            return (
              <button
                key={tab.id}
                onClick={() => setActiveTab(tab.id)}
                className={`flex items-center space-x-2 px-4 py-3 font-medium text-sm focus:outline-none rounded-t-md transition-colors duration-150 ease-in-out ${
                  activeTab === tab.id
                    ? 'border-b-2 border-[var(--fc-primary)] text-[var(--fc-primary-text)] bg-[var(--fc-primary-soft)]'
                    : 'text-[var(--fc-text-muted)] hover:text-[var(--fc-primary)] hover:bg-[var(--fc-primary-soft)]'
                }`}
              >
                <Icon className="h-5 w-5" />
                <span>{tab.label}</span>
              </button>
            );
          })}
        </div>

        <div className="p-6">
          {tabs.find(tab => tab.id === activeTab)?.component}
        </div>
      </div>
    </div>
  );
};

export default SuperAdminPanel;

