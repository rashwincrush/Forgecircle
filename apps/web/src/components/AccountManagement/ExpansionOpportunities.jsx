/**
 * ExpansionOpportunities.jsx
 *
 * Expansion opportunities view for the account_manager role.
 * Shows upsell/cross-sell/addon/tier_upgrade opportunities per tenant.
 *
 * Route: /account-management/expansion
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
  RocketLaunchIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  DocumentCheckIcon,
  DocumentTextIcon,
  ChartBarSquareIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_META = {
  identified: { label: 'Identified', color: 'bg-blue-100 text-blue-800' },
  qualified: { label: 'Qualified', color: 'bg-slate-100 text-slate-800' },
  proposed: { label: 'Proposed', color: 'bg-violet-100 text-violet-800' },
  won: { label: 'Won', color: 'bg-green-100 text-green-800' },
  lost: { label: 'Lost', color: 'bg-red-100 text-red-800' },
};

const TYPE_LABELS = {
  upsell: 'Upsell',
  cross_sell: 'Cross-sell',
  addon: 'Add-on',
  tier_upgrade: 'Tier Upgrade',
};

export default function ExpansionOpportunities() {
  const [opportunities, setOpportunities] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [search, setSearch] = useState('');

  const fetchOpportunities = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('expansion_opportunities')
        .select(`
          id, tenant_id, type, estimated_value, status, notes, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('created_at', { ascending: false })
        .limit(100);

      if (statusFilter) query = query.eq('status', statusFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setOpportunities(data || []);
    } catch (err) {
      logger.error('ExpansionOpportunities fetch error:', err);
      setError(err.message || 'Failed to load expansion opportunities');
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  React.useEffect(() => {
    fetchOpportunities();
  }, [fetchOpportunities]);

  const filtered = useMemo(() => {
    if (!search) return opportunities;
    const q = search.toLowerCase();
    return opportunities.filter((o) => {
      const tenantName = o.tenants?.name || '';
      return tenantName.toLowerCase().includes(q) || (o.notes || '').toLowerCase().includes(q);
    });
  }, [opportunities, search]);

  const totalValue = useMemo(() => {
    return filtered.reduce((sum, o) => sum + (Number(o.estimated_value) || 0), 0);
  }, [filtered]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/account-management" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Expansion Opportunities</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/account-management/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <DocumentCheckIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/account-management/contracts" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <DocumentTextIcon className="w-3.5 h-3.5" /> Contracts
        </Link>
        <Link to="/account-management/nrr" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-600 hover:bg-slate-200">
          <ChartBarSquareIcon className="w-3.5 h-3.5" /> NRR
        </Link>
      </div>

      {/* Summary */}
      <div className="flex items-center gap-4 p-4 rounded-xl bg-white shadow-sm border border-slate-200">
        <div className="p-3 rounded-lg bg-violet-600 text-white">
          <RocketLaunchIcon className="w-6 h-6" />
        </div>
        <div>
          <div className="text-sm text-slate-800 font-medium">Total Pipeline Value</div>
          <div className="text-2xl font-semibold text-slate-900">${totalValue.toLocaleString()}</div>
        </div>
        <div className="ml-auto text-sm text-slate-800">
          {filtered.length} opportunity{filtered.length !== 1 ? 'ies' : ''}
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          aria-label="Filter by status"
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
          placeholder="Search tenant or notes…"
          aria-label="Search opportunities"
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
          Could not load expansion opportunities: {error}
          <button type="button" onClick={fetchOpportunities} className="ml-3 text-teal-600 hover:text-teal-800 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && filtered.length === 0 && (
        <div className="text-center py-12">
          <RocketLaunchIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No expansion opportunities</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(statusFilter || search) ? 'Try adjusting your filters.' : 'Opportunities will appear here once they are identified.'}
          </p>
        </div>
      )}

      {!loading && !error && filtered.length > 0 && (
        <div className="space-y-3">
          {filtered.map((opp) => {
            const meta = STATUS_META[opp.status] || STATUS_META.identified;
            const tenantName = opp.tenants?.name || 'Unknown Institution';
            return (
              <div key={opp.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-violet-50 text-violet-600">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800">
                      {TYPE_LABELS[opp.type] || opp.type}
                      {opp.notes && <span className="ml-2">— {opp.notes}</span>}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-4">
                  <div className="text-right">
                    <div className="text-xs text-gray-800">Est. Value</div>
                    <div className="text-sm font-semibold text-gray-900">${Number(opp.estimated_value || 0).toLocaleString()}</div>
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
