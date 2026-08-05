/**
 * OnboardingQueue.jsx
 *
 * Full onboarding queue for the implementation_officer role.
 * Shows all onboarding sessions with filters, search, and pagination.
 *
 * Route: /implementation/onboarding
 * Permission: platform.tenants.manage.io
 *
 * FSRD Batch 2 — Built 2026-08-01.
 */

import React, { useState, useMemo, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  ClipboardDocumentCheckIcon,
  BuildingOffice2Icon,
  ArrowLeftIcon,
  ExclamationTriangleIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_META = {
  in_progress: { label: 'In Progress', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-500' },
  completed: { label: 'Completed', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-700' },
  failed: { label: 'Failed', color: 'bg-slate-200 text-slate-900', dot: 'bg-slate-900' },
  abandoned: { label: 'Abandoned', color: 'bg-gray-100 text-gray-800', dot: 'bg-slate-400' },
};

const STEP_LABELS = {
  welcome: 'Welcome',
  tenant_setup: 'Institution Setup',
  admin_account: 'Admin Account',
  branding: 'Branding',
  features: 'Feature Configuration',
  review: 'Review',
  complete: 'Complete',
};

const PAGE_SIZES = [25, 50, 100];

export default function OnboardingQueue() {
  const [sessions, setSessions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [search, setSearch] = useState('');
  const [limit, setLimit] = useState(50);
  const [offset, setOffset] = useState(0);

  const fetchSessions = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('onboarding_sessions')
        .select(`
          id,
          tenant_id,
          current_step,
          step_state,
          status,
          started_at,
          completed_at,
          last_advanced_at,
          tenants:tenant_id ( id, name, slug, status )
        `)
        .order('updated_at', { ascending: false })
        .range(offset, offset + limit - 1);

      if (statusFilter) query = query.eq('status', statusFilter);

      const { data, error: fetchError } = await query;
      if (fetchError) throw fetchError;
      setSessions(data || []);
    } catch (err) {
      logger.error('OnboardingQueue fetch error:', err);
      setError(err.message || 'Failed to load onboarding sessions');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, limit, offset]);

  React.useEffect(() => {
    fetchSessions();
  }, [fetchSessions]);

  const filteredSessions = useMemo(() => {
    if (!search) return sessions;
    const q = search.toLowerCase();
    return sessions.filter((s) => {
      const tenantName = s.tenants?.name || '';
      return tenantName.toLowerCase().includes(q) || s.current_step.toLowerCase().includes(q);
    });
  }, [sessions, search]);

  const hasPrev = offset > 0;
  const hasNext = sessions.length === limit;

  const handleClearFilters = () => {
    setStatusFilter('');
    setSearch('');
    setOffset(0);
  };

  return (
    <div className="max-w-7xl mx-auto p-4 sm:p-6 space-y-4">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div className="flex items-center gap-3">
          <Link
            to="/implementation"
            className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800"
          >
            <ArrowLeftIcon className="w-4 h-4" />
            Dashboard
          </Link>
          <h1 className="text-xl font-semibold text-gray-900">Onboarding Queue</h1>
        </div>
        <button
          type="button"
          onClick={fetchSessions}
          className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-slate-500"
        >
          Refresh
        </button>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={statusFilter}
          onChange={(e) => { setStatusFilter(e.target.value); setOffset(0); }}
          aria-label="Filter by session status"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-slate-500"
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
          placeholder="Search tenant name, step…"
          aria-label="Search onboarding sessions"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-slate-500 min-w-[200px]"
        />
        <select
          value={limit}
          onChange={(e) => { setLimit(Number(e.target.value)); setOffset(0); }}
          aria-label="Select page size"
          className="rounded-md border-gray-300 text-xs focus:border-teal-500 focus:ring-slate-500"
          title="Page size"
        >
          {PAGE_SIZES.map((n) => (
            <option key={n} value={n}>{n} / page</option>
          ))}
        </select>
        {(statusFilter || search) && (
          <button
            type="button"
            onClick={handleClearFilters}
            className="text-xs text-gray-800 hover:text-slate-800"
          >
            Clear filters
          </button>
        )}
      </div>

      {/* Loading */}
      {loading && (
        <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
          <div className="h-12 bg-gray-200 rounded w-full" />
          <div className="h-12 bg-gray-200 rounded w-full" />
          <div className="h-12 bg-gray-200 rounded w-full" />
        </div>
      )}

      {/* Error */}
      {error && (
        <div className="space-y-3">
          <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
            Could not load onboarding sessions: {error}
          </div>
          <button
            type="button"
            onClick={fetchSessions}
            className="text-sm text-slate-800 hover:text-slate-900 font-medium"
          >
            Retry
          </button>
        </div>
      )}

      {/* Empty state */}
      {!loading && !error && filteredSessions.length === 0 && (
        <div className="text-center py-12">
          <ClipboardDocumentCheckIcon className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">No onboarding sessions found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(statusFilter || search)
              ? 'Try adjusting your filters or search terms.'
              : 'When tenants are provisioned, their onboarding sessions will appear here.'}
          </p>
          {(statusFilter || search) && (
            <button
              type="button"
              onClick={handleClearFilters}
              className="mt-4 inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50"
            >
              Clear filters
            </button>
          )}
        </div>
      )}

      {/* Table */}
      {!loading && !error && filteredSessions.length > 0 && (
        <>
          <div className="overflow-x-auto bg-white rounded-xl shadow-sm border border-slate-200">
            <table className="min-w-full divide-y divide-gray-200 text-sm">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Institution</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Status</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Current Step</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Progress</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Started</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Last Activity</th>
                  <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-800 uppercase tracking-wider"><span className="sr-only">Actions</span></th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {filteredSessions.map((session) => {
                  const meta = STATUS_META[session.status] || STATUS_META.in_progress;
                  const tenantName = session.tenants?.name || 'Unknown Institution';
                  const completedSteps = session.step_state?.completed_steps || [];
                  const totalSteps = 6;
                  const progressPct = Math.round((completedSteps.length / totalSteps) * 100);
                  const hasBlocker = session.step_state?.blocker;
                  return (
                    <tr
                      key={session.id}
                      className="hover:bg-gray-50 transition cursor-pointer"
                      role="button"
                      tabIndex={0}
                      onClick={() => window.location.href = `/implementation/onboarding/${session.id}`}
                      onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); window.location.href = `/implementation/onboarding/${session.id}`; } }}
                    >
                      <td className="px-4 py-3 whitespace-nowrap">
                        <div className="flex items-center gap-2">
                          <BuildingOffice2Icon className="w-4 h-4 text-gray-400" />
                          <span className="text-xs font-medium text-gray-900">{tenantName}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap">
                        <span className={`inline-flex items-center gap-1.5 rounded-full px-2 py-0.5 text-[11px] font-medium ${meta.color}`}>
                          <span className={`h-1.5 w-1.5 rounded-full ${meta.dot}`} />
                          {meta.label}
                        </span>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800">
                        {STEP_LABELS[session.current_step] || session.current_step}
                        {hasBlocker && (
                          <span className="ml-1 inline-flex items-center gap-0.5 text-slate-800" title={hasBlocker}>
                            <ExclamationTriangleIcon className="w-3 h-3" />
                          </span>
                        )}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap">
                        <div className="flex items-center gap-2">
                          <div className="w-20 h-1.5 bg-gray-200 rounded-full overflow-hidden">
                            <div className={`h-full rounded-full ${session.status === 'completed' ? 'bg-slate-700' : 'bg-teal-500'}`} style={{ width: `${progressPct}%` }} />
                          </div>
                          <span className="text-xs text-gray-800">{progressPct}%</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800" title={dayjs(session.started_at).format()}>
                        {dayjs(session.started_at).fromNow()}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-xs text-gray-800" title={session.last_advanced_at ? dayjs(session.last_advanced_at).format() : ''}>
                        {session.last_advanced_at ? dayjs(session.last_advanced_at).fromNow() : '—'}
                      </td>
                      <td className="px-4 py-3 whitespace-nowrap text-right">
                        <Link
                          to={`/implementation/onboarding/${session.id}`}
                          className="text-xs font-medium text-slate-800 hover:text-slate-900"
                          onClick={(e) => e.stopPropagation()}
                        >
                          Open →
                        </Link>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          {/* Pagination */}
          <div className="flex items-center justify-between">
            <div className="text-xs text-gray-800">
              Showing {offset + 1}–{offset + filteredSessions.length}
            </div>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={() => setOffset((o) => Math.max(o - limit, 0))}
                disabled={!hasPrev}
                className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                ← Previous
              </button>
              <button
                type="button"
                onClick={() => setOffset((o) => o + limit)}
                disabled={!hasNext}
                className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                Next →
              </button>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
