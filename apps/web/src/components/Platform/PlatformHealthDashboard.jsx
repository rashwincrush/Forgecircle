/**
 * PlatformHealthDashboard — Cross-tenant health metrics + bulk operations.
 *
 * CIRCLE-1047: Platform-level dashboard showing cross-tenant health metrics
 * CIRCLE-1048: Bulk tenant operations (activate/suspend)
 *
 * Access: platform_owner / platform_admin
 * Route: /platform/health
 */

import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  ExclamationTriangleIcon,
  CheckCircleIcon,
  XCircleIcon,
  ArrowPathIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { usePermissions } from '../../hooks/usePermissions';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';

const HEALTH_BADGE = {
  healthy: { bg: 'bg-slate-100', text: 'text-slate-800', icon: CheckCircleIcon, label: 'Healthy' },
  warning: { bg: 'bg-slate-100', text: 'text-slate-800', icon: ExclamationTriangleIcon, label: 'Warning' },
  over_limit: { bg: 'bg-slate-200', text: 'text-slate-900', icon: XCircleIcon, label: 'Over Limit' },
  inactive: { bg: 'bg-slate-100', text: 'text-slate-800', icon: XCircleIcon, label: 'Inactive' },
};

function StatCard({ label, value, sublabel, icon: Icon, color }) {
  return (
    <div className="v3-card p-4">
      <div className="flex items-center justify-between">
        <div>
          <div className="text-xs text-slate-800 font-medium uppercase tracking-wide">{label}</div>
          <div className="text-2xl font-bold mt-1" style={{ color: color || 'var(--fc-text-heading)' }}>{value}</div>
          {sublabel && <div className="text-xs text-slate-800 mt-0.5">{sublabel}</div>}
        </div>
        {Icon && <Icon className="w-8 h-8 text-slate-300" />}
      </div>
    </div>
  );
}

