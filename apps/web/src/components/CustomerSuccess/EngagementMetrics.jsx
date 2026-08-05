/**
 * EngagementMetrics.jsx
 *
 * Engagement metrics view for the customer_success_manager role.
 * Shows active_users, sessions, feature_usage, and api_calls per tenant.
 *
 * Route: /customer-success/engagement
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
  ChartBarSquareIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  HeartIcon,
  ClipboardDocumentListIcon,
  DocumentCheckIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const METRIC_TYPE_LABELS = {
  active_users: 'Active Users',
  sessions: 'Sessions',
  feature_usage: 'Feature Usage',
  api_calls: 'API Calls',
};

export default function EngagementMetrics() {
  const [metrics, setMetrics] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [metricFilter, setMetricFilter] = useState('');
  const [search, setSearch] = useState('');

  const fetchMetrics = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('engagement_metrics')
        .select(`
          id, tenant_id, metric_type, value, recorded_at, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('recorded_at', { ascending: false })
        .limit(100);

      if (metricFilter) query = query.eq('metric_type', metricFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setMetrics(data || []);
    } catch (err) {
      logger.error('EngagementMetrics fetch error:', err);
      setError(err.message || 'Failed to load engagement metrics');
    } finally {
      setLoading(false);
    }
  }, [metricFilter]);

  React.useEffect(() => {
    fetchMetrics();
  }, [fetchMetrics]);

  const filtered = useMemo(() => {
    if (!search) return metrics;
    const q = search.toLowerCase();
    return metrics.filter((m) => {
      const tenantName = m.tenants?.name || '';
      return tenantName.toLowerCase().includes(q);
    });
  }, [metrics, search]);

  const totalActiveUsers = useMemo(() => {
    return filtered
      .filter((m) => m.metric_type === 'active_users')
      .reduce((sum, m) => sum + (Number(m.value) || 0), 0);
  }, [filtered]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/customer-success" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-700">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">Engagement Metrics</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/customer-success/health" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <HeartIcon className="w-3.5 h-3.5" /> Institution Health
        </Link>
        <Link to="/customer-success/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <DocumentCheckIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/customer-success/qbrs" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <ClipboardDocumentListIcon className="w-3.5 h-3.5" /> QBR Sessions
        </Link>
      </div>

      {/* Summary */}
      <div className="flex items-center gap-4 p-4 rounded-xl bg-white shadow-sm border border-slate-200">
        <div className="p-3 rounded-lg bg-slate-800 text-white">
          <ChartBarSquareIcon className="w-6 h-6" />
        </div>
        <div>
          <div className="text-sm text-slate-800 font-medium">Total Active Users (All Institutions)</div>
          <div className="text-2xl font-semibold text-slate-900">{totalActiveUsers.toLocaleString()}</div>
        </div>
        <div className="ml-auto text-sm text-slate-800">
          {filtered.length} metric{filtered.length !== 1 ? 's' : ''}
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={metricFilter}
          onChange={(e) => setMetricFilter(e.target.value)}
          aria-label="Filter by metric type"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500"
        >
          <option value="">All metric types</option>
          {Object.entries(METRIC_TYPE_LABELS).map(([k, v]) => (
            <option key={k} value={k}>{v}</option>
          ))}
        </select>
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search tenant name…"
          aria-label="Search engagement metrics"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-teal-500 min-w-[200px]"
        />
        {(metricFilter || search) && (
          <button
            type="button"
            onClick={() => { setMetricFilter(''); setSearch(''); }}
            className="text-xs text-gray-800 hover:text-red-600"
          >
            Clear filters
          </button>
        )}
        <span className="ml-auto text-xs text-gray-800">{filtered.length} of {metrics.length}</span>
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
          Could not load engagement metrics: {error}
          <button type="button" onClick={fetchMetrics} className="ml-3 text-slate-700 hover:text-slate-900 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && filtered.length === 0 && (
        <div className="text-center py-12">
          <ChartBarSquareIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No engagement metrics found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(metricFilter || search) ? 'Try adjusting your filters.' : 'Engagement metrics will appear here once they are recorded.'}
          </p>
        </div>
      )}

      {!loading && !error && filtered.length > 0 && (
        <div className="space-y-3">
          {filtered.map((metric) => {
            const tenantName = metric.tenants?.name || 'Unknown Institution';
            const metricLabel = METRIC_TYPE_LABELS[metric.metric_type] || metric.metric_type;
            return (
              <div key={metric.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800 flex items-center gap-1">
                      <CalendarIcon className="w-3 h-3" />
                      {metric.recorded_at ? dayjs(metric.recorded_at).format('MMM D, YYYY') : '—'}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-4">
                  <div className="text-right">
                    <div className="text-xs text-gray-800">{metricLabel}</div>
                    <div className="text-sm font-semibold text-gray-900">{Number(metric.value || 0).toLocaleString()}</div>
                  </div>
                  <span className="inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium bg-slate-200 text-slate-800">
                    {metricLabel}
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
