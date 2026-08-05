/**
 * ContractsManagement.jsx
 *
 * Contract cycles view for the account_manager role.
 * Shows active/expiring/expired/renewed contracts per tenant.
 *
 * Route: /account-management/contracts
 * Permission: platform.tenants.manage.am
 *
 * FSRD Fix 1 (P1) — Built 2026-08-01.
 */

import React, { useState, useCallback, useMemo } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  DocumentTextIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  DocumentCheckIcon,
  RocketLaunchIcon,
  ChartBarSquareIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_META = {
  active: { label: 'Active', color: 'bg-green-100 text-green-800' },
  expiring: { label: 'Expiring', color: 'bg-slate-100 text-slate-800' },
  expired: { label: 'Expired', color: 'bg-red-100 text-red-800' },
  renewed: { label: 'Renewed', color: 'bg-blue-100 text-blue-800' },
  cancelled: { label: 'Cancelled', color: 'bg-gray-100 text-gray-800' },
};

export default function ContractsManagement() {
  const [contracts, setContracts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [search, setSearch] = useState('');

  const fetchContracts = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('contract_cycles')
        .select(`
          id, tenant_id, status, start_date, end_date, arr, terms, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('end_date', { ascending: true })
        .limit(100);

      if (statusFilter) query = query.eq('status', statusFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setContracts(data || []);
    } catch (err) {
      logger.error('ContractsManagement fetch error:', err);
      setError(err.message || 'Failed to load contracts');
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  React.useEffect(() => {
    fetchContracts();
  }, [fetchContracts]);

  const filtered = useMemo(() => {
    if (!search) return contracts;
    const q = search.toLowerCase();
    return contracts.filter((c) => {
      const tenantName = c.tenants?.name || '';
      return tenantName.toLowerCase().includes(q);
    });
  }, [contracts, search]);

  const totalArr = useMemo(() => {
    return filtered.reduce((sum, c) => sum + (Number(c.arr) || 0), 0);
  }, [filtered]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/account-management" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Contracts</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/account-management/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <DocumentCheckIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/account-management/expansion" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <RocketLaunchIcon className="w-3.5 h-3.5" /> Expansion
        </Link>
        <Link to="/account-management/nrr" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <ChartBarSquareIcon className="w-3.5 h-3.5" /> NRR
        </Link>
      </div>

      {/* Summary */}
      <div className="flex items-center gap-4 p-4 rounded-xl bg-white shadow-sm border border-slate-200">
        <div className="p-3 rounded-lg bg-teal-600 text-white">
          <DocumentTextIcon className="w-6 h-6" />
        </div>
        <div>
          <div className="text-sm text-slate-800 font-medium">Total Contract ARR</div>
          <div className="text-2xl font-semibold text-slate-900">${totalArr.toLocaleString()}</div>
        </div>
        <div className="ml-auto text-sm text-slate-800">
          {filtered.length} contract{filtered.length !== 1 ? 's' : ''}
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          aria-label="Filter by contract status"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500"
        >
          <option value="">All statuses</option>
          {Object.entries(STATUS_META).map(([k, v]) => (
            <option key={k} value={k}>{v.label}</option>
          ))}
        </select>
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search tenant name…"
          aria-label="Search contracts"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
        />
        {(statusFilter || search) && (
          <button
            type="button"
            onClick={() => { setStatusFilter(''); setSearch(''); }}
            className="text-xs text-gray-800 hover:text-red-600"
          >
            Clear filters
          </button>
        )}
      </div>

      {loading && (
        <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
        </div>
      )}

      {error && (
        <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
          Could not load contracts: {error}
          <button type="button" onClick={fetchContracts} className="ml-3 text-teal-600 hover:text-teal-800 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && filtered.length === 0 && (
        <div className="text-center py-12">
          <DocumentTextIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No contracts found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(statusFilter || search) ? 'Try adjusting your filters.' : 'Contracts will appear here once they are created.'}
          </p>
        </div>
      )}

      {!loading && !error && filtered.length > 0 && (
        <div className="space-y-3">
          {filtered.map((contract) => {
            const meta = STATUS_META[contract.status] || STATUS_META.active;
            const tenantName = contract.tenants?.name || 'Unknown Institution';
            return (
              <div key={contract.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-teal-50 text-teal-600">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800 flex items-center gap-1">
                      <CalendarIcon className="w-3 h-3" />
                      {contract.start_date ? dayjs(contract.start_date).format('MMM D, YYYY') : '—'} → {contract.end_date ? dayjs(contract.end_date).format('MMM D, YYYY') : '—'}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-4">
                  <div className="text-right">
                    <div className="text-xs text-gray-800">ARR</div>
                    <div className="text-sm font-semibold text-gray-900">${Number(contract.arr || 0).toLocaleString()}</div>
                  </div>
                  <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${meta.color}`}>
                    {meta.label}
                  </span>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
