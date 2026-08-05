/**
 * CustomerSuccessDashboard.jsx
 *
 * Home dashboard for the customer_success_manager role.
 * Shows tenant health overview, upcoming renewals, and QBR schedule.
 *
 * Route: /customer-success
 * Permission: platform.tenants.manage.csm
 *
 * FSRD Batch 3 — Built 2026-08-01.
 */

import React, { useState, useMemo, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  HeartIcon,
  ChartBarSquareIcon,
  ExclamationTriangleIcon,
  ArrowRightIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  DocumentCheckIcon,
  ClipboardDocumentListIcon,
  RocketLaunchIcon,
  CurrencyDollarIcon,
} from '@heroicons/react/24/outline';
import StatCard from '../shared/StatCard';

dayjs.extend(relativeTime);

export default function CustomerSuccessDashboard() {
  const { hasAnyPermission } = useAuth();
  const [tenants, setTenants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [tenantSearch, setTenantSearch] = useState('');
  const [tenantStatusFilter, setTenantStatusFilter] = useState('');
  const [error, setError] = useState(null);

  const [healthScores, setHealthScores] = useState([]);
  const [renewals, setRenewals] = useState([]);
  const [qbrSessions, setQbrSessions] = useState([]);

  // Reverse-audit fix G15: Only show cross-role nav links the user can actually access.
  const canAccessIO = hasAnyPermission(['platform.tenants.manage.io', 'platform.tenants.manage', 'access:all']);
  const canAccessAM = hasAnyPermission(['platform.tenants.manage.am', 'platform.tenants.manage', 'access:all']);

  const fetchDashboard = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [tenantsRes, healthRes, renewalsRes, qbrRes] = await Promise.all([
        supabase.from('tenants').select('id, name, slug, status, created_at').order('created_at', { ascending: false }).limit(20),
        supabase.from('tenant_health_scores').select('id, tenant_id, score, components, calculated_at').order('calculated_at', { ascending: false }).limit(50),
        supabase.from('renewal_cycles').select('id, tenant_id, status, renewal_date, arr, notes').order('renewal_date', { ascending: true }).limit(50),
        supabase.from('qbr_sessions').select('id, tenant_id, scheduled_at, status').order('scheduled_at', { ascending: false }).limit(50),
      ]);

      if (tenantsRes.error) throw tenantsRes.error;
      if (healthRes.error) throw healthRes.error;
      if (renewalsRes.error) throw renewalsRes.error;
      if (qbrRes.error) throw qbrRes.error;

      setTenants(tenantsRes.data || []);
      setHealthScores(healthRes.data || []);
      setRenewals(renewalsRes.data || []);
      setQbrSessions(qbrRes.data || []);
    } catch (err) {
      logger.error('CustomerSuccessDashboard fetch error:', err);
      setError(err.message || 'Failed to load tenant data');
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    fetchDashboard();
  }, [fetchDashboard]);

  const filteredTenants = useMemo(() => {
    let result = tenants;
    if (tenantStatusFilter) result = result.filter((t) => t.status === tenantStatusFilter);
    if (tenantSearch) {
      const q = tenantSearch.toLowerCase();
      result = result.filter((t) => t.name?.toLowerCase().includes(q) || t.slug?.toLowerCase().includes(q));
    }
    return result;
  }, [tenants, tenantSearch, tenantStatusFilter]);

  const stats = useMemo(() => {
    const active = tenants.filter((t) => t.status === 'active').length;
    const total = tenants.length;
    const healthy = healthScores.filter((h) => h.score >= 70).length;
    const atRisk = healthScores.filter((h) => h.score < 50).length;
    const now = new Date();
    const thirtyDaysLater = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
    const upcomingRenewals = renewals.filter((r) => {
      if (!r.renewal_date) return false;
      const d = new Date(r.renewal_date);
      return d >= now && d <= thirtyDaysLater && r.status === 'upcoming';
    }).length;
    const upcomingQbrs = qbrSessions.filter((s) => s.status === 'scheduled').length;
    return { active, total, healthy, atRisk, upcomingRenewals, upcomingQbrs };
  }, [tenants, healthScores, renewals, qbrSessions]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-xl font-semibold text-gray-900">Customer Success Dashboard</h1>
        <p className="text-sm text-gray-800 mt-1">Monitor tenant health, renewals, and engagement</p>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
        <StatCard icon={BuildingOffice2Icon} label="Active Institutions" value={stats.active} subtext={`${stats.total} total`} tone="blue" monochrome emptyGuidance="No active institutions yet" />
        <StatCard icon={HeartIcon} label="Healthy Institutions" value={stats.healthy} subtext="Score ≥ 70" tone="emerald" monochrome emptyGuidance="No health scores calculated yet" />
        <StatCard icon={ExclamationTriangleIcon} label="At-Risk Institutions" value={stats.atRisk} subtext="Score < 50" tone="red" monochrome emptyGuidance="No at-risk institutions" />
        <StatCard icon={CalendarIcon} label="Upcoming Renewals" value={stats.upcomingRenewals} subtext="Next 30 days" tone="amber" monochrome emptyGuidance="No renewals due in the next 30 days" />
        <StatCard icon={ClipboardDocumentListIcon} label="Scheduled QBRs" value={stats.upcomingQbrs} subtext="Upcoming sessions" tone="violet" monochrome emptyGuidance="No QBRs scheduled" />
      </div>

      {/* Cross-role navigation (G15 fix — permission-gated to prevent access-denied redirects) */}
      {(canAccessIO || canAccessAM) && (
        <div className="flex flex-wrap gap-2 text-xs">
          {canAccessIO && (
            <Link to="/implementation" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <RocketLaunchIcon className="w-3.5 h-3.5" /> Implementation
            </Link>
          )}
          {canAccessAM && (
            <Link to="/account-management" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <CurrencyDollarIcon className="w-3.5 h-3.5" /> Account Management
            </Link>
          )}
        </div>
      )}

      {/* Quick Actions */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Link to="/customer-success/health" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
              <HeartIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Institution Health</div>
              <div className="text-xs text-gray-800">View health scores</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-800" />
        </Link>
        <Link to="/customer-success/renewals" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
              <DocumentCheckIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Renewals</div>
              <div className="text-xs text-gray-800">Track upcoming renewals</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-800" />
        </Link>
        <Link to="/customer-success/qbrs" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
              <ClipboardDocumentListIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">QBRs</div>
              <div className="text-xs text-gray-800">Quarterly business reviews</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-800" />
        </Link>
        <Link to="/customer-success/engagement" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
              <ChartBarSquareIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Engagement</div>
              <div className="text-xs text-gray-800">Usage metrics</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-800" />
        </Link>
      </div>

      {/* Tenant List */}
      <div className="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
        <div className="px-5 py-4 border-b border-slate-200">
          <h2 className="text-sm font-semibold text-gray-900">Institution Overview</h2>
        </div>

        {loading && (
          <div className="p-8 space-y-3 animate-pulse" role="status" aria-live="polite">
            <div className="h-12 bg-gray-200 rounded w-full" />
            <div className="h-12 bg-gray-200 rounded w-full" />
            <div className="h-12 bg-gray-200 rounded w-full" />
          </div>
        )}

        {error && (
          <div className="p-6" role="alert">
            <div className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
              Could not load tenants: {error}
            </div>
            <button type="button" onClick={fetchDashboard} className="mt-3 text-sm text-slate-700 hover:text-slate-900 font-medium">
              Retry
            </button>
          </div>
        )}

        {!loading && !error && tenants.length === 0 && (
          <div className="text-center py-12">
            <BuildingOffice2Icon className="mx-auto h-12 w-12 text-gray-400" />
            <h3 className="mt-2 text-sm font-medium text-gray-900">No institutions found</h3>
            <p className="mt-1 text-sm text-gray-800">Institutions will appear here once they are provisioned.</p>
          </div>
        )}

        {!loading && !error && tenants.length > 0 && (
          <div className="space-y-3">
            <div className="flex flex-wrap gap-2 items-center">
              <input
                type="text"
                value={tenantSearch}
                onChange={(e) => setTenantSearch(e.target.value)}
                placeholder="Search tenants…"
                aria-label="Search tenants"
                className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
              />
              <select
                value={tenantStatusFilter}
                onChange={(e) => setTenantStatusFilter(e.target.value)}
                aria-label="Filter by tenant status"
                className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500"
              >
                <option value="">All statuses</option>
                <option value="active">Active</option>
                <option value="provisioning">Provisioning</option>
                <option value="suspended">Suspended</option>
                <option value="churned">Churned</option>
              </select>
              {(tenantSearch || tenantStatusFilter) && (
                <button type="button" onClick={() => { setTenantSearch(''); setTenantStatusFilter(''); }} className="text-xs text-gray-800 hover:text-red-600">
                  Clear filters
                </button>
              )}
              <span className="ml-auto text-xs text-gray-800">{filteredTenants.length} of {tenants.length}</span>
            </div>
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200 text-sm">
                <thead className="bg-gray-50">
                  <tr>
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Institution</th>
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Status</th>
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Provisioned</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {filteredTenants.map((tenant) => (
                    <tr key={tenant.id} className="hover:bg-gray-50 transition">
                      <td className="px-4 py-3 whitespace-nowrap">
                        <div className="flex items-center gap-2">
                          <BuildingOffice2Icon className="w-4 h-4 text-gray-400" />
                          <span className="text-xs font-medium text-gray-900">{tenant.name}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap">
                        <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${tenant.status === 'active' ? 'bg-slate-100 text-slate-800' : 'bg-gray-100 text-gray-700'}`}>
                          {tenant.status}
                        </span>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800" title={dayjs(tenant.created_at).format()}>
                        {dayjs(tenant.created_at).fromNow()}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
