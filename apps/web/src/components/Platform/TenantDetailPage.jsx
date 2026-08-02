import React, { useEffect, useState, useCallback } from 'react';
import PropTypes from 'prop-types';
import { useParams, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { ConfirmationDialog } from '../shared';
import {
  BuildingOffice2Icon,
  ArrowLeftIcon,
  UsersIcon,
  KeyIcon,
  BoltIcon,
  ClockIcon,
  FlagIcon,
  UserPlusIcon,
  ArrowPathIcon,
  PauseIcon,
  TrashIcon,
  BeakerIcon,
  CheckCircleIcon,
} from '@heroicons/react/24/outline';

const TABS = [
  { key: 'overview', label: 'Overview', icon: BuildingOffice2Icon },
  { key: 'package', label: 'Package', icon: KeyIcon },
  { key: 'members', label: 'Members', icon: UsersIcon },
  { key: 'feature-flags', label: 'Feature Flags', icon: FlagIcon },
  { key: 'activity', label: 'Activity', icon: ClockIcon },
];

function formatDate(iso) {
  if (!iso) return '—';
  return new Date(iso).toLocaleString();
}

function StatusBadge({ status }) {
  return (
    <span className={`inline-flex px-2 py-1 rounded-full text-xs font-medium ${status === 'active' ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-600'}`}>
      {status}
    </span>
  );
}

export default function TenantDetailPage() {
  const { id } = useParams();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [tab, setTab] = useState('overview');

  // VULN-022: Owner Transfer modal state
  const [transferModalOpen, setTransferModalOpen] = useState(false);
  const [transferSelectedMember, setTransferSelectedMember] = useState(null);
  const [transferConfirmOpen, setTransferConfirmOpen] = useState(false);
  const [transferLoading, setTransferLoading] = useState(false);

  // VULN-023: Tenant status change confirmation state
  const [statusConfirm, setStatusConfirm] = useState(null); // { action, label, rpc, params }
  const [statusLoading, setStatusLoading] = useState(false);

  const fetch = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      // Validate UUID format before making the RPC call
      const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
      if (!uuidRegex.test(id || '')) {
        setError({ message: 'Invalid tenant ID format.' });
        setLoading(false);
        return;
      }
      const { data: detail, error: rpcError } = await supabase.schema('public').rpc('get_tenant_detail', { p_tenant_id: id });
      if (rpcError) throw rpcError;
      setData(detail);
    } catch (err) {
      logger.error('TenantDetailPage fetch failed', err);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.');
        window.location.href = '/login';
        return;
      }
      setError(err);
      toast.error('Failed to load tenant details.');
    } finally {
      setLoading(false);
    }
  }, [id]);

  useEffect(() => {
    fetch();
  }, [fetch]);

  // ─── VULN-022: Owner Transfer handlers ───────────────────────────
  const handleOpenTransferModal = () => {
    setTransferSelectedMember(null);
    setTransferModalOpen(true);
  };

  const handleTransferSelectMember = (memberId) => {
    setTransferSelectedMember(memberId);
  };

  const handleTransferConfirm = () => {
    setTransferModalOpen(false);
    setTransferConfirmOpen(true);
  };

  const handleTransferOwnership = async () => {
    if (!transferSelectedMember) {
      toast.error('Please select a member to transfer ownership to.');
      return;
    }
    setTransferLoading(true);
    try {
      const { error: rpcError } = await supabase
        .schema('public')
        .rpc('transfer_tenant_ownership', {
          p_tenant_id: id,
          p_new_owner_id: transferSelectedMember,
        });
      if (rpcError) throw rpcError;
      toast.success('Ownership transferred successfully.');
      setTransferConfirmOpen(false);
      fetch();
    } catch (err) {
      logger.error('Transfer ownership failed', err);
      toast.error('Failed to transfer ownership.');
    } finally {
      setTransferLoading(false);
    }
  };

  // ─── VULN-023: Tenant status change handlers ─────────────────────
  const statusActions = [
    { action: 'activate', label: 'Activate', testId: 'tenant-status-activate', icon: CheckCircleIcon, variant: 'info' },
    { action: 'suspend', label: 'Suspend', testId: 'tenant-status-suspend', icon: PauseIcon, variant: 'warning' },
    { action: 'terminate', label: 'Terminate', testId: 'tenant-status-terminate', icon: TrashIcon, variant: 'danger' },
    { action: 'reactivate', label: 'Reactivate', testId: 'tenant-status-reactivate', icon: ArrowPathIcon, variant: 'info' },
    { action: 'sandbox', label: 'Sandbox', testId: 'tenant-status-sandbox', icon: BeakerIcon, variant: 'warning' },
  ];

  const handleStatusChangeClick = (action) => {
    const actionConfig = statusActions.find((a) => a.action === action);
    setStatusConfirm({
      action,
      label: actionConfig.label,
      testId: actionConfig.testId,
      variant: actionConfig.variant,
    });
  };

  const handleConfirmStatusChange = async () => {
    if (!statusConfirm) return;
    const { action } = statusConfirm;
    setStatusLoading(true);
    try {
      let rpcError;
      if (action === 'activate' || action === 'suspend') {
        // Use bulk_update_tenant_status with a single-element array
        const { error } = await supabase.rpc('bulk_update_tenant_status', {
          p_tenant_ids: [id],
          p_action: action,
        });
        rpcError = error;
      } else if (action === 'reactivate') {
        const { error } = await supabase.rpc('reactivate_tenant', { p_tenant_id: id });
        rpcError = error;
      } else if (action === 'terminate') {
        const { error } = await supabase.rpc('terminate_tenant', { p_tenant_id: id });
        rpcError = error;
      } else if (action === 'sandbox') {
        const { error } = await supabase.rpc('sandbox_tenant', { p_tenant_id: id });
        rpcError = error;
      }
      if (rpcError) throw rpcError;
      toast.success(`Tenant ${action}d successfully.`);
      setStatusConfirm(null);
      fetch();
    } catch (err) {
      logger.error(`Tenant status change (${action}) failed`, err);
      toast.error(`Failed to ${action} tenant.`);
    } finally {
      setStatusLoading(false);
    }
  };

  const tenant = data?.tenant || {};
  const base = data?.entitlements?.find((e) => e.package_type === 'base' && e.status === 'active');
  const addons = data?.entitlements?.filter((e) => e.is_addon && e.status === 'active') || [];

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-4xl mx-auto">
        <nav className="flex items-center gap-2 text-sm text-slate-500 mb-4" aria-label="Breadcrumb">
          <Link to="/platform/tenants" className="text-slate-500 hover:text-slate-700" aria-label="Back to tenants">
            <ArrowLeftIcon className="w-5 h-5 inline mr-2" />
          </Link>
          <Link to="/platform" className="hover:text-slate-700">Platform</Link>
          <span>/</span>
          <Link to="/platform/tenants" className="hover:text-slate-700">Tenants</Link>
          <span>/</span>
          <span className="text-slate-900 font-medium">{tenant?.name || 'Tenant'}</span>
        </nav>
        <div className="mb-6 flex items-center gap-3">
          <h1 className="text-2xl font-semibold text-slate-900">{loading ? 'Loading...' : tenant.name}</h1>
          {!loading && <StatusBadge status={tenant.status} />}
        </div>

        {loading && (
          <div className="space-y-3 animate-pulse">
            <div className="h-4 bg-slate-200 rounded w-1/2" />
            <div className="h-4 bg-slate-200 rounded w-3/4" />
            <div className="h-20 bg-slate-200 rounded" />
          </div>
        )}

        {!loading && error && (
          <div className="rounded-xl border border-red-200 bg-red-50 p-6 text-center text-sm text-red-700">
            <p className="font-medium mb-2">Could not load tenant details.</p>
            <p className="mb-4">{error.message || 'Please try again.'}</p>
            <Link to="/platform/tenants" className="text-blue-600 hover:underline">Back to tenants</Link>
          </div>
        )}

        {!loading && data && (
        <div className="bg-white rounded-xl border border-slate-200 shadow-sm mb-6">
          <div className="flex border-b border-slate-200 overflow-x-auto">
            {TABS.map((t) => {
              const Icon = t.icon;
              const active = tab === t.key;
              return (
                <button
                  key={t.key}
                  onClick={() => setTab(t.key)}
                  className={`flex items-center gap-2 px-5 py-3 text-sm font-medium whitespace-nowrap border-b-2 ${active ? 'border-blue-600 text-blue-600' : 'border-transparent text-slate-600 hover:text-slate-900'}`}
                >
                  <Icon className="w-4 h-4" /> {t.label}
                </button>
              );
            })}
          </div>

          <div className="p-6">
            {loading ? (
              <div className="space-y-3 animate-pulse">
                <div className="h-4 bg-slate-200 rounded w-1/2" />
                <div className="h-4 bg-slate-200 rounded w-3/4" />
                <div className="h-20 bg-slate-200 rounded" />
              </div>
            ) : tab === 'overview' ? (
              <div className="grid grid-cols-1 md:grid-cols-2 gap-6 text-sm">
                <div>
                  <h3 className="font-semibold text-slate-900 mb-2">Basic Info</h3>
                  <dl className="space-y-2">
                    <div className="flex justify-between"><dt className="text-slate-500">Slug</dt><dd className="font-medium text-slate-900">{tenant.slug}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-500">Domain</dt><dd className="font-medium text-slate-900">{tenant.domain || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-500">Discipline</dt><dd className="font-medium text-slate-900">{tenant.discipline || tenant.settings?.discipline || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-500">Plan</dt><dd className="font-medium text-slate-900">{base?.display_name || tenant.plan || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-500">Created</dt><dd className="font-medium text-slate-900">{formatDate(tenant.created_at)}</dd></div>
                  </dl>
                </div>
                <div>
                  <h3 className="font-semibold text-slate-900 mb-2">Snapshot</h3>
                  <div className="grid grid-cols-2 gap-4">
                    <div className="rounded-lg bg-slate-50 p-4 border border-slate-100 text-center">
                      <div className="text-2xl font-semibold text-slate-900">{(data?.members || []).length}</div>
                      <div className="text-xs text-slate-500 uppercase tracking-wide mt-1">Members</div>
                    </div>
                    <div className="rounded-lg bg-slate-50 p-4 border border-slate-100 text-center">
                      <div className="text-2xl font-semibold text-slate-900">{addons.length}</div>
                      <div className="text-xs text-slate-500 uppercase tracking-wide mt-1">Add-ons</div>
                    </div>
                  </div>
                  {/* VULN-023: Individual tenant status change buttons */}
                  <div className="mt-4">
                    <h4 className="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">Status Actions</h4>
                    <div className="flex flex-wrap gap-2">
                      {statusActions.map((a) => {
                        const Icon = a.icon;
                        return (
                          <button
                            key={a.action}
                            data-testid={a.testId}
                            onClick={() => handleStatusChangeClick(a.action)}
                            disabled={loading}
                            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium border border-slate-200 text-slate-700 bg-white hover:bg-slate-50 disabled:opacity-50"
                          >
                            <Icon className="w-4 h-4" />
                            {a.label}
                          </button>
                        );
                      })}
                    </div>
                  </div>
                </div>
              </div>
            ) : tab === 'package' ? (
              <div className="space-y-4">
                <div className="rounded-lg border border-slate-200 p-4">
                  <div className="text-sm text-slate-500">Base package</div>
                  <div className="text-lg font-semibold text-slate-900">{base?.display_name || '—'}</div>
                  <div className="text-sm text-slate-500 mt-1">{base?.billing_cycle ? `${base.billing_cycle} · ends ${formatDate(base.current_period_end)}` : ''}</div>
                </div>
                {addons.length > 0 ? (
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    {addons.map((a) => (
                      <div key={a.id} className="rounded-lg border border-slate-200 p-4">
                        <div className="font-medium text-slate-900">{a.display_name}</div>
                        <div className="text-sm text-slate-500">{a.billing_cycle} · {formatDate(a.current_period_end)}</div>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-sm text-slate-500">No active add-ons.</p>
                )}
              </div>
            ) : tab === 'members' ? (
              <div className="overflow-x-auto">
                {/* VULN-022: Transfer Ownership button */}
                <div className="mb-4 flex justify-end">
                  <button
                    data-testid="transfer-ownership-button"
                    onClick={handleOpenTransferModal}
                    disabled={loading || (data?.members || []).length === 0}
                    className="inline-flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium bg-blue-600 text-white hover:bg-blue-700 disabled:opacity-50"
                  >
                    <UserPlusIcon className="w-4 h-4" />
                    Transfer Ownership
                  </button>
                </div>
                <table className="min-w-full w-full text-sm text-left">
                  <caption className="sr-only">Tenant details</caption>
                  <thead>
                    <tr className="border-b border-slate-100 text-slate-500">
                      <th className="pb-2 font-medium">Name</th>
                      <th className="pb-2 font-medium">Email</th>
                      <th className="pb-2 font-medium">Role</th>
                      <th className="pb-2 font-medium">Joined</th>
                    </tr>
                  </thead>
                  <tbody>
                    {(data?.members || []).map((m) => (
                      <tr key={m.id} className="border-b border-slate-50 last:border-0">
                        <td className="py-3 font-medium text-slate-900">{m.full_name || '—'}</td>
                        <td className="py-3 text-slate-500">{m.email || '—'}</td>
                        <td className="py-3 capitalize">{m.tenant_role}</td>
                        <td className="py-3 text-slate-500">{formatDate(m.created_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : tab === 'feature-flags' ? (
              <TenantFeatureFlags tenantId={id} />
            ) : (
              <div className="space-y-3">
                {(data?.activity || []).length === 0 ? (
                  <div className="text-center py-12">
                    <p className="text-slate-500 mb-2">No recent activity.</p>
                    <p className="text-sm text-slate-400">Activity will appear here as the tenant uses the platform.</p>
                  </div>
                ) : (
                  <ul className="space-y-3 text-sm">
                    {data.activity.map((a) => (
                      <li key={a.id} className="flex items-start gap-3">
                        <BoltIcon className="w-4 h-4 text-slate-400 mt-0.5" />
                        <div>
                          <div className="text-slate-900"><span className="font-medium">{a.action}</span> {a.entity_type && <span className="text-slate-500">· {a.entity_type}</span>}</div>
                          <div className="text-slate-500">{formatDate(a.created_at)} {a.actor_name && `· by ${a.actor_name}`}</div>
                        </div>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
            )}
          </div>
        </div>
        )}

        {!loading && !data && !error && (
          <div className="rounded-xl border border-slate-200 bg-white p-6 text-center text-sm text-slate-500">
            <p className="font-medium text-slate-900 mb-1">Tenant not found.</p>
            <Link to="/platform/tenants" className="text-blue-600 hover:underline">Back to tenants</Link>
          </div>
        )}
      </div>

      {/* ─── VULN-022: Transfer Ownership Modal ─────────────────────── */}
      {transferModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30" data-testid="transfer-ownership-modal">
          <div className="bg-white rounded-xl shadow-xl max-w-lg w-full mx-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-semibold text-slate-900">Transfer Ownership</h2>
              <button
                onClick={() => setTransferModalOpen(false)}
                className="text-slate-400 hover:text-slate-600"
                aria-label="Close"
              >
                <ArrowLeftIcon className="w-5 h-5 rotate-45" />
              </button>
            </div>
            <p className="text-sm text-slate-500 mb-4">
              Select a tenant member to become the new owner. The current owner will be demoted to admin.
            </p>
            <div className="space-y-2 max-h-64 overflow-y-auto">
              {(data?.members || []).map((m) => (
                <label
                  key={m.id}
                  htmlFor={`transfer-owner-${m.id}`}
                  className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${
                    transferSelectedMember === m.id
                      ? 'border-blue-500 bg-blue-50'
                      : 'border-slate-200 hover:bg-slate-50'
                  }`}
                >
                  <input
                    id={`transfer-owner-${m.id}`}
                    type="radio"
                    name="transfer-owner"
                    value={m.id}
                    checked={transferSelectedMember === m.id}
                    onChange={() => handleTransferSelectMember(m.id)}
                    className="w-4 h-4 text-blue-600"
                  />
                  <div className="flex-1">
                    <div className="text-sm font-medium text-slate-900">{m.full_name || '—'}</div>
                    <div className="text-xs text-slate-500">{m.email || '—'} · {m.tenant_role}</div>
                  </div>
                </label>
              ))}
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button
                onClick={() => setTransferModalOpen(false)}
                className="px-4 py-2 rounded-lg text-sm font-medium text-slate-600 hover:bg-slate-100"
              >
                Cancel
              </button>
              <button
                onClick={handleTransferConfirm}
                disabled={!transferSelectedMember}
                className="px-4 py-2 rounded-lg text-sm font-medium bg-blue-600 text-white hover:bg-blue-700 disabled:opacity-50"
              >
                Continue
              </button>
            </div>
          </div>
        </div>
      )}

      {/* VULN-022: Transfer Ownership Confirmation */}
      <ConfirmationDialog
        isOpen={transferConfirmOpen}
        onClose={() => setTransferConfirmOpen(false)}
        onConfirm={handleTransferOwnership}
        title="Confirm Ownership Transfer"
        description={`Transfer ownership to ${(() => {
          const m = (data?.members || []).find((mem) => mem.id === transferSelectedMember);
          return m ? (m.full_name || m.email || 'selected member') : 'selected member';
        })()}? This action will demote the current owner to admin.`}
        confirmText="Transfer Ownership"
        variant="warning"
        loading={transferLoading}
      />

      {/* ─── VULN-023: Status Change Confirmation ──────────────────── */}
      <ConfirmationDialog
        isOpen={!!statusConfirm}
        onClose={() => setStatusConfirm(null)}
        onConfirm={handleConfirmStatusChange}
        title={`Confirm ${statusConfirm?.label || 'Status Change'}`}
        description={`Are you sure you want to ${statusConfirm?.label?.toLowerCase() || 'change the status of'} this tenant (${tenant.name || id})?`}
        confirmText={statusConfirm?.label || 'Confirm'}
        variant={statusConfirm?.variant || 'warning'}
        loading={statusLoading}
      />
    </div>
  );
}

// ─── Per-tenant Feature Flags (CIRCLE-1051) ───────────────────────
function TenantFeatureFlags({ tenantId }) {
  const [flags, setFlags] = useState([]);
  const [globalFlags, setGlobalFlags] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      const [tenantRes, globalRes] = await Promise.all([
        supabase.from('tenant_feature_flags').select('*').eq('tenant_id', tenantId),
        supabase.from('feature_flags').select('*'),
      ]);
      if (tenantRes.error) throw tenantRes.error;
      if (globalRes.error) throw globalRes.error;
      setFlags(tenantRes.data || []);
      setGlobalFlags(globalRes.data || []);
    } catch (err) {
      logger.error('TenantFeatureFlags fetch failed', err);
      toast.error('Failed to load feature flags.');
    } finally {
      setLoading(false);
    }
  }, [tenantId]);

  useEffect(() => { fetch(); }, [fetch]);

  const toggleFlag = async (flagKey, currentEnabled) => {
    const toastId = toast.loading('Updating feature flag...');

    // Optimistic update
    setFlags((prev) => {
      const existing = prev.find((f) => f.flag_key === flagKey);
      if (existing) {
        return prev.map((f) => (f.flag_key === flagKey ? { ...f, enabled: !currentEnabled } : f));
      }
      return [...prev, { tenant_id: tenantId, flag_key: flagKey, enabled: true, overrides_global: true }];
    });

    try {
      const existing = flags.find((f) => f.flag_key === flagKey);
      if (existing) {
        const { error } = await supabase
          .from('tenant_feature_flags')
          .update({ enabled: !currentEnabled, updated_at: new Date().toISOString() })
          .eq('id', existing.id);
        if (error) throw error;
      } else {
        const { error } = await supabase
          .from('tenant_feature_flags')
          .insert({
            tenant_id: tenantId,
            flag_key: flagKey,
            enabled: true,
            overrides_global: true,
          });
        if (error) throw error;
      }
      toast.dismiss(toastId);
      toast.success(`Flag "${flagKey}" ${currentEnabled ? 'disabled' : 'enabled'}.`);
      fetch();
    } catch (err) {
      logger.error('Toggle flag failed', err);
      toast.dismiss(toastId);
      toast.error('Failed to toggle flag.');
      fetch();
    }
  };

  if (loading) return <div className="text-sm text-slate-500">Loading feature flags…</div>;

  const tenantFlagMap = new Map(flags.map((f) => [f.flag_key, f]));

  return (
    <div className="space-y-3">
      <p className="text-sm text-slate-500 mb-3">
        Override global feature flags for this tenant. Enabled flags take precedence over global settings.
      </p>
      {globalFlags.length === 0 ? (
        <p className="text-sm text-slate-500">No global feature flags configured.</p>
      ) : (
        <div className="divide-y divide-slate-100">
          {globalFlags.map((gf) => {
            const tf = tenantFlagMap.get(gf.key);
            const isEnabled = tf ? tf.enabled : gf.enabled;
            const isOverride = tf?.overrides_global || false;
            return (
              <div key={gf.key} className="flex items-center justify-between py-3">
                <div>
                  <div className="text-sm font-medium text-slate-700 font-mono">{gf.key}</div>
                  <div className="text-xs text-slate-400">
                    Global: {gf.enabled ? 'On' : 'Off'}
                    {isOverride && ' · Tenant override'}
                  </div>
                </div>
                <button
                  type="button"
                  role="switch"
                  aria-checked={isEnabled}
                  onClick={() => toggleFlag(gf.key, isEnabled)}
                  className={`relative inline-flex h-6 w-11 flex-shrink-0 cursor-pointer rounded-full border-2 border-transparent transition-colors ${
                    isEnabled ? 'bg-green-500' : 'bg-gray-300'
                  }`}
                >
                  <span
                    aria-hidden="true"
                    className={`pointer-events-none inline-block h-5 w-5 transform rounded-full bg-white shadow ring-0 transition ${
                      isEnabled ? 'translate-x-5' : 'translate-x-0'
                    }`}
                  />
                </button>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

StatusBadge.propTypes = {
  status: PropTypes.string,
};

TenantFeatureFlags.propTypes = {
  tenantId: PropTypes.string,
  flags: PropTypes.array,
  onToggle: PropTypes.func,
};

TenantDetailPage.propTypes = {};
