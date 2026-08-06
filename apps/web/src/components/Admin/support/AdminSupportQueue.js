import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { usePermissions } from '../../../hooks/usePermissions';
import { useAdminSupportTickets } from '../../../hooks/useSupportAdmin';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';

dayjs.extend(relativeTime);

const STATUS_LABELS = {
  open: 'Open',
  in_progress: 'In Progress',
  waiting_user: 'Waiting on User',
  resolved: 'Resolved',
  closed: 'Closed',
  spam: 'Spam',
};

const STATUS_COLORS = {
  open: 'bg-slate-100 text-slate-800',
  in_progress: 'bg-slate-200 text-slate-900',
  waiting_user: 'bg-slate-100 text-slate-800',
  resolved: 'bg-slate-100 text-slate-800',
  closed: 'bg-slate-50 text-slate-800',
  spam: 'bg-slate-300 text-slate-900',
};

const SEVERITY_LABELS = {
  low: 'Low',
  medium: 'Medium',
  high: 'High',
  critical: 'Critical',
};

const SEVERITY_DOT_COLORS = {
  low: 'bg-slate-300',
  medium: 'bg-slate-400',
  high: 'bg-slate-600',
  critical: 'bg-slate-900',
};

const PAGE_SIZES = [25, 50, 100];

