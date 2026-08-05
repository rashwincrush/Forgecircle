import React, { useState, useEffect, useCallback } from 'react';
import {
  UsersIcon,
  MagnifyingGlassIcon,
  ShieldExclamationIcon,
  TrashIcon,
  UserPlusIcon,
} from '@heroicons/react/24/outline';
import { getAdminUsers, searchAdminUserByEmail } from '../../api/admin';
import {
  getTenants,
  getTenantMembershipsForUserIds,
  assignPlatformRole,
  addTenantMember,
  removeTenantMember,
} from '../../api/tenants';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';
import { ROLE_LABELS, TENANT_ROLE_OPTIONS } from '../../utils/roleLabels';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { isValidEmail } from '../../utils/validators';
import toast from 'react-hot-toast';
import '../Layout/v3-unified-components.css';

const PLATFORM_ROLES = [
  { value: 'platform_admin', label: 'Platform Admin' },
  { value: 'platform_owner', label: 'Platform Owner' },
  { value: 'implementation_officer', label: 'Implementation Officer' },
  { value: 'customer_success_manager', label: 'Customer Success Manager' },
  { value: 'account_manager', label: 'Account Manager' },
];

const PLATFORM_ADMIN_ROLES = new Set(['platform_owner', 'platform_admin', 'admin']);

