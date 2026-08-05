/**
 * RenewalsPipeline.jsx
 *
 * Renewals pipeline view for CSM and AM roles.
 * Shows tenants with upcoming renewal dates and contract status.
 *
 * Route: /customer-success/renewals, /account-management/renewals
 * Permission: platform.tenants.manage.am
 *
 * FSRD Batch 3-4 — Built 2026-08-01.
 */

import React, { useState, useCallback, useMemo } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  DocumentCheckIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  MagnifyingGlassIcon,
  XCircleIcon,
  HeartIcon,
  ClipboardDocumentListIcon,
  ChartBarSquareIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_OPTIONS = ['upcoming', 'in_review', 'renewed', 'churned'];

export default function RenewalsPipeline() {
  const location = useLocation();
  const isAMContext = location.pathname.startsWith('/account-management');
  const homePath = isAMContext ? '/account-management' : '/customer-success';
  const [renewals, setRenewals] = useState([]);
  const [healthScores, setHealthScores] = useState({});
  const [contracts, setContracts] = useState({});
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');

  const fetchRenewals = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('renewal_cycles')
        .select(`
          id, tenant_id, status, renewal_date, arr, notes, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('renewal_date', { ascending: true })
        .limit(50);

      if (statusFilter) query = query.eq('status', statusFilter);

      const { data, error: fetchError } = await query;

      if (fetchError) throw fetchError;
      setRenewals(data || []);

      // Role-aware enrichment: CSM sees health scores, AM sees contract data (K4 fix)
      // Reverse-audit fix: log errors from enrichment queries instead of silently swallowing
      const tenantIds = (data || []).map((r) => r.tenant_id).filter(Boolean);
      if (tenantIds.length > 0) {
        if (!isAMContext) {
          // CSM context: fetch health scores for these tenants
          const { data: healthData, error: healthError } = await supabase
            .from('tenant_health_scores')
            .select('id, tenant_id, score, calculated_at')
            .in('tenant_id', tenantIds)
            .order('calculated_at', { ascending: false });
          if (healthError) {
            logger.warn('RenewalsPipeline: health score enrichment failed (graceful degradation):', healthError);
          }
          const healthMap = {};
          (healthData || []).forEach((h) => {
            if (!healthMap[h.tenant_id]) healthMap[h.tenant_id] = h;
          });
          setHealthScores(healthMap);
        } else {
          // AM context: fetch contract data for these tenants
          const { data: contractData, error: contractError } = await supabase
            .from('contract_cycles')
            .select('id, tenant_id, status, start_date, end_date, arr, terms')
            .in('tenant_id', tenantIds)
            .order('end_date', { ascending: true });
          if (contractError) {
            logger.warn('RenewalsPipeline: contract enrichment failed (graceful degradation):', contractError);
          }
          const contractMap = {};
          (contractData || []).forEach((c) => {
            if (!contractMap[c.tenant_id]) contractMap[c.tenant_id] = c;
          });
          setContracts(contractMap);
        }
      }
    } catch (err) {
      logger.error('RenewalsPipeline fetch error:', err);
      setError(err.message || 'Failed to load renewals data');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, isAMContext]);

  React.useEffect(() => {
    fetchRenewals();
  }, [fetchRenewals]);

  const filteredRenewals = useMemo(() => {
    if (!search) return renewals;
    const q = search.toLowerCase();
    return renewals.filter((r) =>
      r.tenants?.name?.toLowerCase().includes(q) ||
      r.tenants?.slug?.toLowerCase().includes(q) ||
      r.notes?.toLowerCase().includes(q)
    );
  }, [renewals, search]);

  const hasFilters = search || statusFilter;

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to={homePath} className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Renewals Pipeline</h1>
      </div>

      {/* Cross-module navigation (role-aware) */}
      {homePath === '/customer-success' && (
        <div className="flex flex-wrap gap-2 text-xs">
          <Link to="/customer-success/health" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <HeartIcon className="w-3.5 h-3.5" /> Institution Health
          </Link>
          <Link to="/customer-success/qbrs" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <ClipboardDocumentListIcon className="w-3.5 h-3.5" /> QBR Sessions
          </Link>
          <Link to="/customer-success/engagement" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <ChartBarSquareIcon className="w-3.5 h-3.5" /> Engagement
          </Link>
        </div>
      )}
      {isAMContext && (
        <div className="flex flex-wrap gap-2 text-xs">
          <Link to="/account-management/expansion" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <ChartBarSquareIcon className="w-3.5 h-3.5" /> Expansion
          </Link>
          <Link to="/account-management/contracts" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <DocumentCheckIcon className="w-3.5 h-3.5" /> Contracts
          </Link>
          <Link to="/account-management/nrr" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
            <ChartBarSquareIcon className="w-3.5 h-3.5" /> NRR
          </Link>
        </div>
      )}

      {loading && (
        <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
          <div className="h-16 bg-gray-200 rounded w-full" />
        </div>
      )}

      {error && (
        <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
          Could not load renewals: {error}
          <button type="button" onClick={fetchRenewals} className="ml-3 text-teal-600 hover:text-teal-800 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && (
        <div className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1">
            <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              placeholder="Search by tenant or notes..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              aria-label="Search renewals"
              className="w-full pl-9 pr-3 py-2 text-sm border border-slate-200 rounded-lg focus:ring-2 focus:ring-teal-500 focus:border-transparent"
            />
          </div>
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            aria-label="Filter by status"
            className="px-3 py-2 text-sm border border-slate-200 rounded-lg focus:ring-2 focus:ring-teal-500 focus:border-transparent"
          >
            <option value="">All statuses</option>
            {STATUS_OPTIONS.map((s) => (
              <option key={s} value={s}>{s.replace('_', ' ')}</option>
            ))}
          </select>
          {hasFilters && (
            <button
              type="button"
              onClick={() => { setSearch(''); setStatusFilter(''); }}
              className="inline-flex items-center gap-1 px-3 py-2 text-sm text-gray-800 hover:text-gray-800"
            >
              <XCircleIcon className="w-4 h-4" />
              Clear
            </button>
          )}
        </div>
      )}

      {!loading && !error && filteredRenewals.length === 0 && (
        <div className="text-center py-12">
          <DocumentCheckIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">
            {hasFilters ? 'No renewals match your filters' : 'No renewals in pipeline'}
          </h3>
          <p className="mt-1 text-sm text-gray-800">
            {hasFilters ? 'Try adjusting your search or filter.' : 'Renewals will appear here as contract end dates approach.'}
          </p>
        </div>
      )}

      {!loading && !error && filteredRenewals.length > 0 && (
        <div className="space-y-3">
          <div className="text-xs text-gray-800">{filteredRenewals.length} of {renewals.length} renewals</div>
          {filteredRenewals.map((entry) => {
            const tenantName = entry.tenants?.name || 'Unknown Institution';
            const statusColor = entry.status === 'renewed' ? 'bg-slate-100 text-slate-800'
              : entry.status === 'churned' ? 'bg-slate-200 text-slate-900'
              : entry.status === 'in_review' ? 'bg-slate-200 text-slate-800'
              : 'bg-slate-100 text-slate-800';
            const health = healthScores[entry.tenant_id];
            const contract = contracts[entry.tenant_id];
            return (
              <div key={entry.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800 flex items-center gap-1">
                      <CalendarIcon className="w-3 h-3" />
                      {entry.renewal_date ? dayjs(entry.renewal_date).format('MMM D, YYYY') : 'No date set'}
                      {entry.arr && <span className="ml-2 font-medium text-gray-800">${Number(entry.arr).toLocaleString()}</span>}
                    </div>
                    {/* Role-aware enrichment (K4 fix): CSM sees health score, AM sees contract end date */}
                    {!isAMContext && health && (
                      <div className="text-xs text-slate-600 mt-0.5">
                        Health: <span className={health.score >= 70 ? 'text-green-600 font-medium' : health.score < 50 ? 'text-red-600 font-medium' : 'text-slate-700 font-medium'}>{health.score}</span>
                      </div>
                    )}
                    {isAMContext && contract && (
                      <div className="text-xs text-slate-600 mt-0.5">
                        Contract ends: {contract.end_date ? dayjs(contract.end_date).format('MMM D, YYYY') : '—'}
                      </div>
                    )}
                  </div>
                </div>
                <div className="flex items-center gap-3">
                  <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${statusColor}`}>
                    {entry.status}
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
