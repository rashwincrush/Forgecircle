/**
 * TenantHealthPage.jsx
 *
 * Tenant health scores for the customer_success_manager role.
 * Shows health indicators per tenant: active users, engagement, last activity.
 *
 * Route: /customer-success/health
 * Permission: platform.tenants.manage.csm
 *
 * FSRD Batch 3 — Built 2026-08-01.
 */

import React, { useState, useCallback, useMemo } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  HeartIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  CalendarIcon,
  ClipboardDocumentListIcon,
  ChartBarSquareIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

export default function TenantHealthPage() {
  const [healthData, setHealthData] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [scoreFilter, setScoreFilter] = useState('');

  const filteredHealth = useMemo(() => {
    let result = healthData;
    if (scoreFilter === 'healthy') result = result.filter((h) => h.score >= 70);
    else if (scoreFilter === 'at_risk') result = result.filter((h) => h.score < 50);
    else if (scoreFilter === 'watch') result = result.filter((h) => h.score >= 50 && h.score < 70);
    if (search) {
      const q = search.toLowerCase();
      result = result.filter((h) => h.tenants?.name?.toLowerCase().includes(q));
    }
    return result;
  }, [healthData, search, scoreFilter]);

  const fetchHealth = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { data, error: fetchError } = await supabase
        .from('tenant_health_scores')
        .select(`
          id, tenant_id, score, components, calculated_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('calculated_at', { ascending: false })
        .limit(50);

      if (fetchError) throw fetchError;
      setHealthData(data || []);
    } catch (err) {
      logger.error('TenantHealthPage fetch error:', err);
      setError(err.message || 'Failed to load tenant health data');
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    fetchHealth();
  }, [fetchHealth]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/customer-success" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-700">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Institution Health</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/customer-success/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <CalendarIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/customer-success/qbrs" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <ClipboardDocumentListIcon className="w-3.5 h-3.5" /> QBR Sessions
        </Link>
        <Link to="/customer-success/engagement" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <ChartBarSquareIcon className="w-3.5 h-3.5" /> Engagement
        </Link>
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
          Could not load tenant health: {error}
          <button type="button" onClick={fetchHealth} className="ml-3 text-slate-700 hover:text-slate-900 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && healthData.length === 0 && (
        <div className="text-center py-12">
          <HeartIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No health scores recorded</h3>
          <p className="mt-1 text-sm text-gray-800">Institution health scores will appear here once they are calculated.</p>
        </div>
      )}

      {!loading && !error && healthData.length > 0 && (
        <div className="space-y-3">
          <div className="flex flex-wrap gap-2 items-center">
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search tenant…"
              aria-label="Search tenants"
              className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
            />
            <select
              value={scoreFilter}
              onChange={(e) => setScoreFilter(e.target.value)}
              aria-label="Filter by health score"
              className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500"
            >
              <option value="">All scores</option>
              <option value="healthy">Healthy (≥70)</option>
              <option value="watch">Watch (50-69)</option>
              <option value="at_risk">At-Risk (&lt;50)</option>
            </select>
            {(search || scoreFilter) && (
              <button type="button" onClick={() => { setSearch(''); setScoreFilter(''); }} className="text-xs text-gray-800 hover:text-red-600">
                Clear filters
              </button>
            )}
            <span className="ml-auto text-xs text-gray-800">{filteredHealth.length} of {healthData.length}</span>
          </div>
          {filteredHealth.length === 0 ? (
            <div className="text-center py-8">
              <p className="text-sm text-gray-800">No tenants match your filters.</p>
            </div>
          ) : (
          filteredHealth.map((entry) => {
            const score = entry.score || 0;
            const isHealthy = score >= 70;
            const isAtRisk = score < 50;
            const tenantName = entry.tenants?.name || 'Unknown Institution';
            const tenantStatus = entry.tenants?.status || 'unknown';
            const scoreColor = isHealthy ? 'text-green-600' : isAtRisk ? 'text-red-600' : 'text-slate-600';
            const iconBg = isHealthy ? 'bg-slate-100 text-slate-700' : isAtRisk ? 'bg-slate-100 text-slate-700' : 'bg-slate-100 text-slate-700';
            return (
              <div key={entry.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className={`p-2.5 rounded-lg ${iconBg}`}>
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800">Calculated {dayjs(entry.calculated_at).fromNow()}</div>
                  </div>
                </div>
                <div className="flex items-center gap-4">
                  <div className="text-right">
                    <div className="text-xs text-gray-800">Health Score</div>
                    <div className={`text-lg font-bold ${scoreColor}`}>{score}</div>
                  </div>
                  <div className="text-right">
                    <div className="text-xs text-gray-800">Institution Status</div>
                    <div className="text-sm font-medium text-gray-900">{tenantStatus}</div>
                  </div>
                  {isHealthy ? (
                    <CheckCircleIcon className="w-5 h-5 text-green-500" />
                  ) : (
                    <ExclamationTriangleIcon className="w-5 h-5 text-slate-500" />
                  )}
                </div>
              </div>
            );
          })
          )}
        </div>
      )}
    </div>
  );
}