export default function PlatformHealthDashboard() {
  const { hasPermission } = usePermissions();
  const canManage = hasPermission('platform.tenants.manage');
  const [health, setHealth] = useState(null);
  const [tenants, setTenants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selected, setSelected] = useState(new Set());
  const [bulkAction, setBulkAction] = useState('');

  const fetchHealth = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [healthRes, tenantsRes] = await Promise.all([
        supabase.schema('public').rpc('get_platform_health'),
        supabase.schema('public').rpc('get_tenant_health_summary'),
      ]);
      if (healthRes.error) throw healthRes.error;
      if (tenantsRes.error) throw tenantsRes.error;
      setHealth(healthRes.data?.[0] || null);
      setTenants(tenantsRes.data || []);
    } catch (err) {
      logger.error('PlatformHealthDashboard: fetch failed', err);
      setError('Failed to load platform health data.');
      toast.error('Failed to load platform health data.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetchHealth(); }, [fetchHealth]);

  const toggleSelect = (id) => {
    setSelected((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const toggleSelectAll = () => {
    setSelected((prev) => {
      if (prev.size === tenants.length) return new Set();
      return new Set(tenants.map((t) => t.tenant_id));
    });
  };

  const handleBulkAction = async () => {
    if (!bulkAction || selected.size === 0) {
      toast.error('Select an action and at least one tenant.');
      return;
    }
    const ids = Array.from(selected);
    const actionLabel = bulkAction === 'activate' ? 'activate' : 'suspend';
    const warning = bulkAction === 'suspend'
      ? '\n\nSuspending tenants will block all user logins and disable access for affected tenants. This action can be reversed by activating the tenants again.'
      : '\n\nActivating tenants will restore user logins and access for affected tenants.';
    if (!window.confirm(`Are you sure you want to ${actionLabel} ${ids.length} tenant(s)?${warning}`)) {
      return;
    }
    const toastId = toast.loading(`Processing ${ids.length} tenant(s)...`);
    try {
      const { data, error } = await supabase.rpc('bulk_update_tenant_status', {
        p_tenant_ids: ids,
        p_action: bulkAction,
      });
      if (error) throw error;
      const successCount = (data || []).filter((r) => r.success).length;
      toast.dismiss(toastId);
      toast.success(`${successCount} tenant(s) ${bulkAction}d.`);
      setSelected(new Set());
      setBulkAction('');
      fetchHealth();
    } catch (err) {
      toast.dismiss(toastId);
      logger.error('Bulk action failed', err);
      if (err.status === 401 || err.status === 403) {
        toast.error('Session expired. Please log in again.');
        window.location.href = '/login';
        return;
      }
      toast.error('Bulk action failed.');
    }
  };

  if (!canManage) {
    return (
      <div className="p-6">
        <h1 className="text-2xl font-bold text-slate-900">Platform Health</h1>
        <p className="mt-2 text-sm text-slate-900">Platform admin access required.</p>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="p-6 space-y-4">
        <div className="h-8 w-64 bg-slate-200 rounded animate-pulse" />
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          {[1, 2, 3, 4].map((i) => (
            <div key={i} className="h-24 bg-slate-100 rounded-xl animate-pulse" />
          ))}
        </div>
        <div className="h-96 bg-slate-100 rounded-xl animate-pulse" />
      </div>
    );
  }

  return (
    <div className="p-4 md:p-6 max-w-7xl mx-auto">
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">Platform Health</h1>
          <p className="mt-1 text-sm text-slate-800">Cross-tenant health metrics and bulk operations.</p>
        </div>
        <button
          onClick={fetchHealth}
          aria-label="Refresh health data"
          className="flex items-center gap-1 text-sm text-slate-800 hover:text-slate-900"
        >
          <ArrowPathIcon className="w-4 h-4" /> Refresh
        </button>
      </div>

      {/* Health stat cards */}
      {health && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
          <StatCard label="Total Institutions" value={health.total_tenants} sublabel={`${health.active_tenants} active`} color="var(--fc-primary)" />
          <StatCard label="Total Users" value={health.total_users} sublabel={`${health.billable_seats} billable`} color="var(--fc-success)" />
          <StatCard label="Avg Seat Util" value={`${Math.round(health.avg_seat_utilization_pct || 0)}%`} color="var(--fc-accent)" />
          <StatCard label="Warnings" value={health.tenants_with_warnings} sublabel={`${health.tenants_with_errors} errors`} color="var(--fc-error)" />
        </div>
      )}

      {/* Bulk operations bar */}
      <div className="flex items-center gap-3 mb-4 p-3 bg-slate-50 rounded-lg">
        <span className="text-sm font-medium text-slate-800">
          {selected.size} selected
        </span>
        <select
          value={bulkAction}
          onChange={(e) => setBulkAction(e.target.value)}
          aria-label="Bulk action"
          className="rounded-lg border border-slate-300 px-3 py-1.5 text-sm"
        >
          <option value="">Choose action…</option>
          <option value="activate">Activate</option>
          <option value="suspend" className="text-slate-900">Suspend (destructive)</option>
        </select>
        <button
          onClick={handleBulkAction}
          disabled={!bulkAction || selected.size === 0}
          aria-label="Apply bulk action"
          className={`text-sm font-medium text-white disabled:opacity-50 disabled:cursor-not-allowed ${bulkAction === 'suspend' ? 'rounded-lg bg-slate-800 px-3 py-1.5 hover:bg-slate-900' : 'v3-btn-primary'}`}
        >
          Apply
        </button>
        <button
          onClick={toggleSelectAll}
          className="ml-auto text-sm text-slate-800 hover:text-slate-900"
        >
          {selected.size === tenants.length ? 'Deselect all' : 'Select all'}
        </button>
      </div>

      {/* Tenant health table */}
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Institution health metrics</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">
                <input
                  type="checkbox"
                  checked={selected.size === tenants.length && tenants.length > 0}
                  onChange={toggleSelectAll}
                  aria-label="Select all institutions"
                  className="rounded border-slate-300"
                />
              </th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Institution</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Package</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Users</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Seats</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Utilization</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Health</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {tenants.length === 0 ? (
              <tr>
                <td colSpan={7} className="px-4 py-12 text-center text-slate-800">
                  <div className="flex flex-col items-center gap-2">
                    <svg className="w-12 h-12 text-slate-300" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                      <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={1.5} d="M19 21V5a2 2 0 00-2-2H7a2 2 0 00-2 2v16m14 0h2m-2 0h-5m-9 0H3m2 0h5M9 7h1m-1 4h1m4-4h1m-1 4h1m-5 10v-5a1 1 0 011-1h2a1 1 0 011 1v5m-4 0h4" />
                    </svg>
                    <p className="text-sm font-medium text-slate-800">No institution health data available</p>
                    <p className="text-xs text-slate-800">Institution health summaries will appear here once data is available.</p>
                  </div>
                </td>
              </tr>
            ) : (
              tenants.map((t) => {
              const badge = HEALTH_BADGE[t.health_status] || HEALTH_BADGE.healthy;
              const Icon = badge.icon;
              return (
                <tr key={t.tenant_id} className="hover:bg-slate-50">
                  <td className="px-4 py-2">
                    <input
                      type="checkbox"
                      checked={selected.has(t.tenant_id)}
                      onChange={() => toggleSelect(t.tenant_id)}
                      aria-label={`Select tenant ${t.tenant_name || t.tenant_id}`}
                      className="rounded border-slate-300"
                    />
                  </td>
                  <td className="px-4 py-2">
                    <div className="text-sm font-medium text-slate-800">{t.tenant_name}</div>
                    <div className="text-xs text-slate-800 font-mono">{t.tenant_slug}</div>
                  </td>
                  <td className="px-4 py-2 text-sm text-slate-800">{t.package_name || '—'}</td>
                  <td className="px-4 py-2 text-sm text-slate-800">{t.user_count}</td>
                  <td className="px-4 py-2 text-sm text-slate-800">
                    {t.billable_seats} / {t.seat_limit > 0 ? t.seat_limit : '∞'}
                  </td>
                  <td className="px-4 py-2">
                    <div className="flex items-center gap-2">
                      <div className="w-20 h-2 bg-slate-100 rounded-full overflow-hidden">
                        <div
                          className="h-full rounded-full"
                          style={{
                            width: `${Math.min(100, t.seat_utilization_pct)}%`,
                            backgroundColor: t.seat_utilization_pct > 90 ? '#475569' : t.seat_utilization_pct > 75 ? '#475569' : '#475569',
                          }}
                        />
                      </div>
                      <span className="text-xs text-slate-800">{Math.round(t.seat_utilization_pct)}%</span>
                    </div>
                  </td>
                  <td className="px-4 py-2">
                    <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs ${badge.bg} ${badge.text}`}>
                      <Icon className="w-3 h-3" />
                      {badge.label}
                    </span>
                  </td>
                </tr>
              );
              })
            )}
          </tbody>
        </table>
      </div>

      {/* Inline error retry */}
      {error && (
        <div className="text-center py-12">
          <p className="text-slate-800 mb-4">{error}</p>
          <button onClick={() => window.location.reload()} className="v3-btn-primary">Retry</button>
        </div>
      )}

      {/* Empty state */}
      {tenants.length === 0 && !loading && !error && (
        <div className="text-center py-12">
          <p className="text-slate-800 mb-2">No institutions found.</p>
          <p className="text-sm text-slate-800">Institutions will appear here once created.</p>
        </div>
      )}
    </div>
  );
}

StatCard.propTypes = {
  label: PropTypes.string,
  value: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
  sublabel: PropTypes.string,
  icon: PropTypes.elementType,
  color: PropTypes.string,
};

PlatformHealthDashboard.propTypes = {};