export default function AdminSupportQueue() {
  const navigate = useNavigate();
  const { hasPermission } = usePermissions();
  const [status, setStatus] = useState('');
  const [severity, setSeverity] = useState('');
  const [search, setSearch] = useState('');
  const [limit, setLimit] = useState(50);
  const [offset, setOffset] = useState(0);

  const { data: tickets, isLoading, error, refetch } = useAdminSupportTickets({
    status: status || null,
    module: null,
    severity: severity || null,
    search: search || null,
    limit,
    offset,
  });

  const list = tickets || [];

  // Keyboard shortcut: Ctrl+R to refresh
  React.useEffect(() => {
    const handleKey = (e) => {
      if (e.ctrlKey && (e.key === 'r' || e.key === 'R')) {
        e.preventDefault();
        refetch();
      }
    };
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [refetch]);

  // Defense-in-depth: verify platform.support.access permission at component level
  // (placed after all hooks to satisfy React rules-of-hooks)
  if (hasPermission && !hasPermission('platform.support.access')) {
    return (
      <div className="p-8 text-center text-gray-800">
        You do not have permission to access the support queue.
      </div>
    );
  }

  const waitingCount = list.filter((t) => t.status === 'open' || t.status === 'waiting_user').length;

  const handleClearFilters = () => {
    setStatus('');
    setSeverity('');
    setSearch('');
    setOffset(0);
  };

  const hasPrev = offset > 0;
  const hasNext = list.length === limit;

  return (
    <div className="max-w-6xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div className="flex items-center gap-3">
          <h1 className="text-xl font-semibold text-gray-900">Bugs & Issues Tracker</h1>
          {waitingCount > 0 && (
            <span className="inline-flex items-center rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-medium text-slate-800">
              {waitingCount} waiting
            </span>
          )}
        </div>
        <div className="flex flex-wrap gap-2">
          <button
            type="button"
            onClick={() => refetch()}
            className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500"
            title="Refresh (Ctrl+R)"
            aria-label="Refresh bugs tracker"
          >
            Refresh
          </button>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2 items-center">
        <select
          value={status}
          onChange={(e) => { setStatus(e.target.value); setOffset(0); }}
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500"
        >
          <option value="">All statuses</option>
          {Object.entries(STATUS_LABELS).map(([k, v]) => (
            <option key={k} value={k}>{v}</option>
          ))}
        </select>
        <select
          value={severity}
          onChange={(e) => { setSeverity(e.target.value); setOffset(0); }}
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500"
        >
          <option value="">All severities</option>
          {Object.entries(SEVERITY_LABELS).map(([k, v]) => (
            <option key={k} value={k}>{v}</option>
          ))}
        </select>
        <input
          type="text"
          value={search}
          onChange={(e) => { setSearch(e.target.value); setOffset(0); }}
          placeholder="Search bug report number, subject…"
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500 min-w-[200px]"
        />
        <select
          value={limit}
          onChange={(e) => { setLimit(Number(e.target.value)); setOffset(0); }}
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500"
          title="Page size"
        >
          {PAGE_SIZES.map((n) => (
            <option key={n} value={n}>{n} / page</option>
          ))}
        </select>
        {(status || severity || search) && (
          <button
            type="button"
            onClick={handleClearFilters}
            className="text-xs text-gray-800 hover:text-slate-900"
          >
            Clear filters
          </button>
        )}
      </div>

      {isLoading && (
        <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
          <div className="h-10 bg-gray-200 rounded w-full" />
          <div className="h-10 bg-gray-200 rounded w-full" />
          <div className="h-10 bg-gray-200 rounded w-full" />
        </div>
      )}

      {error && (
        <div className="space-y-3">
          <div role="alert" className="rounded-md bg-slate-100 border border-slate-200 px-4 py-3 text-sm text-slate-800">
            Could not load bugs tracker. Please try again.
          </div>
          <button
            type="button"
            onClick={() => refetch()}
            className="text-sm text-slate-800 hover:text-slate-900 font-medium"
          >
            Retry
          </button>
        </div>
      )}

      {!isLoading && !error && list.length === 0 && (
        <div className="text-center py-12">
          <svg className="mx-auto h-12 w-12 text-gray-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={1.5} d="M9 12h6m-6 4h6m2 5H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z" />
          </svg>
          <h3 className="mt-2 text-sm font-medium text-gray-900">No bug reports found</h3>
          <p className="mt-1 text-sm text-gray-800">
            {(status || severity || search)
              ? 'Try adjusting your filters or search terms.'
              : 'When users submit bug reports, they will appear here.'}
          </p>
          {(status || severity || search) && (
            <button
              type="button"
              onClick={handleClearFilters}
              className="mt-4 inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500"
            >
              Clear filters
            </button>
          )}
        </div>
      )}

      {!isLoading && !error && list.length > 0 && (
        <>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200 text-sm">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Ticket</th>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Subject</th>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Status</th>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Severity</th>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Module</th>
                  <th className="px-3 py-2 text-left text-xs font-medium text-gray-800 uppercase tracking-wider">Updated</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {list.map((ticket) => {
                  const isWaiting = ticket.status === 'open' || ticket.status === 'waiting_user';
                  return (
                    <tr
                      key={ticket.id}
                      onClick={() => navigate(`/support/tickets/${ticket.id}`)}
                      className={`hover:bg-gray-50 cursor-pointer transition ${isWaiting ? 'bg-slate-50' : ''}`}
                    >
                      <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-800">{ticket.ticket_number}</td>
                      <td className="px-3 py-2 text-xs text-gray-900 font-medium max-w-xs truncate">{ticket.subject}</td>
                      <td className="px-3 py-2 whitespace-nowrap">
                        <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${STATUS_COLORS[ticket.status] || 'bg-gray-100 text-gray-800'}`}>
                          {STATUS_LABELS[ticket.status] || ticket.status}
                        </span>
                      </td>
                      <td className="px-3 py-2 whitespace-nowrap">
                        <div className="flex items-center gap-1">
                          <span className={`inline-flex h-1.5 w-1.5 rounded-full ${SEVERITY_DOT_COLORS[ticket.severity] || 'bg-gray-300'}`} />
                          <span className="text-xs text-gray-800">{SEVERITY_LABELS[ticket.severity] || ticket.severity}</span>
                        </div>
                      </td>
                      <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-800">{ticket.module || '-'}</td>
                      <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-800">{dayjs(ticket.updated_at).fromNow()}</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          {/* Pagination */}
          <div className="flex items-center justify-between">
            <div className="text-xs text-gray-800">
              Showing {offset + 1}–{offset + list.length}
            </div>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={() => setOffset((o) => Math.max(o - limit, 0))}
                disabled={!hasPrev}
                className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                ← Previous
              </button>
              <button
                type="button"
                onClick={() => setOffset((o) => o + limit)}
                disabled={!hasNext}
                className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-800 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed"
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