export default function PlatformUsersPage() {
  const { user: currentUser } = useAuth();
  const { hasPermission } = usePermissions();
  const canManagePlatformUsers = hasPermission('platform.tenants.manage');

  const [users, setUsers] = useState([]);
  const [tenants, setTenants] = useState([]);
  const [memberships, setMemberships] = useState([]);
  const [loading, setLoading] = useState(true);
  const [processing, setProcessing] = useState(false);

  const [searchEmail, setSearchEmail] = useState('');
  const [foundUser, setFoundUser] = useState(null);
  const [selectedRole, setSelectedRole] = useState('platform_admin');

  const [addMember, setAddMember] = useState({ userId: '', tenantId: '', role: 'admin' });

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      let userList = [];
      let tenantList = [];

      // Fetch users and tenants in parallel
      const [usersResult, tenantsResult] = await Promise.allSettled([
        getAdminUsers(),
        getTenants(),
      ]);

      if (usersResult.status === 'fulfilled') {
        userList = usersResult.value;
        setUsers(userList);
      } else {
        logger.error('Failed to fetch users:', usersResult.reason);
        setUsers([]);
        toFriendlyToast(toast, usersResult.reason, 'Failed to load platform users.');
      }

      if (tenantsResult.status === 'fulfilled') {
        tenantList = tenantsResult.value;
        setTenants(tenantList.sort((a, b) => (a.display_name || '').localeCompare(b.display_name || '')));
      } else {
        logger.error('Failed to fetch tenants:', tenantsResult.reason);
        setTenants([]);
      }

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
      logger.error('Platform users load failed', err);
      toFriendlyToast(toast, err, 'Failed to load platform users.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const handleFindUser = async () => {
    if (!searchEmail || !isValidEmail(searchEmail)) {
      toast.error('Enter a valid email.', { id: 'find-user-validation' });
      return;
    }
    const toastId = toast.loading('Searching...', { id: 'find-user-loading' });
    setProcessing(true);
    try {
      const data = await searchAdminUserByEmail(searchEmail);
      if (!data) {
        toast.dismiss(toastId);
        toast.error('No user found with this email.', { id: 'find-user-not-found' });
        setFoundUser(null);
        return;
      }
      toast.dismiss(toastId);
      setFoundUser(data);
    } catch (err) {
      toast.dismiss(toastId);
      logger.error('Find user failed', err);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.', { id: 'find-user-auth' });
        window.location.href = '/login';
        return;
      }
      toFriendlyToast(toast, err, 'Search failed.');
    } finally {
      setProcessing(false);
    }
  };

  const handleAssignPlatformRole = async () => {
    if (!foundUser) return;
    if (foundUser.id === currentUser?.id) {
      toast.error('You cannot change your own role.', { id: 'assign-role-self' });
      return;
    }
    const toastId = toast.loading('Assigning role...', { id: 'assign-role-loading' });
    setProcessing(true);
    try {
      await assignPlatformRole(foundUser.id, selectedRole);
      toast.dismiss(toastId);
      toast.success(`User assigned as ${selectedRole}.`, { id: 'assign-role-success' });
      setSearchEmail('');
      setFoundUser(null);
      await loadData();
    } catch (err) {
      logger.error('Assign platform role failed', err);
      toast.dismiss(toastId);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.', { id: 'assign-role-auth' });
        window.location.href = '/login';
        return;
      }
      toast.error('Could not assign platform role.', { id: 'assign-role-error' });
    } finally {
      setProcessing(false);
    }
  };

  const handleAddToTenant = async (e) => {
    e.preventDefault();
    if (!addMember.userId || !addMember.tenantId || !addMember.role) {
      toast.error('Select a user, a tenant, and a role.', { id: 'add-tenant-validation' });
      return;
    }
    const toastId = toast.loading('Adding user to tenant...', { id: 'add-tenant-loading' });
    setProcessing(true);
    try {
      await addTenantMember(addMember.tenantId, addMember.userId, addMember.role);
      toast.dismiss(toastId);
      toast.success('User added to tenant.');
      setAddMember({ userId: '', tenantId: '', role: 'admin' });
      await loadData();
    } catch (err) {
      logger.error('Add tenant member failed', err);
      toast.dismiss(toastId);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.', { id: 'add-tenant-auth' });
        window.location.href = '/login';
        return;
      }
      toFriendlyToast(toast, err, 'Could not add user to tenant.');
    } finally {
      setProcessing(false);
    }
  };

  const handleRemoveFromTenant = async (tenantId, userId, tenantName) => {
    const confirmed = window.confirm(`Remove user from ${tenantName}?\n\nThis will revoke their access to this tenant. They will no longer be able to log in or perform any actions.`);
    if (!confirmed) return;
    const toastId = toast.loading('Removing user from tenant...', { id: 'remove-tenant-loading' });
    setProcessing(true);
    try {
      await removeTenantMember(tenantId, userId);
      toast.dismiss(toastId);
      toast.success('Removed from tenant.');
      await loadData();
    } catch (err) {
      logger.error('Remove tenant member failed', err);
      toast.dismiss(toastId);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.', { id: 'remove-tenant-auth' });
        window.location.href = '/login';
        return;
      }
      toFriendlyToast(toast, err, 'Could not remove user from tenant.');
    } finally {
      setProcessing(false);
    }
  };

  const membershipsForUser = useCallback((userId) => memberships.filter((m) => m.user_id === userId), [memberships]);

  if (!canManagePlatformUsers) {
    return (
      <div className="min-h-screen bg-slate-50 p-6 md:p-8">
        <div className="max-w-2xl mx-auto bg-slate-100 border-l-4 border-slate-700 p-6 rounded-lg mt-10">
          <div className="flex items-start gap-3">
            <ShieldExclamationIcon className="w-6 h-6 text-slate-800" />
            <div>
              <h3 className="text-lg font-semibold text-slate-900">Access Denied</h3>
              <p className="text-sm text-slate-900 mt-1">Platform user management requires super admin access.</p>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-6xl mx-auto space-y-6">
        <div className="v3-card bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h1 className="text-2xl font-semibold text-slate-900 flex items-center gap-2">
            <UsersIcon className="w-7 h-7 text-slate-800" />
            Platform Users & Roles
          </h1>
          <p className="text-slate-800 mt-1">
            Manage implementation team, support staff, and tenant memberships.
          </p>
        </div>

        <div className="v3-card bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
            <MagnifyingGlassIcon className="w-5 h-5 text-slate-800" />
            Find & Assign Platform User
          </h2>
          <div className="flex flex-col md:flex-row gap-3 items-end">
            <div className="flex-1 w-full">
              <label className="v3-form-label">Email</label>
              <input
                type="email"
                value={searchEmail}
                onChange={(e) => { setSearchEmail(e.target.value); setFoundUser(null); }}
                placeholder="user@forgecircle.com"
                aria-label="Email address"
                className="v3-form-input"
              />
            </div>
            <div className="w-full md:w-56">
              <label className="v3-form-label">Platform Role</label>
              <select
                value={selectedRole}
                onChange={(e) => setSelectedRole(e.target.value)}
                aria-label="Platform role"
                className="v3-form-select"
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
                className="v3-btn v3-btn-secondary"
              >
                Find
              </button>
              <button
                type="button"
                onClick={handleAssignPlatformRole}
                disabled={processing || !foundUser || !canManagePlatformUsers}
                aria-label="Assign role"
                className="v3-btn v3-btn-primary"
              >
                Assign Role
              </button>
            </div>
          </div>
          {foundUser && (
            <div className="mt-4 rounded-lg bg-slate-50 p-3 text-sm border border-slate-200">
              <span className="font-semibold text-slate-900">
                {foundUser.first_name || ''} {foundUser.last_name || ''}
              </span>
              <span className="text-slate-800 ml-2">{foundUser.email}</span>
              <span className="ml-2 rounded-full bg-slate-100 px-2 py-0.5 text-xs text-slate-800 border border-slate-200">
                {foundUser.role}
              </span>
            </div>
          )}
          {!canManagePlatformUsers && (
            <p className="mt-2 text-xs text-slate-800">Only super admins can assign platform roles.</p>
          )}
        </div>

        <div className="v3-card bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
            <UserPlusIcon className="w-5 h-5 text-slate-800" />
            Assign Institution Membership
          </h2>
          <form onSubmit={handleAddToTenant} className="grid grid-cols-1 md:grid-cols-4 gap-4 items-end">
            <div>
              <label className="v3-form-label">Platform User</label>
              <select
                value={addMember.userId}
                onChange={(e) => setAddMember({ ...addMember, userId: e.target.value })}
                required
                aria-label="Platform user"
                className="v3-form-select"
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
              <label className="v3-form-label">Institution</label>
              <select
                value={addMember.tenantId}
                onChange={(e) => setAddMember({ ...addMember, tenantId: e.target.value })}
                required
                aria-label="Institution"
                className="v3-form-select"
              >
                <option value="">Select institution</option>
                {tenants.map((t) => (
                  <option key={t.id} value={t.id}>{t.display_name}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="v3-form-label">Institute Role</label>
              <select
                value={addMember.role}
                onChange={(e) => setAddMember({ ...addMember, role: e.target.value })}
                aria-label="Institute role"
                className="v3-form-select"
              >
                {TENANT_ROLE_OPTIONS.map((r) => (
                  <option key={r.value} value={r.value}>{r.label}</option>
                ))}
              </select>
            </div>
            <button type="submit" disabled={processing} className="v3-btn v3-btn-primary">
              Add to Tenant
            </button>
          </form>
        </div>

        <div className="v3-card bg-white rounded-xl border border-slate-200 p-6 shadow-sm">
          <h2 className="text-lg font-semibold text-slate-900 mb-4">Platform Users</h2>
          {loading ? (
            <div className="space-y-4">
              {[1, 2, 3].map((i) => (
                <div key={i} className="py-4 border-b border-slate-100 animate-pulse">
                  <div className="h-4 bg-slate-200 rounded w-48 mb-2" />
                  <div className="h-3 bg-slate-200 rounded w-64 mb-2" />
                  <div className="flex gap-2">
                    <div className="h-6 bg-slate-200 rounded w-20" />
                    <div className="h-6 bg-slate-200 rounded w-20" />
                  </div>
                </div>
              ))}
            </div>
          ) : users.length === 0 ? (
            <p className="text-slate-800">No platform users found.</p>
          ) : (
            <div className="divide-y divide-slate-100">
              {users.map((u) => (
                <div key={u.id} className="py-4">
                  <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-2">
                    <div>
                      <div className="text-sm font-semibold text-slate-900">
                        {(u.first_name || u.last_name) ? `${u.first_name || ''} ${u.last_name || ''}`.trim() : 'Unnamed'}
                      </div>
                      <div className="text-xs text-slate-800">{u.email}</div>
                      <div className="mt-1 flex gap-2">
                        <span className={`rounded-full px-2 py-0.5 text-xs border ${PLATFORM_ADMIN_ROLES.has(u.role) ? 'bg-slate-100 text-slate-800 border-slate-200' : 'bg-slate-100 text-slate-800 border-slate-200'}`}>
                          {ROLE_LABELS[u.role] || u.role}
                        </span>
                        <span className={`rounded-full px-2 py-0.5 text-xs ${u.is_active ? 'bg-slate-100 text-slate-800 border border-slate-200' : 'bg-slate-200 text-slate-900 border border-slate-200'}`}>
                          {u.is_active ? 'active' : 'inactive'}
                        </span>
                      </div>
                    </div>
                  </div>
                  <div className="mt-2">
                    <div className="text-xs font-semibold text-slate-900">Institution memberships</div>
                    {membershipsForUser(u.id).length === 0 ? (
                      <div>
                        <p className="text-xs text-slate-800">No institution memberships.</p>
                        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                          Assign this user to an institution to grant tenant access.
                        </div>
                      </div>
                    ) : (
                      <ul className="mt-1 space-y-1">
                        {membershipsForUser(u.id).map((m) => (
                          <li key={m.id} className="flex items-center justify-between text-sm">
                            <span className="text-slate-800">
                              {m.tenants?.display_name || m.tenant_id} — <span className="text-slate-800">{m.role}</span>
                            </span>
                            <button
                              type="button"
                              onClick={() => handleRemoveFromTenant(m.tenant_id, u.id, m.tenants?.display_name || 'tenant')}
                              disabled={processing}
                              aria-label="Remove user from tenant"
                              className="text-xs text-slate-800 hover:text-slate-900 disabled:opacity-50 inline-flex items-center gap-1"
                            >
                              <TrashIcon className="w-3 h-3" />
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
    </div>
  );
}

PlatformUsersPage.propTypes = {};
