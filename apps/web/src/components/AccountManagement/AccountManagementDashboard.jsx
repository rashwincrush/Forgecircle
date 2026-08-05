/**
 * AccountManagementDashboard.jsx
 *
 * Home dashboard for the account_manager role.
 * Shows renewals pipeline, expansion opportunities, and contract status.
 *
 * Route: /account-management
 * Permission: platform.tenants.manage.am
 *
 * FSRD Batch 4 — Built 2026-08-01.
 */

import React, { useState, useMemo, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  CurrencyDollarIcon,
  ChartBarSquareIcon,
  DocumentCheckIcon,
  RocketLaunchIcon,
  ArrowRightIcon,
  BuildingOffice2Icon,
  DocumentTextIcon,
  CheckCircleIcon,
  HeartIcon,
  ClipboardDocumentCheckIcon,
} from '@heroicons/react/24/outline';
import StatCard from '../shared/StatCard';

dayjs.extend(relativeTime);

export default function AccountManagementDashboard() {
  const { hasAnyPermission } = useAuth();
  const [tenants, setTenants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [tenantSearch, setTenantSearch] = useState('');
  const [tenantStatusFilter, setTenantStatusFilter] = useState('');
  const [error, setError] = useState(null);

  const [contracts, setContracts] = useState([]);
  const [expansion, setExpansion] = useState([]);
  const [renewals, setRenewals] = useState([]);

  // Reverse-audit fix G15: Only show cross-role nav links the user can actually access.
  const canAccessIO = hasAnyPermission(['platform.tenants.manage.io', 'platform.tenants.manage', 'access:all']);
  const canAccessCSM = hasAnyPermission(['platform.tenants.manage.csm', 'platform.tenants.manage', 'access:all']);

  const fetchDashboard = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [tenantsRes, contractsRes, expansionRes, renewalsRes] = await Promise.all([
        supabase.from('tenants').select('id, name, slug, status, created_at').order('created_at', { ascending: false }).limit(20),
        supabase.from('contract_cycles').select('id, tenant_id, status, start_date, end_date, arr, terms').order('end_date', { ascending: true }).limit(50),
        supabase.from('expansion_opportunities').select('id, tenant_id, type, estimated_value, status, notes').order('created_at', { ascending: false }).limit(50),
        supabase.from('renewal_cycles').select('id, tenant_id, status, renewal_date, arr, notes').order('renewal_date', { ascending: true }).limit(50),
      ]);

      if (tenantsRes.error) throw tenantsRes.error;
      if (contractsRes.error) throw contractsRes.error;
      if (expansionRes.error) throw expansionRes.error;
      if (renewalsRes.error) throw renewalsRes.error;

      setTenants(tenantsRes.data || []);
      setContracts(contractsRes.data || []);
      setExpansion(expansionRes.data || []);
      setRenewals(renewalsRes.data || []);
    } catch (err) {
      logger.error('AccountManagementDashboard fetch error:', err);
      setError(err.message || 'Failed to load account data');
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
    const now = new Date();
    const thirtyDaysLater = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
    const renewalsDue = renewals.filter((r) => {
      if (!r.renewal_date) return false;
      const d = new Date(r.renewal_date);
      return d >= now && d <= thirtyDaysLater && r.status === 'upcoming';
    }).length;
    const expansionCount = expansion.filter((e) => e.status === 'identified' || e.status === 'qualified').length;
    const totalArr = contracts.reduce((sum, c) => sum + (Number(c.arr) || 0), 0);
    return { active, total: tenants.length, renewals: renewalsDue, expansion: expansionCount, totalArr };
  }, [tenants, contracts, expansion, renewals]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-xl font-semibold text-gray-900">Account Management Dashboard</h1>
        <p className="text-sm text-gray-800 mt-1">Manage renewals pipeline, expansion, and contracts</p>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard icon={CurrencyDollarIcon} label="Total Accounts" value={stats.total} subtext={`$${stats.totalArr?.toLocaleString() || 0} ARR`} tone="teal" emptyGuidance="No accounts provisioned yet" />
        <StatCard icon={CheckCircleIcon} label="Active Accounts" value={stats.active} subtext="In good standing" tone="emerald" emptyGuidance="No active accounts" />
        <StatCard icon={DocumentCheckIcon} label="Renewals (30d)" value={stats.renewals} subtext="Expiring soon" tone="amber" emptyGuidance="No renewals due in the next 30 days" />
        <StatCard icon={RocketLaunchIcon} label="Expansion Ops" value={stats.expansion} subtext="Identified + qualified" tone="violet" emptyGuidance="No expansion opportunities identified" />
      </div>

      {/* Cross-role navigation (G15 fix — permission-gated to prevent access-denied redirects) */}
      {(canAccessIO || canAccessCSM) && (
        <div className="flex flex-wrap gap-2 text-xs">
          {canAccessIO && (
            <Link to="/implementation" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <ClipboardDocumentCheckIcon className="w-3.5 h-3.5" /> Implementation
            </Link>
          )}
          {canAccessCSM && (
            <Link to="/customer-success" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
              <HeartIcon className="w-3.5 h-3.5" /> Customer Success
            </Link>
          )}
        </div>
      )}

      {/* Quick Actions */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Link to="/account-management/renewals" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-slate-50 text-slate-600">
              <DocumentCheckIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Renewals Pipeline</div>
              <div className="text-xs text-gray-800">Track upcoming renewals</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-600" />
        </Link>
        <Link to="/account-management/expansion" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-violet-50 text-violet-600">
              <RocketLaunchIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Expansion</div>
              <div className="text-xs text-gray-800">Upsell opportunities</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-600" />
        </Link>
        <Link to="/account-management/contracts" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-teal-50 text-teal-600">
              <DocumentTextIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">Contracts</div>
              <div className="text-xs text-gray-800">View and manage contracts</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-600" />
        </Link>
        <Link to="/account-management/nrr" className="group flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-lg bg-blue-50 text-blue-600">
              <ChartBarSquareIcon className="w-5 h-5" />
            </div>
            <div>
              <div className="text-sm font-medium text-gray-900">NRR Snapshots</div>
              <div className="text-xs text-gray-800">Net Revenue Retention</div>
            </div>
          </div>
          <ArrowRightIcon className="w-4 h-4 text-gray-400 group-hover:text-gray-600" />
        </Link>
      </div>

      {/* Account List */}
      <div className="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
        <div className="px-5 py-4 border-b border-slate-200">
          <h2 className="text-sm font-semibold text-gray-900">Account Overview</h2>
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
              Could not load accounts: {error}
            </div>
            <button type="button" onClick={fetchDashboard} className="mt-3 text-sm text-teal-600 hover:text-teal-800 font-medium">
              Retry
            </button>
          </div>
        )}

        {!loading && !error && tenants.length === 0 && (
          <div className="text-center py-12">
            <BuildingOffice2Icon className="mx-auto h-12 w-12 text-gray-400" />
            <h3 className="mt-2 text-sm font-medium text-gray-900">No accounts found</h3>
            <p className="mt-1 text-sm text-gray-800">Accounts will appear here once institutions are provisioned.</p>
          </div>
        )}

        {!loading && !error && tenants.length > 0 && (
          <div className="space-y-3">
            <div className="flex flex-wrap gap-2 items-center">
              <input
                type="text"
                value={tenantSearch}
                onChange={(e) => setTenantSearch(e.target.value)}
                placeholder="Search accounts…"
                aria-label="Search accounts"
                className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
              />
              <select
                value={tenantStatusFilter}
                onChange={(e) => setTenantStatusFilter(e.target.value)}
                aria-label="Filter by account status"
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
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Account</th>
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Status</th>
                    <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Customer Since</th>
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
                        <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${tenant.status === 'active' ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'}`}>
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
