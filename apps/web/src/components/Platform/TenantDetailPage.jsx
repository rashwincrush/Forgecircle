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
  ChartBarIcon,
  Squares2X2Icon,
} from '@heroicons/react/24/outline';
import Tenant360 from './Tenant360';

const TABS = [
  { key: 'overview', label: 'Overview', icon: BuildingOffice2Icon },
  { key: '360', label: '360 View', icon: Squares2X2Icon },
  { key: 'package', label: 'Package', icon: KeyIcon },
  { key: 'seats', label: 'Seats', icon: ChartBarIcon },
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
    <span className={`inline-flex px-2 py-1 rounded-full text-xs font-medium ${status === 'active' ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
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

  // Package Change modal state
  const [packageModalOpen, setPackageModalOpen] = useState(false);
  const [availablePackages, setAvailablePackages] = useState([]);
  const [availableAddons, setAvailableAddons] = useState([]);
  const [selectedPackage, setSelectedPackage] = useState('');
  const [selectedAddons, setSelectedAddons] = useState([]);
  const [selectedBillingCycle, setSelectedBillingCycle] = useState('monthly');
  const [packageChangeLoading, setPackageChangeLoading] = useState(false);
  const [packageConfirmOpen, setPackageConfirmOpen] = useState(false);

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
          p_new_owner_user_id: transferSelectedMember,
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

  // ─── Package Change handlers ─────────────────────────────────────
  const handleOpenPackageModal = async () => {
    setPackageModalOpen(true);
    try {
      const { data: pkgs, error: pkgError } = await supabase
        .from('packages')
        .select('*')
        .eq('is_active', true)
        .order('tier_order');
      if (pkgError) throw pkgError;
      const basePkgs = (pkgs || []).filter((p) => p.package_type === 'base');
      const addonPkgs = (pkgs || []).filter((p) => p.package_type === 'addon');
      setAvailablePackages(basePkgs);
      setAvailableAddons(addonPkgs);
      // Pre-select current package
      setSelectedPackage(base?.package_key || '');
      setSelectedAddons(addons.map((a) => a.package_key));
      setSelectedBillingCycle(base?.billing_cycle || 'monthly');
    } catch (err) {
      logger.error('Failed to load packages', err);
      toast.error('Failed to load available packages.');
    }
  };

  const handleToggleAddon = (key) => {
    setSelectedAddons((prev) =>
      prev.includes(key) ? prev.filter((k) => k !== key) : [...prev, key]
    );
  };

  const handlePackageConfirm = () => {
    setPackageModalOpen(false);
    setPackageConfirmOpen(true);
  };

  const handleChangePackage = async () => {
    if (!selectedPackage) {
      toast.error('Please select a package.');
      return;
    }
    setPackageChangeLoading(true);
    try {
      const { error: rpcError } = await supabase.rpc('change_tenant_package', {
        p_tenant_id: id,
        p_new_package_key: selectedPackage,
        p_addon_keys: selectedAddons,
        p_billing_cycle: selectedBillingCycle,
        p_force: false,
      });
      if (rpcError) throw rpcError;
      toast.success('Package changed successfully.');
      setPackageConfirmOpen(false);
      fetch();
    } catch (err) {
      logger.error('Package change failed', err);
      toast.error(err.message || 'Failed to change package.');
    } finally {
      setPackageChangeLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-slate-50 p-6 md:p-8">
      <div className="max-w-4xl mx-auto">
        <nav className="flex items-center gap-2 text-sm text-slate-800 mb-4" aria-label="Breadcrumb">
          <Link to="/platform/tenants" className="text-slate-800 hover:text-slate-800" aria-label="Back to tenants">
            <ArrowLeftIcon className="w-5 h-5 inline mr-2" />
          </Link>
          <Link to="/platform" className="hover:text-slate-800">Platform</Link>
          <span>/</span>
          <Link to="/platform/tenants" className="hover:text-slate-800">Institutions</Link>
          <span>/</span>
          <span className="text-slate-900 font-medium">{tenant?.name || 'Institution'}</span>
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
          <div className="rounded-xl border border-slate-200 bg-slate-100 p-6 text-center text-sm text-slate-800">
            <p className="font-medium mb-2">Could not load tenant details.</p>
            <p className="mb-4">{error.message || 'Please try again.'}</p>
            <Link to="/platform/tenants" className="text-slate-800 hover:underline">Back to tenants</Link>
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
                  className={`flex items-center gap-2 px-5 py-3 text-sm font-medium whitespace-nowrap border-b-2 ${active ? 'border-slate-800 text-slate-900' : 'border-transparent text-slate-800 hover:text-slate-900'}`}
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
                    <div className="flex justify-between"><dt className="text-slate-800">Slug</dt><dd className="font-medium text-slate-900">{tenant.slug}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-800">Domain</dt><dd className="font-medium text-slate-900">{tenant.domain || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-800">Discipline</dt><dd className="font-medium text-slate-900">{tenant.discipline || tenant.settings?.discipline || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-800">Plan</dt><dd className="font-medium text-slate-900">{base?.display_name || tenant.plan || '—'}</dd></div>
                    <div className="flex justify-between"><dt className="text-slate-800">Created</dt><dd className="font-medium text-slate-900">{formatDate(tenant.created_at)}</dd></div>
                  </dl>
                </div>
                <div>
                  <h3 className="font-semibold text-slate-900 mb-2">Snapshot</h3>
                  <div className="grid grid-cols-2 gap-4">
                    <div className="rounded-lg bg-slate-50 p-4 border border-slate-100 text-center">
                      <div className="text-2xl font-semibold text-slate-900">{(data?.members || []).length}</div>
                      <div className="text-xs text-slate-800 uppercase tracking-wide mt-1">Members</div>
                    </div>
                    <div className="rounded-lg bg-slate-50 p-4 border border-slate-100 text-center">
                      <div className="text-2xl font-semibold text-slate-900">{addons.length}</div>
                      <div className="text-xs text-slate-800 uppercase tracking-wide mt-1">Add-ons</div>
                    </div>
                  </div>
                  {/* VULN-023: Individual tenant status change buttons */}
                  <div className="mt-4">
                    <h4 className="text-xs font-semibold text-slate-800 uppercase tracking-wide mb-2">Status Actions</h4>
                    <div className="flex flex-wrap gap-2">
                      {statusActions.map((a) => {
                        const Icon = a.icon;
                        return (
                          <button
                            key={a.action}
                            data-testid={a.testId}
                            onClick={() => handleStatusChangeClick(a.action)}
                            disabled={loading}
                            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium border border-slate-200 text-slate-800 bg-white hover:bg-slate-50 disabled:opacity-50"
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
            ) : tab === '360' ? (
              <Tenant360 tenantId={id} />
            ) : tab === 'package' ? (
              <div className="space-y-4">
                <div className="flex justify-between items-start">
                  <div className="rounded-lg border border-slate-200 p-4 flex-1">
                    <div className="text-sm text-slate-800">Base package</div>
                    <div className="text-lg font-semibold text-slate-900">{base?.display_name || '—'}</div>
                    <div className="text-sm text-slate-800 mt-1">{base?.billing_cycle ? `${base.billing_cycle} · ends ${formatDate(base.current_period_end)}` : ''}</div>
                  </div>
                  <button
                    data-testid="change-package-button"
                    onClick={handleOpenPackageModal}
                    disabled={loading}
                    className="inline-flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50 ml-4"
                  >
                    <KeyIcon className="w-4 h-4" />
                    Change Package
                  </button>
                </div>
                {addons.length > 0 ? (
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    {addons.map((a) => (
                      <div key={a.id} className="rounded-lg border border-slate-200 p-4">
                        <div className="font-medium text-slate-900">{a.display_name}</div>
                        <div className="text-sm text-slate-800">{a.billing_cycle} · {formatDate(a.current_period_end)}</div>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-sm text-slate-800">No active add-ons.</p>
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
                    className="inline-flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
                  >
                    <UserPlusIcon className="w-4 h-4" />
                    Transfer Ownership
                  </button>
                </div>
                <table className="min-w-full w-full text-sm text-left">
                  <caption className="sr-only">Institution details</caption>
                  <thead>
                    <tr className="border-b border-slate-100 text-slate-800">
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
                        <td className="py-3 text-slate-800">{m.email || '—'}</td>
                        <td className="py-3 capitalize">{m.tenant_role}</td>
                        <td className="py-3 text-slate-800">{formatDate(m.created_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : tab === 'seats' ? (
              <TenantSeatPools tenantId={id} />
            ) : tab === 'feature-flags' ? (
              <TenantFeatureFlags tenantId={id} />
            ) : (
              <div className="space-y-3">
                {(data?.activity || []).length === 0 ? (
                  <div className="text-center py-12">
                    <p className="text-slate-800 mb-2">No recent activity.</p>
                    <p className="text-sm text-slate-400">Activity will appear here as the tenant uses the platform.</p>
                  </div>
                ) : (
                  <ul className="space-y-3 text-sm">
                    {data.activity.map((a) => (
                      <li key={a.id} className="flex items-start gap-3">
                        <BoltIcon className="w-4 h-4 text-slate-400 mt-0.5" />
                        <div>
                          <div className="text-slate-900"><span className="font-medium">{a.action}</span> {a.entity_type && <span className="text-slate-800">· {a.entity_type}</span>}</div>
                          <div className="text-slate-800">{formatDate(a.created_at)} {a.actor_name && `· by ${a.actor_name}`}</div>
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
          <div className="rounded-xl border border-slate-200 bg-white p-6 text-center text-sm text-slate-800">
            <p className="font-medium text-slate-900 mb-1">Institution not found.</p>
            <Link to="/platform/tenants" className="text-slate-800 hover:underline">Back to institutions</Link>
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
                className="text-slate-400 hover:text-slate-800"
                aria-label="Close"
              >
                <ArrowLeftIcon className="w-5 h-5 rotate-45" />
              </button>
            </div>
            <p className="text-sm text-slate-800 mb-4">
              Select a tenant member to become the new owner. The current owner will be demoted to admin.
            </p>
            <div className="space-y-2 max-h-64 overflow-y-auto">
              {(data?.members || []).map((m) => (
                <label
                  key={m.id}
                  htmlFor={`transfer-owner-${m.id}`}
                  className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${
                    transferSelectedMember === m.id
                      ? 'border-slate-700 bg-slate-100'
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
                    className="w-4 h-4 text-slate-800"
                  />
                  <div className="flex-1">
                    <div className="text-sm font-medium text-slate-900">{m.full_name || '—'}</div>
                    <div className="text-xs text-slate-800">{m.email || '—'} · {m.tenant_role}</div>
                  </div>
                </label>
              ))}
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button
                onClick={() => setTransferModalOpen(false)}
                className="px-4 py-2 rounded-lg text-sm font-medium text-slate-800 hover:bg-slate-100"
              >
                Cancel
              </button>
              <button
                onClick={handleTransferConfirm}
                disabled={!transferSelectedMember}
                className="px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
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

      {/* ─── Package Change Modal ─────────────────────────────────── */}
      {packageModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30" data-testid="change-package-modal">
          <div className="bg-white rounded-xl shadow-xl max-w-2xl w-full mx-4 p-6 max-h-[90vh] overflow-y-auto">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-semibold text-slate-900">Change Package</h2>
              <button
                onClick={() => setPackageModalOpen(false)}
                className="text-slate-400 hover:text-slate-800"
                aria-label="Close"
              >
                <ArrowLeftIcon className="w-5 h-5 rotate-45" />
              </button>
            </div>

            {/* Base Package Selection */}
            <div className="mb-6">
              <h3 className="text-sm font-semibold text-slate-800 mb-3">Base Package</h3>
              <div className="space-y-2">
                {availablePackages.map((p) => (
                  <label
                    key={p.package_key}
                    htmlFor={`pkg-${p.package_key}`}
                    className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${
                      selectedPackage === p.package_key
                        ? 'border-slate-700 bg-slate-100'
                        : 'border-slate-200 hover:bg-slate-50'
                    }`}
                  >
                    <input
                      id={`pkg-${p.package_key}`}
                      type="radio"
                      name="base-package"
                      value={p.package_key}
                      checked={selectedPackage === p.package_key}
                      onChange={(e) => setSelectedPackage(e.target.value)}
                      className="w-4 h-4 text-slate-800"
                    />
                    <div className="flex-1">
                      <div className="text-sm font-medium text-slate-900">{p.display_name}</div>
                      <div className="text-xs text-slate-800">{p.description || ''}</div>
                    </div>
                    <div className="text-sm text-slate-800">
                      {selectedBillingCycle === 'annual'
                        ? `₹${(p.price_annual_cents / 100).toLocaleString()}/yr`
                        : `₹${(p.price_monthly_cents / 100).toLocaleString()}/mo`}
                    </div>
                  </label>
                ))}
              </div>
            </div>

            {/* Billing Cycle Toggle */}
            <div className="mb-6">
              <h3 className="text-sm font-semibold text-slate-800 mb-3">Billing Cycle</h3>
              <div className="flex gap-3">
                <label className={`flex items-center gap-2 px-4 py-2 rounded-lg border cursor-pointer transition ${
                  selectedBillingCycle === 'monthly' ? 'border-slate-700 bg-slate-100' : 'border-slate-200 hover:bg-slate-50'
                }`}>
                  <input
                    type="radio"
                    name="billing-cycle"
                    value="monthly"
                    checked={selectedBillingCycle === 'monthly'}
                    onChange={(e) => setSelectedBillingCycle(e.target.value)}
                    className="w-4 h-4 text-slate-800"
                  />
                  <span className="text-sm font-medium">Monthly</span>
                </label>
                <label className={`flex items-center gap-2 px-4 py-2 rounded-lg border cursor-pointer transition ${
                  selectedBillingCycle === 'annual' ? 'border-slate-700 bg-slate-100' : 'border-slate-200 hover:bg-slate-50'
                }`}>
                  <input
                    type="radio"
                    name="billing-cycle"
                    value="annual"
                    checked={selectedBillingCycle === 'annual'}
                    onChange={(e) => setSelectedBillingCycle(e.target.value)}
                    className="w-4 h-4 text-slate-800"
                  />
                  <span className="text-sm font-medium">Annual</span>
                </label>
              </div>
            </div>

            {/* Add-ons Selection */}
            {availableAddons.length > 0 && (
              <div className="mb-6">
                <h3 className="text-sm font-semibold text-slate-800 mb-3">Add-ons</h3>
                <div className="space-y-2">
                  {availableAddons.map((a) => (
                    <label
                      key={a.package_key}
                      htmlFor={`addon-${a.package_key}`}
                      className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${
                        selectedAddons.includes(a.package_key)
                          ? 'border-slate-700 bg-slate-100'
                          : 'border-slate-200 hover:bg-slate-50'
                      }`}
                    >
                      <input
                        id={`addon-${a.package_key}`}
                        type="checkbox"
                        checked={selectedAddons.includes(a.package_key)}
                        onChange={() => handleToggleAddon(a.package_key)}
                        className="w-4 h-4 text-slate-800 rounded"
                      />
                      <div className="flex-1">
                        <div className="text-sm font-medium text-slate-900">{a.display_name}</div>
                        <div className="text-xs text-slate-800">{a.description || ''}</div>
                      </div>
                      <div className="text-sm text-slate-800">
                        {selectedBillingCycle === 'annual'
                          ? `₹${(a.price_annual_cents / 100).toLocaleString()}/yr`
                          : `₹${(a.price_monthly_cents / 100).toLocaleString()}/mo`}
                      </div>
                    </label>
                  ))}
                </div>
              </div>
            )}

            <div className="flex justify-end gap-3 mt-6">
              <button
                onClick={() => setPackageModalOpen(false)}
                className="px-4 py-2 rounded-lg text-sm font-medium text-slate-800 hover:bg-slate-100"
              >
                Cancel
              </button>
              <button
                onClick={handlePackageConfirm}
                disabled={!selectedPackage}
                className="px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
              >
                Continue
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Package Change Confirmation */}
      <ConfirmationDialog
        isOpen={packageConfirmOpen}
        onClose={() => setPackageConfirmOpen(false)}
        onConfirm={handleChangePackage}
        title="Confirm Package Change"
        description={`Change package to "${availablePackages.find((p) => p.package_key === selectedPackage)?.display_name || selectedPackage}"${selectedAddons.length > 0 ? ` with ${selectedAddons.length} add-on(s)` : ''} (${selectedBillingCycle})? This will update the tenant's entitlements immediately.`}
        confirmText="Change Package"
        variant="warning"
        loading={packageChangeLoading}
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

  if (loading) return <div className="text-sm text-slate-800">Loading feature flags…</div>;

  const tenantFlagMap = new Map(flags.map((f) => [f.flag_key, f]));

  return (
    <div className="space-y-3">
      <p className="text-sm text-slate-800 mb-3">
        Override global feature flags for this tenant. Enabled flags take precedence over global settings.
      </p>
      {globalFlags.length === 0 ? (
        <div>
          <p className="text-sm text-slate-800">No global feature flags configured.</p>
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Create global feature flags in Platform Settings to enable tenant-level overrides here.
          </div>
        </div>
      ) : (
        <div className="divide-y divide-slate-100">
          {globalFlags.map((gf) => {
            const tf = tenantFlagMap.get(gf.key);
            const isEnabled = tf ? tf.enabled : gf.enabled;
            const isOverride = tf?.overrides_global || false;
            return (
              <div key={gf.key} className="flex items-center justify-between py-3">
                <div>
                  <div className="text-sm font-medium text-slate-800 font-mono">{gf.key}</div>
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
                    isEnabled ? 'bg-slate-600' : 'bg-slate-300'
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

// ─── Tenant Seat Pools ─────────────────────────────────────────────
function TenantSeatPools({ tenantId }) {
  const [pools, setPools] = useState([]);
  const [loading, setLoading] = useState(true);
  const [editingPool, setEditingPool] = useState(null);
  const [editForm, setEditForm] = useState({ seats_limit: 0, seats_reserved: 0, status: 'active' });
  const [saving, setSaving] = useState(false);

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('tenant_seat_pools')
        .select('*, packages(display_name)')
        .eq('tenant_id', tenantId)
        .order('created_at', { ascending: true });
      if (error) throw error;
      setPools(data || []);
    } catch (err) {
      logger.error('TenantSeatPools fetch failed', err);
      toast.error('Failed to load seat pools.');
    } finally {
      setLoading(false);
    }
  }, [tenantId]);

  useEffect(() => { fetch(); }, [fetch]);

  const handleRefresh = async () => {
    try {
      const { error } = await supabase.rpc('refresh_tenant_seat_pool', { p_tenant_id: tenantId });
      if (error) throw error;
      toast.success('Seat pool refreshed.');
      fetch();
    } catch (err) {
      logger.error('Seat pool refresh failed', err);
      toast.error('Failed to refresh seat pool.');
    }
  };

  const handleOpenEdit = (pool) => {
    setEditingPool(pool);
    setEditForm({
      seats_limit: pool.seats_limit,
      seats_reserved: pool.seats_reserved,
      status: pool.status,
    });
  };

  const handleSave = async () => {
    if (!editingPool) return;
    setSaving(true);
    try {
      const { error } = await supabase
        .from('tenant_seat_pools')
        .update({
          seats_limit: parseInt(editForm.seats_limit) || 0,
          seats_reserved: parseInt(editForm.seats_reserved) || 0,
          status: editForm.status,
          updated_at: new Date().toISOString(),
        })
        .eq('id', editingPool.id);
      if (error) throw error;
      toast.success('Seat pool updated.');
      setEditingPool(null);
      fetch();
    } catch (err) {
      logger.error('Seat pool update failed', err);
      toast.error(err.message || 'Failed to update seat pool.');
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return <div className="text-sm text-slate-800">Loading seat pools…</div>;
  }

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between mb-3">
        <div>
          <h3 className="text-sm font-semibold text-slate-800">Seat Pools</h3>
          <p className="text-xs text-slate-800 mt-0.5">
            Manage seat limits and reservations per package. Used seats are computed automatically.
          </p>
        </div>
        <button
          onClick={handleRefresh}
          data-testid="refresh-seat-pool-button"
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-sm font-medium border border-slate-200 text-slate-800 bg-white hover:bg-slate-50"
        >
          <ArrowPathIcon className="w-4 h-4" />
          Recompute Used Seats
        </button>
      </div>

      {pools.length === 0 ? (
        <div className="text-center py-8 rounded-lg border border-slate-200">
          <p className="text-slate-800 mb-1">No seat pools configured.</p>
          <p className="text-sm text-slate-400">Seat pools are created when a package is assigned to this tenant.</p>
        </div>
      ) : (
        <div className="space-y-3">
          {pools.map((pool) => {
            const totalLimit = pool.seats_limit;
            const used = pool.seats_used;
            const reserved = pool.seats_reserved;
            const available = Math.max(0, totalLimit - used - reserved);
            const pct = totalLimit > 0 ? Math.min(100, Math.round((used / totalLimit) * 100)) : 0;
            const isCritical = available === 0;
            const isWarning = available > 0 && available <= Math.ceil(totalLimit * 0.1);

            return (
              <div key={pool.id} className="rounded-lg border border-slate-200 p-4">
                <div className="flex items-start justify-between mb-3">
                  <div>
                    <div className="text-sm font-semibold text-slate-900">
                      {pool.packages?.display_name || 'Package'}
                    </div>
                    <div className="text-xs text-slate-800 mt-0.5">
                      Status: <span className={`inline-flex px-1.5 py-0.5 rounded text-xs ${pool.status === 'active' ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>{pool.status}</span>
                    </div>
                  </div>
                  <button
                    onClick={() => handleOpenEdit(pool)}
                    data-testid={`edit-seat-pool-${pool.id}`}
                    className="text-xs text-slate-800 hover:text-slate-900 font-medium"
                  >
                    Edit limits →
                  </button>
                </div>

                <div className="grid grid-cols-4 gap-3 mb-3">
                  <div className="rounded bg-slate-50 p-2 text-center">
                    <div className="text-lg font-semibold text-slate-900">{totalLimit}</div>
                    <div className="text-xs text-slate-800">Total</div>
                  </div>
                  <div className="rounded bg-slate-100 p-2 text-center">
                    <div className="text-lg font-semibold text-slate-800">{used}</div>
                    <div className="text-xs text-slate-800">Used</div>
                  </div>
                  <div className="rounded bg-slate-100 p-2 text-center">
                    <div className="text-lg font-semibold text-slate-800">{reserved}</div>
                    <div className="text-xs text-slate-800">Reserved</div>
                  </div>
                  <div className={`rounded p-2 text-center ${isCritical ? 'bg-slate-100' : isWarning ? 'bg-slate-100' : 'bg-slate-100'}`}>
                    <div className={`text-lg font-semibold ${isCritical ? 'text-slate-800' : isWarning ? 'text-slate-800' : 'text-slate-800'}`}>{available}</div>
                    <div className={`text-xs ${isCritical ? 'text-slate-800' : isWarning ? 'text-slate-800' : 'text-slate-800'}`}>Available</div>
                  </div>
                </div>

                {/* Usage bar */}
                <div className="w-full bg-slate-100 rounded-full h-2 overflow-hidden">
                  <div
                    className={`h-2 rounded-full transition-all ${isCritical ? 'bg-slate-1000' : isWarning ? 'bg-slate-1000' : 'bg-slate-1000'}`}
                    style={{ width: `${pct}%` }}
                  />
                </div>
                <div className="flex justify-between text-xs text-slate-400 mt-1">
                  <span>{pct}% used</span>
                  <span>Updated {formatDate(pool.updated_at)}</span>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* Edit Modal */}
      {editingPool && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30" data-testid="edit-seat-pool-modal">
          <div className="bg-white rounded-xl shadow-xl max-w-md w-full mx-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-semibold text-slate-900">Edit Seat Pool</h2>
              <button onClick={() => setEditingPool(null)} className="text-slate-400 hover:text-slate-800" aria-label="Close">
                <ArrowLeftIcon className="w-5 h-5 rotate-45" />
              </button>
            </div>
            <p className="text-sm text-slate-800 mb-4">
              {editingPool.packages?.display_name || 'Package'} · Currently {editingPool.seats_used} seats in use.
            </p>
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-semibold text-slate-800 mb-1">Seats Limit</label>
                <input
                  type="number"
                  min="0"
                  value={editForm.seats_limit}
                  onChange={(e) => setEditForm({ ...editForm, seats_limit: e.target.value })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                />
                <p className="text-xs text-slate-400 mt-1">Must be ≥ used + reserved</p>
              </div>
              <div>
                <label className="block text-sm font-semibold text-slate-800 mb-1">Seats Reserved</label>
                <input
                  type="number"
                  min="0"
                  value={editForm.seats_reserved}
                  onChange={(e) => setEditForm({ ...editForm, seats_reserved: e.target.value })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                />
                <p className="text-xs text-slate-400 mt-1">Held for future invites</p>
              </div>
              <div>
                <label className="block text-sm font-semibold text-slate-800 mb-1">Status</label>
                <select
                  value={editForm.status}
                  onChange={(e) => setEditForm({ ...editForm, status: e.target.value })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                >
                  <option value="active">Active</option>
                  <option value="exhausted">Exhausted</option>
                  <option value="suspended">Suspended</option>
                </select>
              </div>
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button onClick={() => setEditingPool(null)} className="px-4 py-2 rounded-lg text-sm font-medium text-slate-800 hover:bg-slate-100">
                Cancel
              </button>
              <button
                onClick={handleSave}
                disabled={saving}
                data-testid="save-seat-pool-button"
                className="px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
              >
                {saving ? 'Saving…' : 'Save Changes'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

TenantSeatPools.propTypes = {
  tenantId: PropTypes.string,
};
