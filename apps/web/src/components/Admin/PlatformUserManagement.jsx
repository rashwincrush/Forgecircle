import React, { useState, useEffect } from 'react';
import { getAdminUsers, searchAdminUserByEmail } from '../../api/admin';
import {
  getTenants,
  getTenantMembershipsForUserIds,
  assignPlatformRole,
  addTenantMember,
  removeTenantMember,
} from '../../api/tenants';
import { useAuth } from '../../contexts/AuthContext';
import { canPerformSuperAdminActions } from '../../utils/capabilityAdapter';
import { isAdmin } from '../../utils/roleIdentity';
import { ROLE_LABELS, TENANT_ROLE_OPTIONS, PLATFORM_ROLE_OPTIONS } from '../../utils/roleLabels';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';
import { ConfirmationDialog } from '../../components/shared/ConfirmationDialog';

// Canonical platform_role_enum values (FW1: assign_platform_role RPC)
const PLATFORM_ROLES = PLATFORM_ROLE_OPTIONS;

const TENANT_ROLES = TENANT_ROLE_OPTIONS;

export default function PlatformUserManagement() {
  const { user: currentUser, permissions } = useAuth();
  const [users, setUsers] = useState([]);
  const [tenants, setTenants] = useState([]);
  const [memberships, setMemberships] = useState([]);
  const [loading, setLoading] = useState(true);
  const [processing, setProcessing] = useState(false);

  const [searchEmail, setSearchEmail] = useState('');
  const [foundUser, setFoundUser] = useState(null);
  const [selectedRole, setSelectedRole] = useState('platform_admin');

  const [addMember, setAddMember] = useState({
    userId: '',
    tenantId: '',
    role: 'admin',
  });
  const [confirmDialog, setConfirmDialog] = useState(null);

  const isSuperAdmin = canPerformSuperAdminActions({ permissions });

  const loadData = async () => {
    setLoading(true);
    try {
      // Fetch users with individual error handling
      let userList = [];
      try {
        userList = await getAdminUsers();
        setUsers(userList);
      } catch (err) {
        logger.error('Failed to fetch users:', err);
        setUsers([]);
        toast.error('Failed to load platform users.');
      }

      // Fetch tenants with individual error handling
      try {
        const tenantList = await getTenants();
        setTenants(tenantList.sort((a, b) => (a.display_name || '').localeCompare(b.display_name || '')));
      } catch (err) {
        logger.error('Failed to fetch tenants:', err);
        setTenants([]);
        toast.error('Failed to load tenants.');
      }

      // Fetch memberships with individual error handling
      if (userList.length > 0) {
        try {
          const userIds = userList.map((u) => u.id);
          const memData = await getTenantMembershipsForUserIds(userIds);
          setMemberships(memData);
        } catch (err) {
          logger.error('Failed to fetch memberships:', err);
          setMemberships([]);
        }
      } else {
        setMemberships([]);
      }
    } catch (err) {
      logger.error('Platform user management load failed', err);
      toast.error('Failed to load platform users.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleFindUser = async () => {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!searchEmail || !emailRegex.test(searchEmail)) {
      toast.error('Enter a valid email.');
      return;
    }
    setProcessing(true);
    try {
      const data = await searchAdminUserByEmail(searchEmail);
      if (!data) {
        toast.error('No user found with this email.');
        setFoundUser(null);
        return;
      }
      setFoundUser(data);
    } catch (err) {
      logger.error('Find user failed', err);
      toast.error('Search failed.');
    } finally {
      setProcessing(false);
    }
  };

  const handleAssignPlatformRole = async () => {
    if (!foundUser) return;
    if (foundUser.id === currentUser?.id) {
      toast.error('You cannot change your own role.');
      return;
    }
    setProcessing(true);
    try {
      // FW1: Use canonical assign_platform_role RPC (not changeUserRole which
      // routes to assign_tenant_role for tenant-level roles)
      await assignPlatformRole(foundUser.id, selectedRole);
      toast.success(`User assigned as ${selectedRole}.`);
      setSearchEmail('');
      setFoundUser(null);
      await loadData();
    } finally {
      setProcessing(false);
    }
  };

  const handleAddToTenant = async (e) => {
    e.preventDefault();
    if (!addMember.userId || !addMember.tenantId) {
      toast.error('Select a user and a tenant.');
      return;
    }
    setProcessing(true);
    try {
      await addTenantMember(addMember.tenantId, addMember.userId, addMember.role);
      toast.success('User added to tenant.');
      setAddMember({ userId: '', tenantId: '', role: 'admin' });
      await loadData();
    } catch (err) {
      logger.error('Add tenant member failed', err);
      toast.error(err.message || 'Failed to add user to tenant.');
    } finally {
      setProcessing(false);
    }
  };

  const handleRemoveFromTenant = (tenantId, userId, tenantName) => {
    setConfirmDialog({
      title: 'Remove User',
      description: `Remove user from ${tenantName}?`,
      confirmText: 'Remove',
      variant: 'danger',
      itemName: tenantName,
      onConfirm: async () => {
        setConfirmDialog(null);
        setProcessing(true);
        try {
          await removeTenantMember(tenantId, userId);
          toast.success('Removed from tenant.');
          await loadData();
        } catch (err) {
          logger.error('Remove tenant member failed', err);
          toast.error(err.message || 'Failed to remove user from tenant.');
        } finally {
          setProcessing(false);
        }
      },
    });
  };

  const membershipsForUser = (userId) =>
    memberships.filter((m) => m.user_id === userId);

  return (
    <div className="min-h-screen bg-[var(--fc-bg)] p-4 md:p-8">
      <div className="mx-auto max-w-5xl space-y-6">
        <div className="fc-card p-6 md:p-8">
          <h1 className="text-2xl font-bold text-[var(--fc-text-heading)]">Platform Users & Roles</h1>
          <p className="text-sm text-[var(--fc-text-muted)] mt-1">
            Manage implementation team, support staff, and tenant memberships.
          </p>
        </div>

        <div className="fc-card p-6 md:p-8">
          <h2 className="text-lg font-bold text-[var(--fc-text-heading)] mb-4">Add or Update Platform User</h2>
          <div className="flex flex-col md:flex-row gap-3 items-end">
            <div className="flex-1 w-full">
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">Email</label>
              <input
                type="email"
                value={searchEmail}
                onChange={(e) => { setSearchEmail(e.target.value); setFoundUser(null); }}
                placeholder="user@forgecircle.com"
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm"
              />
            </div>
            <div className="w-full md:w-48">
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">Platform Role</label>
              <select
                value={selectedRole}
                onChange={(e) => setSelectedRole(e.target.value)}
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm"
              >
                {PLATFORM_ROLES.map((r) => (
                  <option key={r.value} value={r.value}>{r.label}</option>
                ))}
              </select>
            </div>
            <div className="flex gap-2 w-full md:w-auto">
              <button
                type="button"
                onClick={handleFindUser}
                disabled={processing}
                aria-label="Find user"
                className="rounded-xl bg-[var(--fc-surface-soft)] border border-[var(--fc-border)] px-4 py-2 text-sm font-medium disabled:opacity-50"
              >
                Find
              </button>
              <button
                type="button"
                onClick={handleAssignPlatformRole}
                disabled={processing || !foundUser || !isSuperAdmin}
                aria-label="Assign role"
                className="rounded-xl bg-[var(--fc-primary)] px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
              >
                Assign Role
              </button>
            </div>
          </div>
          {foundUser && (
            <div className="mt-4 rounded-xl bg-[var(--fc-surface-soft)] p-3 text-sm">
              <span className="font-semibold text-[var(--fc-text-heading)]">
                {foundUser.first_name || ''} {foundUser.last_name || ''}
              </span>
              <span className="text-[var(--fc-text-muted)] ml-2">{foundUser.email}</span>
              <span className="ml-2 rounded-full bg-[var(--fc-primary-soft)] px-2 py-0.5 text-xs text-[var(--fc-primary)]">
                {foundUser.role}
              </span>
            </div>
          )}
          {!isSuperAdmin && (
            <p className="mt-2 text-xs text-[var(--fc-error)]">Only super admins can assign platform roles.</p>
          )}
        </div>

        <div className="fc-card p-6 md:p-8">
          <h2 className="text-lg font-bold text-[var(--fc-text-heading)] mb-4">Assign Institution Membership</h2>
          <form onSubmit={handleAddToTenant} className="grid grid-cols-1 md:grid-cols-4 gap-3 items-end">
            <div>
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">Platform User</label>
              <select
                value={addMember.userId}
                onChange={(e) => setAddMember({ ...addMember, userId: e.target.value })}
                required
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm"
              >
                <option value="">Select user</option>
                {users.map((u) => (
                  <option key={u.id} value={u.id}>
                    {(u.first_name || u.last_name) ? `${u.first_name || ''} ${u.last_name || ''}`.trim() : u.email} ({u.role})
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">Institution</label>
              <select
                value={addMember.tenantId}
                onChange={(e) => setAddMember({ ...addMember, tenantId: e.target.value })}
                required
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm"
              >
                <option value="">Select institution</option>
                {tenants.map((t) => (
                  <option key={t.id} value={t.id}>{t.display_name}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">Institute Role</label>
              <select
                value={addMember.role}
                onChange={(e) => setAddMember({ ...addMember, role: e.target.value })}
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2 text-sm"
              >
                {TENANT_ROLES.map((r) => (
                  <option key={r.value} value={r.value}>{r.label}</option>
                ))}
              </select>
            </div>
            <button
              type="submit"
              disabled={processing}
              className="rounded-xl bg-[var(--fc-primary)] px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
            >
              Add to Tenant
            </button>
          </form>
        </div>

        <div className="fc-card p-6 md:p-8">
          <h2 className="text-lg font-bold text-[var(--fc-text-heading)] mb-4">Platform Users</h2>
          {loading ? (
            <div className="space-y-4">
              {[1, 2, 3].map(i => (
                <div key={i} className="py-4 border-b border-[var(--fc-border)] animate-pulse">
                  <div className="h-4 bg-[var(--fc-border-soft)] rounded w-48 mb-2"></div>
                  <div className="h-3 bg-[var(--fc-border-soft)] rounded w-64 mb-2"></div>
                  <div className="flex gap-2">
                    <div className="h-6 bg-[var(--fc-border-soft)] rounded w-20"></div>
                    <div className="h-6 bg-[var(--fc-border-soft)] rounded w-20"></div>
                  </div>
                </div>
              ))}
            </div>
          ) : users.length === 0 ? (
            <p className="text-[var(--fc-text-muted)]">No platform users found.</p>
          ) : (
            <div className="divide-y divide-[var(--fc-border)]">
              {users.map((u) => (
                <div key={u.id} className="py-4">
                  <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-2">
                    <div>
                      <div className="text-sm font-semibold text-[var(--fc-text-heading)]">
                        {(u.first_name || u.last_name) ? `${u.first_name || ''} ${u.last_name || ''}`.trim() : 'Unnamed'}
                      </div>
                      <div className="text-xs text-[var(--fc-text-muted)]">{u.email}</div>
                      <div className="mt-1 flex gap-2">
                        <span className={`rounded-full px-2 py-0.5 text-xs ${isAdmin(u.role) ? 'bg-[var(--fc-primary-soft)] text-[var(--fc-primary)]' : 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-muted)]'}`}>
                          {ROLE_LABELS[u.role] || u.role}
                        </span>
                        <span className={`rounded-full px-2 py-0.5 text-xs ${u.is_active ? 'bg-green-100 text-green-700' : 'bg-red-100 text-red-700'}`}>
                          {u.is_active ? 'active' : 'inactive'}
                        </span>
                      </div>
                    </div>
                  </div>
                  <div className="mt-2">
                    <div className="text-xs font-semibold text-[var(--fc-text-heading)]">Institution memberships</div>
                    {membershipsForUser(u.id).length === 0 ? (
                      <div>
                        <p className="text-xs text-[var(--fc-text-muted)]">No institution memberships.</p>
                        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                          Assign this user to an institution to grant tenant access.
                        </div>
                      </div>
                    ) : (
                      <ul className="mt-1 space-y-1">
                        {membershipsForUser(u.id).map((m) => (
                          <li key={m.id} className="flex items-center justify-between text-sm">
                            <span className="text-[var(--fc-text-body)]">
                              {m.tenants?.display_name || m.tenant_id} — <span className="text-[var(--fc-text-muted)]">{m.role}</span>
                            </span>
                            <button
                              type="button"
                              onClick={() => handleRemoveFromTenant(m.tenant_id, u.id, m.tenants?.display_name || 'tenant')}
                              disabled={processing}
                              className="text-xs text-[var(--fc-error)] hover:underline disabled:opacity-50"
                            >
                              Remove
                            </button>
                          </li>
                        ))}
                      </ul>
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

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
      />
    </div>
  );
}
