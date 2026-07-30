import React, { useEffect, useState, useCallback } from 'react';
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
} from '@heroicons/react/24/outline';

const TABS = [
  { key: 'overview', label: 'Overview', icon: BuildingOffice2Icon },
  { key: 'package', label: 'Package', icon: KeyIcon },
  { key: 'members', label: 'Members', icon: UsersIcon },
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
      const { data: detail, error: rpcError } = await supabase.rpc('get_tenant_detail', { p_tenant_id: id });
      if (rpcError) throw rpcError;
      setData(detail);
    } catch (err) {
      logger.error('TenantDetailPage fetch failed', err);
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
        <div className="mb-6 flex items-center gap-3">
          <Link to="/platform/tenants" className="text-slate-500 hover:text-slate-700">
            <ArrowLeftIcon className="w-5 h-5" />
          </Link>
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
                <table className="w-full text-sm text-left">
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
            ) : (
              <div className="space-y-3">
                {(data?.activity || []).length === 0 ? (
                  <p className="text-sm text-slate-500">No recent activity.</p>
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
