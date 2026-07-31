import React, { useEffect, useState, useCallback } from 'react';
import PropTypes from 'prop-types';
import { useParams, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  BuildingOffice2Icon,
  ArrowLeftIcon,
  UsersIcon,
  KeyIcon,
  BoltIcon,
  ClockIcon,
  FlagIcon,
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
                <table className="min-w-full w-full text-sm text-left">
                  <caption className="sr-only">Tenant details</caption>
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
