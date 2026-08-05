/**
 * QBRSessions.jsx
 *
 * QBR (Quarterly Business Review) sessions view for the customer_success_manager role.
 * Shows scheduled/completed/cancelled/rescheduled QBR sessions per tenant.
 *
 * Route: /customer-success/qbrs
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
  ClipboardDocumentListIcon,
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  HeartIcon,
  ChartBarSquareIcon,
  DocumentCheckIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_META = {
  scheduled: { label: 'Scheduled', color: 'bg-slate-100 text-slate-800' },
  completed: { label: 'Completed', color: 'bg-slate-100 text-slate-800' },
  cancelled: { label: 'Cancelled', color: 'bg-gray-100 text-gray-700' },
  rescheduled: { label: 'Rescheduled', color: 'bg-slate-200 text-slate-800' },
};

export default function QBRSessions() {
  const [sessions, setSessions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [search, setSearch] = useState('');

  const fetchSessions = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('qbr_sessions')
        .select(`
          id, tenant_id, scheduled_at, status, notes, action_items, created_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('scheduled_at', { ascending: false })
        .limit(100);

      if (statusFilter) query = query.eq('status', statusFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setSessions(data || []);
    } catch (err) {
      logger.error('QBRSessions fetch error:', err);
      setError(err.message || 'Failed to load QBR sessions');
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  React.useEffect(() => {
    fetchSessions();
  }, [fetchSessions]);

  const filtered = useMemo(() => {
    if (!search) return sessions;
    const q = search.toLowerCase();
    return sessions.filter((s) => {
      const tenantName = s.tenants?.name || '';
      return tenantName.toLowerCase().includes(q) || (s.notes || '').toLowerCase().includes(q);
    });
  }, [sessions, search]);

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <Link to="/customer-success" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-700">
          <ArrowLeftIcon className="w-4 h-4" />
          Dashboard
        </Link>
        <h1 className="text-xl font-semibold text-gray-900">QBR Sessions</h1>
      </div>

      {/* Cross-module navigation */}
      <div className="flex flex-wrap gap-2 text-xs">
        <Link to="/customer-success/health" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <HeartIcon className="w-3.5 h-3.5" /> Institution Health
        </Link>
        <Link to="/customer-success/renewals" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <DocumentCheckIcon className="w-3.5 h-3.5" /> Renewals
        </Link>
        <Link to="/customer-success/engagement" className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 hover:bg-slate-200">
          <ChartBarSquareIcon className="w-3.5 h-3.5" /> Engagement
        </Link>
      </div>

      {/* Summary card */}
      <div className="rounded-xl bg-white shadow-sm border border-slate-200 p-4 flex items-center gap-4">
        <div className="flex items-center justify-center w-10 h-10 rounded-lg bg-slate-100">
          <CalendarIcon className="w-5 h-5 bg-slate-700" />
        </div>
        <div>
          <p className="text-xs text-gray-800">Total Sessions</p>
          <p className="text-lg font-semibold text-gray-900">{sessions.length}</p>
        </div>
        <div className="h-8 w-px bg-slate-200" />
        <div>
          <p className="text-xs text-gray-800">Upcoming</p>
          <p className="text-lg font-semibold text-gray-900">
            {sessions.filter((s) => s.status === 'scheduled').length}
          </p>
        </div>
        <div className="h-8 w-px bg-slate-200" />
        <div>
          <p className="text-xs text-gray-800">Completed</p>
          <p className="text-lg font-semibold text-gray-900">
            {sessions.filter((s) => s.status === 'completed').length}
          </p>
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
          aria-label="Search QBR sessions"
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
        <span className="ml-auto text-xs text-gray-800">{filtered.length} of {sessions.length}</span>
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
          Could not load QBR sessions: {error}
          <button type="button" onClick={fetchSessions} className="ml-3 text-slate-700 hover:text-slate-900 font-medium">Retry</button>
        </div>
      )}

      {!loading && !error && filtered.length === 0 && (
        <div className="text-center py-12">
          <ClipboardDocumentListIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No QBR sessions found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(statusFilter || search) ? 'Try adjusting your filters.' : 'QBR sessions will appear here once they are scheduled.'}
          </p>
        </div>
      )}

      {!loading && !error && filtered.length > 0 && (
        <div className="space-y-3">
          {filtered.map((session) => {
            const meta = STATUS_META[session.status] || STATUS_META.scheduled;
            const tenantName = session.tenants?.name || 'Unknown Institution';
            const actionItemCount = Array.isArray(session.action_items) ? session.action_items.length : 0;
            return (
              <div key={session.id} className="flex items-center justify-between p-4 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-lg bg-slate-100 text-slate-700">
                    <BuildingOffice2Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-sm font-medium text-gray-900">{tenantName}</div>
                    <div className="text-xs text-gray-800 flex items-center gap-1">
                      <CalendarIcon className="w-3 h-3" />
                      {session.scheduled_at ? dayjs(session.scheduled_at).format('MMM D, YYYY • h:mm A') : '—'}
                    </div>
                    {session.notes && (
                      <div className="text-xs text-gray-800 mt-1 line-clamp-1">
                        {session.notes}
                      </div>
                    )}
                  </div>
                </div>
                <div className="flex items-center gap-4">
                  <div className="text-right">
                    <div className="text-xs text-gray-800">Action Items</div>
                    <div className="text-sm font-semibold text-gray-900">{actionItemCount}</div>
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
