import React, { useState, useMemo } from 'react';
import PropTypes from 'prop-types';
import { useMySupportTickets } from '../../hooks/useSupportTickets';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';

dayjs.extend(relativeTime);

const STATUS_LABELS = {
  open: 'Open',
  in_progress: 'In Progress',
  waiting_user: 'Waiting on You',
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

const FILTERS = [
  { key: 'all', label: 'All' },
  { key: 'open', label: 'Open' },
  { key: 'in_progress', label: 'In Progress' },
  { key: 'waiting_user', label: 'Waiting' },
  { key: 'resolved', label: 'Resolved' },
  { key: 'closed', label: 'Closed' },
];

export default function SupportTicketsList({ onSelectTicket, onOpenReport }) {
  const [activeFilter, setActiveFilter] = useState('all');
  const statusFilter = activeFilter === 'all' ? null : activeFilter;

  const { data: tickets, isLoading, error, refetch } = useMySupportTickets({
    status: statusFilter,
    limit: 50,
  });

  const filteredList = useMemo(() => {
    const list = tickets || [];
    if (activeFilter === 'all') return list;
    return list.filter((t) => t.status === activeFilter);
  }, [tickets, activeFilter]);

  if (isLoading) {
    return (
      <div className="space-y-3 animate-pulse" role="status" aria-live="polite">
        <div className="h-8 bg-gray-200 rounded w-full" />
        <div className="h-16 bg-gray-200 rounded w-full" />
        <div className="h-16 bg-gray-200 rounded w-full" />
        <div className="h-16 bg-gray-200 rounded w-full" />
      </div>
    );
  }

  if (error) {
    logger.error('SupportTicketsList load error:', error);
    return (
      <div className="space-y-3">
        <div role="alert" className="py-4 rounded-md bg-red-50 border border-red-200 px-3 text-sm text-red-700">
          Could not load tickets. Please try again.
        </div>
        <button
          type="button"
          onClick={() => refetch()}
          className="text-sm text-indigo-600 hover:text-indigo-800 font-medium focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
        >
          Retry
        </button>
      </div>
    );
  }

  const list = filteredList;

  return (
    <div className="space-y-3">
      <div className="flex items-center justify-between">
        <div className="flex flex-wrap gap-1.5" role="tablist" aria-label="Ticket status filters">
          {FILTERS.map((f) => {
            const active = activeFilter === f.key;
            return (
              <button
                key={f.key}
                type="button"
                onClick={() => setActiveFilter(f.key)}
                role="tab"
                aria-selected={active}
                className={`rounded-full px-2.5 py-1 text-xs font-medium transition focus:outline-none focus:ring-2 focus:ring-indigo-500 ${
                  active
                    ? 'bg-indigo-600 text-white'
                    : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
                }`}
              >
                {f.label}
              </button>
            );
          })}
        </div>
        <button
          type="button"
          onClick={() => refetch()}
          className="text-xs text-gray-500 hover:text-indigo-600 focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
          aria-label="Refresh tickets"
          title="Refresh"
        >
          ↻
        </button>
      </div>

      {list.length === 0 && (
        <div className="text-sm text-gray-500 py-6 text-center space-y-2">
          <p>
            {activeFilter === 'all'
              ? 'You have no support tickets yet.'
              : `No ${STATUS_LABELS[activeFilter] || activeFilter} tickets.`}
          </p>
          {activeFilter === 'all' && onOpenReport && (
            <button
              type="button"
              onClick={onOpenReport}
              className="inline-block text-indigo-600 hover:text-indigo-800 text-xs font-medium focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
            >
              Report an issue or ask for help →
            </button>
          )}
        </div>
      )}

      {list.length > 0 && (
        <ul className="space-y-2.5 max-h-72 overflow-y-auto pr-1" aria-label="My support tickets">
          {list.map((ticket) => (
            <li key={ticket.id}>
              <button
                type="button"
                onClick={() => onSelectTicket?.(ticket.id)}
                className="w-full text-left rounded-lg border border-gray-200 bg-white px-3 py-3 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-1 transition"
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-1.5 mb-1">
                      <span className="text-[11px] font-medium text-gray-400">{ticket.ticket_number}</span>
                      <span className={`inline-flex h-1.5 w-1.5 rounded-full ${SEVERITY_DOT_COLORS[ticket.severity] || 'bg-gray-300'}`} aria-hidden="true" />
                      <span className="text-[11px] text-gray-400">{SEVERITY_LABELS[ticket.severity] || ticket.severity}</span>
                    </div>
                    <p className="text-sm font-medium text-gray-900 truncate">{ticket.subject}</p>
                    <p className="mt-0.5 text-xs text-gray-500">
                      {ticket.module || 'General'} — Updated {dayjs(ticket.updated_at).fromNow()}
                    </p>
                  </div>
                  <span className={`shrink-0 inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium ${STATUS_COLORS[ticket.status] || 'bg-gray-100 text-gray-700'}`}>
                    {STATUS_LABELS[ticket.status] || ticket.status}
                  </span>
                </div>
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

SupportTicketsList.propTypes = {
  onSelectTicket: PropTypes.func,
  onOpenReport: PropTypes.func,
};
