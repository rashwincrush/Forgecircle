/**
 * NRRSnapshots.jsx
 *
 * Net Revenue Retention snapshots view for the account_manager role.
 * Shows NRR percentage per tenant per period with starting/ending ARR.
 *
 * Route: /account-management/nrr
 * Permission: platform.tenants.manage.am
 *
 * FSRD Batch 4 — Built 2026-08-01.
 */

import React, { useState, useCallback, useMemo } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  ChartBarSquareIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  DocumentCheckIcon,
  RocketLaunchIcon,
  DocumentTextIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

function nrrColorClass(nrr) {
  if (nrr >= 100) return 'text-green-600';
  if (nrr >= 90) return 'text-slate-600';
  return 'text-red-600';
}

function nrrBadgeClass(nrr) {
  if (nrr >= 100) return 'bg-green-100 text-green-800';
  if (nrr >= 90) return 'bg-slate-100 text-slate-800';
  return 'bg-red-100 text-red-800';
}

export default function NRRSnapshots() {
  const [snapshots, setSnapshots] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [periodFilter, setPeriodFilter] = useState('');
  const [search, setSearch] = useState('');

  const fetchSnapshots = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('nrr_snapshots')
        .select(`
          id, tenant_id, period, starting_arr, ending_arr, nrr_percentage, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('period', { ascending: false })
        .limit(100);

      if (periodFilter) query = query.eq('period', periodFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setSnapshots(data || []);
    } catch (err) {
      logger.error('NRRSnapshots fetch error:', err);
      setError(err.message || 'Failed to load NRR snapshots');
    } finally {
      setLoading(false);
    }
  }, [periodFilter]);

  React.useEffect(() => {
    fetchSnapshots();
  }, [fetchSnapshots]);

  const filtered = useMemo(() => {
    if (!search) return snapshots;
    const q = search.toLowerCase();
    return snapshots.filter((s) => {
      const tenantName = s.tenants?.name || '';
      return tenantName.toLowerCase().includes(q);
    });
  }, [snapshots, search]);

  const periods = useMemo(() => {
    const set = new Set(snapshots.map((s) => s.period).filter(Boolean));
    return Array.from(set).sort().reverse();
  }, [snapshots]);

  const avgNrr = useMemo(() => {
    if (filtered.length === 0) return 0;
    const sum = filtered.reduce((acc, s) => acc + (Number(s.nrr_percentage) || 0), 0);
    return sum / filtered.length;
  }, [filtered]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/account-management" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">NRR Snapshots</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/account-management/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <DocumentCheckIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/account-management/expansion" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <RocketLaunchIcon className="w-3.5 h-3.5" /> Expansion
        </Link>
        <Link to="/account-management/contracts" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <DocumentTextIcon className="w-3.5 h-3.5" /> Contracts
        </Link>
      </div>

      {/* Summary */}
      <div className="flex items-center gap-4 p-4 rounded-xl bg-white shadow-sm border border-slate-200">
        <div className="p-3 rounded-lg bg-teal-600 text-white">
          <ChartBarSquareIcon className="w-6 h-6" />
        </div>
        <div>
          <div className="text-sm text-slate-800 font-medium">Average NRR (All Institutions)</div>
          <div className={`text-2xl font-semibold ${nrrColorClass(avgNrr)}`}>{avgNrr.toFixed(1)}%</div>
        </div>
        <div className="ml-auto text-sm text-slate-800">
          {filtered.length} snapshot{filtered.length !== 1 ? 's' : ''}
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={periodFilter}
          onChange={(e) => setPeriodFilter(e.target.value)}
          aria-label="Filter by period"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500"
        >
          <option value="">All periods</option>
          {periods.map((p) => (
            <option key={p} value={p}>{p}</option>
          ))}
        </select>
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search tenant name…"
          aria-label="Search NRR snapshots"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
        />
        {(periodFilter || search) && (
          <button
            type="button"
            onClick={() => { setPeriodFilter(''); setSearch(''); }}
            className="text-xs text-gray-800 hover:text-red-600"
          >
            Clear filters
          </button>
        )}
        <span className="ml-auto text-xs text-gray-800">{filtered.length} of {snapshots.length}</span>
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
          Could not load NRR snapshots: {error}
          <button type="button" onClick={fetchSnapshots} className="ml-3 text-teal-600 hover:text-teal-800 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && filtered.length === 0 && (
        <div className="text-center py-12">
          <ChartBarSquareIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No NRR snapshots found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(periodFilter || search) ? 'Try adjusting your filters.' : 'NRR snapshots will appear here once they are recorded.'}
          </p>
        </div>
      )}

      {!loading && !error && filtered.length > 0 && (
        <div className="overflow-x-auto rounded-xl bg-white shadow-sm border border-slate-200">
          <table className="min-w-full divide-y divide-slate-200">
            <thead className="bg-slate-50">
              <tr>
                <th scope="col" className="px-4 py-3 text-left text-xs font-semibold text-slate-600">Institution</th>
                <th scope="col" className="px-4 py-3 text-left text-xs font-semibold text-slate-600">Period</th>
                <th scope="col" className="px-4 py-3 text-right text-xs font-semibold text-slate-600">Starting ARR</th>
                <th scope="col" className="px-4 py-3 text-right text-xs font-semibold text-slate-600">Ending ARR</th>
                <th scope="col" className="px-4 py-3 text-right text-xs font-semibold text-slate-600">NRR</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filtered.map((snap) => {
                const tenantName = snap.tenants?.name || 'Unknown Institution';
                const nrr = Number(snap.nrr_percentage) || 0;
                return (
                  <tr key={snap.id} className="hover:bg-slate-50 transition-colors">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        <BuildingOffice2Icon className="w-4 h-4 text-slate-400" />
                        <span className="text-sm font-medium text-gray-900">{tenantName}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3 text-sm text-gray-600">{snap.period || '—'}</td>
                    <td className="px-4 py-3 text-right text-sm text-gray-900">${Number(snap.starting_arr || 0).toLocaleString()}</td>
                    <td className="px-4 py-3 text-right text-sm text-gray-900">${Number(snap.ending_arr || 0).toLocaleString()}</td>
                    <td className="px-4 py-3 text-right">
                      <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${nrrBadgeClass(nrr)}`}>
                        {nrr.toFixed(1)}%
                      </span>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
