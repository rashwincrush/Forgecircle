import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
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
  open: 'bg-yellow-100 text-yellow-800',
  in_progress: 'bg-blue-100 text-blue-800',
  waiting_user: 'bg-orange-100 text-orange-800',
  resolved: 'bg-green-100 text-green-800',
  closed: 'bg-gray-100 text-gray-700',
  spam: 'bg-red-100 text-red-800',
};

const SEVERITY_LABELS = {
  low: 'Low',
  medium: 'Medium',
  high: 'High',
  critical: 'Critical',
};

const SEVERITY_DOT_COLORS = {
  low: 'bg-gray-300',
  medium: 'bg-yellow-400',
  high: 'bg-orange-400',
  critical: 'bg-red-500',
};

export default function AdminSupportQueue() {
  const navigate = useNavigate();
  const [status, setStatus] = useState('');
  const [severity, setSeverity] = useState('');
  const [search, setSearch] = useState('');

  const { data: tickets, isLoading, error, refetch } = useAdminSupportTickets({
    status: status || null,
    module: null,
    severity: severity || null,
    search: search || null,
    limit: 50,
  });

  const list = tickets || [];

  const waitingCount = list.filter((t) => t.status === 'open' || t.status === 'waiting_user').length;

  return (
    <div className="max-w-6xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div className="flex items-center gap-3">
          <h1 className="text-xl font-semibold text-gray-900">Support Queue</h1>
          {waitingCount > 0 && (
            <span className="inline-flex items-center rounded-full bg-orange-100 px-2.5 py-0.5 text-xs font-medium text-orange-800">
              {waitingCount} waiting
            </span>
          )}
        </div>
        <div className="flex flex-wrap gap-2">
          <button
            type="button"
            onClick={() => refetch()}
            className="inline-flex items-center rounded-md border border-gray-300 bg-white px-3 py-1.5 text-xs font-medium text-gray-700 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500"
          >
            Refresh
          </button>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-2">
        <select
          value={status}
          onChange={(e) => setStatus(e.target.value)}
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500"
        >
          <option value="">All statuses</option>
          {Object.entries(STATUS_LABELS).map(([k, v]) => (
            <option key={k} value={k}>{v}</option>
          ))}
        </select>
        <select
          value={severity}
          onChange={(e) => setSeverity(e.target.value)}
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
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search ticket number, subject…"
          className="rounded-md border-gray-300 text-xs focus:border-indigo-500 focus:ring-indigo-500 min-w-[200px]"
        />
        {(status || severity || search) && (
          <button
            type="button"
            onClick={() => { setStatus(''); setSeverity(''); setSearch(''); }}
            className="text-xs text-gray-500 hover:text-red-600"
          >
            Clear filters
          </button>
        )}
      </div>

      {isLoading && (
        <div className="space-y-3 animate-pulse">
          <div className="h-10 bg-gray-200 rounded w-full" />
          <div className="h-10 bg-gray-200 rounded w-full" />
          <div className="h-10 bg-gray-200 rounded w-full" />
        </div>
      )}

      {error && (
        <div className="space-y-3">
          <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
            Could not load support queue. Please try again.
          </div>
          <button
            type="button"
            onClick={() => refetch()}
            className="text-sm text-indigo-600 hover:text-indigo-800 font-medium"
          >
            Retry
          </button>
        </div>
      )}

      {!isLoading && !error && list.length === 0 && (
        <div className="text-sm text-gray-500 py-8 text-center">
          No support tickets found.
        </div>
      )}

      {!isLoading && !error && list.length > 0 && (
        <div className="overflow-x-auto">
          <table className="min-w-full divide-y divide-gray-200 text-sm">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Ticket</th>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Subject</th>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Severity</th>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Module</th>
                <th className="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Updated</th>
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {list.map((ticket) => {
                const isWaiting = ticket.status === 'open' || ticket.status === 'waiting_user';
                return (
                  <tr
                    key={ticket.id}
                    onClick={() => navigate(`/admin/support/${ticket.id}`)}
                    className={`hover:bg-gray-50 cursor-pointer transition ${isWaiting ? 'bg-orange-50/30' : ''}`}
                  >
                    <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-500">{ticket.ticket_number}</td>
                    <td className="px-3 py-2 text-xs text-gray-900 font-medium max-w-xs truncate">{ticket.subject}</td>
                    <td className="px-3 py-2 whitespace-nowrap">
                      <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${STATUS_COLORS[ticket.status] || 'bg-gray-100 text-gray-700'}`}>
                        {STATUS_LABELS[ticket.status] || ticket.status}
                      </span>
                    </td>
                    <td className="px-3 py-2 whitespace-nowrap">
                      <div className="flex items-center gap-1">
                        <span className={`inline-flex h-1.5 w-1.5 rounded-full ${SEVERITY_DOT_COLORS[ticket.severity] || 'bg-gray-300'}`} />
                        <span className="text-xs text-gray-600">{SEVERITY_LABELS[ticket.severity] || ticket.severity}</span>
                      </div>
                    </td>
                    <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-500">{ticket.module || '-'}</td>
                    <td className="px-3 py-2 whitespace-nowrap text-xs text-gray-500">{dayjs(ticket.updated_at).fromNow()}</td>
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
