import React, { useState, useEffect, useCallback, useRef } from 'react';
import { toast } from 'react-hot-toast';
import { useAuth } from '../contexts/AuthContext';

import { Skeleton } from '../components/ui/skeleton';
import {
  MessageSquare, Flag, Search, ShieldAlert, User,
  Download, Trash2, CheckSquare, Square, X,
  AlertCircle, CheckCircle, Archive, ChevronLeft, ChevronRight,
  Eye, Check, ArrowRight
} from 'lucide-react';
import { format } from 'date-fns';
import {
  adminListMessageReports,
  adminMessageReportStats,
  adminResolveMessageReport,
  adminBulkResolveMessageReports,
  adminExportMessageReports,
  adminDeleteMessageReport,
} from '../api/adminModeration';
import { logActivity } from '../utils/activityLogger';
import logger from '../utils/logger';

export default function AdminMessagingPage() {
  const { isAdmin, hasPermission, getUserRole } = useAuth();
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(true);
  const [statusFilter, setStatusFilter] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [stats, setStats] = useState({ open: 0, under_review: 0, resolved: 0, dismissed: 0 });
  const [page, setPage] = useState(0);
  const [pageSize] = useState(50);
  const [selectedIds, setSelectedIds] = useState(new Set());
  const [notesMap, setNotesMap] = useState({});
  const [activeNoteId, setActiveNoteId] = useState(null);
  const [exporting, setExporting] = useState(false);
  const tableRef = useRef(null);

  const canAccess = isAdmin || hasPermission?.('access:all');
  const isSuperAdmin = getUserRole?.() === 'super_admin';

  const fetchReports = useCallback(async () => {
    if (!canAccess) return;
    setLoading(true);
    try {
      const data = await adminListMessageReports({
        status: statusFilter === 'all' ? null : statusFilter,
        search: searchQuery.trim() || null,
        limit: pageSize,
        offset: page * pageSize,
      });
      setReports(data || []);
      setSelectedIds(new Set());
    } catch (err) {
      logger.error('Failed to load reports:', err);
      toast.error('Failed to load reports');
    } finally {
      setLoading(false);
    }
  }, [canAccess, statusFilter, searchQuery, page, pageSize]);

  const fetchStats = useCallback(async () => {
    if (!canAccess) return;
    try {
      const counts = await adminMessageReportStats();
      setStats(counts);
    } catch (err) {
      logger.error('Failed to load stats:', err);
      toast.error('Failed to load stats');
    }
  }, [canAccess]);

  useEffect(() => {
    fetchReports();
    fetchStats();
  }, [fetchReports, fetchStats]);

  useEffect(() => {
    setPage(0);
  }, [statusFilter, searchQuery]);

  const handleResolve = async (reportId, status) => {
    const notes = notesMap[reportId] || null;
    try {
      await adminResolveMessageReport({ reportId, status, notes });
      toast.success(`Report marked as ${status.replace('_', ' ')}`);
      logActivity({ action: `moderation_report_${status}`, meta: { report_id: reportId } });
      fetchReports();
      fetchStats();
      setActiveNoteId(null);
      setNotesMap((prev) => { const n = { ...prev }; delete n[reportId]; return n; });
    } catch (err) {
      logger.error('Failed to update report:', err);
      toast.error('Failed to update report');
    }
  };

  const handleBulkResolve = async (status) => {
    if (selectedIds.size === 0) {
      toast.error('No reports selected');
      return;
    }
    try {
      const { updated } = await adminBulkResolveMessageReports({
        reportIds: Array.from(selectedIds),
        status,
      });
      toast.success(`${updated} reports marked as ${status.replace('_', ' ')}`);
      logActivity({ action: `moderation_bulk_${status}`, meta: { count: updated } });
      setSelectedIds(new Set());
      fetchReports();
      fetchStats();
    } catch (err) {
      logger.error('Bulk resolve failed:', err);
      toast.error('Bulk update failed');
    }
  };

  const handleExport = async () => {
    try {
      setExporting(true);
      const rows = await adminExportMessageReports({
        status: statusFilter === 'all' ? null : statusFilter,
        search: searchQuery.trim() || null,
      });
      const csv = jsonToCsv(rows);
      downloadBlob(csv, `message-reports-${format(new Date(), 'yyyy-MM-dd')}.csv`, 'text/csv');
      toast.success('Export downloaded');
      logActivity({ action: 'moderation_export', meta: { row_count: rows.length } });
    } catch (err) {
      logger.error('Export failed:', err);
      toast.error('Export failed');
    } finally {
      setExporting(false);
    }
  };

  const handleDelete = async (reportId) => {
    if (!window.confirm('Permanently delete this report? This cannot be undone.')) return;
    try {
      await adminDeleteMessageReport(reportId);
      toast.success('Report deleted');
      logActivity({ action: 'moderation_report_deleted', meta: { report_id: reportId } });
      fetchReports();
      fetchStats();
    } catch (err) {
      logger.error('Delete failed:', err);
      toast.error('Delete failed — Super Admin only');
    }
  };

  const toggleSelect = (id) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const toggleSelectAll = () => {
    if (selectedIds.size === reports.length) {
      setSelectedIds(new Set());
    } else {
      setSelectedIds(new Set(reports.map((r) => r.id)));
    }
  };

  const getStatusBadge = (status) => {
    const config = {
      open: { bg: 'bg-red-50', text: 'text-red-700', border: 'border-red-200', label: 'Open', icon: AlertCircle },
      under_review: { bg: 'bg-amber-50', text: 'text-amber-700', border: 'border-amber-200', label: 'Under Review', icon: Eye },
      resolved: { bg: 'bg-emerald-50', text: 'text-emerald-700', border: 'border-emerald-200', label: 'Resolved', icon: CheckCircle },
      dismissed: { bg: 'bg-slate-50', text: 'text-slate-700', border: 'border-slate-200', label: 'Dismissed', icon: Archive },
    };
    const c = config[status] || config.open;
    const Icon = c.icon;
    return (
      <span className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold border ${c.bg} ${c.text} ${c.border}`}>
        <Icon className="w-3.5 h-3.5" />
        {c.label}
      </span>
    );
  };

  const statConfig = [
    { key: 'open', label: 'Open', icon: AlertCircle, color: 'red', bg: 'bg-red-50', border: 'border-red-200', text: 'text-red-700', countColor: 'text-red-600' },
    { key: 'under_review', label: 'Under Review', icon: Eye, color: 'amber', bg: 'bg-amber-50', border: 'border-amber-200', text: 'text-amber-700', countColor: 'text-amber-600' },
    { key: 'resolved', label: 'Resolved', icon: CheckCircle, color: 'emerald', bg: 'bg-emerald-50', border: 'border-emerald-200', text: 'text-emerald-700', countColor: 'text-emerald-600' },
    { key: 'dismissed', label: 'Dismissed', icon: Archive, color: 'slate', bg: 'bg-slate-50', border: 'border-slate-200', text: 'text-slate-700', countColor: 'text-slate-600' },
  ];

  // Keyboard navigation
  useEffect(() => {
    const onKey = (e) => {
      if (e.key === 'Escape') {
        setActiveNoteId(null);
        setSelectedIds(new Set());
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  if (!canAccess) {
    return (
      <div className="p-8 text-center">
        <ShieldAlert className="w-12 h-12 text-red-500 mx-auto mb-4" />
        <h2 className="text-xl font-semibold text-gray-900">Admin Access Required</h2>
        <p className="text-gray-500 mt-2">You do not have permission to view this page.</p>
      </div>
    );
  }

  return (
    <div className="p-6 max-w-7xl mx-auto">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-8 mt-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-lg bg-blue-100 flex items-center justify-center">
              <MessageSquare className="w-5 h-5 text-blue-700" strokeWidth={2.5} />
            </div>
            Messaging Moderation
          </h1>
          <p className="text-gray-500 mt-1.5 ml-11 text-sm">Review, investigate and resolve reported messages</p>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {statConfig.map((stat) => {
          const isActive = statusFilter === stat.key;
          const Icon = stat.icon;
          return (
            <button
              key={stat.key}
              onClick={() => setStatusFilter(isActive ? 'all' : stat.key)}
              className={`relative text-left rounded-xl border p-4 transition-all duration-200 ${
                isActive
                  ? `${stat.bg} ${stat.border} ring-2 ring-offset-2 ring-${stat.color}-400`
                  : 'bg-white border-gray-200 hover:border-gray-300 hover:shadow-sm'
              }`}
            >
              <div className="flex items-start justify-between">
                <div className={`w-8 h-8 rounded-lg ${stat.bg} flex items-center justify-center ${stat.text}`}>
                  <Icon className="w-4 h-4" />
                </div>
                <span className={`text-2xl font-bold ${stat.countColor}`}>
                  {stats[stat.key]}
                </span>
              </div>
              <div className={`mt-2 text-sm font-medium ${isActive ? stat.text : 'text-gray-600'}`}>
                {stat.label}
              </div>
              {isActive && (
                <div className={`absolute bottom-0 left-0 right-0 h-0.5 rounded-b-xl bg-${stat.color}-400`} />
              )}
            </button>
          );
        })}
      </div>

      {/* Toolbar */}
      <div className="flex flex-col sm:flex-row gap-3 mb-4">
        <div className="relative flex-1 min-w-0">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400 pointer-events-none" />
          <input
            type="text"
            placeholder="Search by reporter, reason, or message..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            aria-label="Search reports"
            className="w-full pl-10 pr-4 py-2.5 bg-white border border-gray-200 rounded-lg text-sm placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow"
          />
        </div>
        <div className="flex gap-2 shrink-0">
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            aria-label="Filter by status"
            className="px-3 py-2.5 bg-white border border-gray-200 rounded-lg text-sm text-gray-700 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500 cursor-pointer"
          >
            <option value="all">All Statuses</option>
            <option value="open">Open</option>
            <option value="under_review">Under Review</option>
            <option value="resolved">Resolved</option>
            <option value="dismissed">Dismissed</option>
          </select>
          <button
            onClick={handleExport}
            disabled={exporting}
            className="flex items-center gap-2 px-3 py-2.5 bg-white border border-gray-200 rounded-lg text-sm text-gray-700 hover:bg-gray-50 hover:border-gray-300 disabled:opacity-50 transition-colors"
            aria-label="Export reports"
          >
            <Download className="w-4 h-4 text-gray-500" />
            <span className="hidden sm:inline">{exporting ? 'Exporting…' : 'Export'}</span>
          </button>
        </div>
      </div>

      {/* Bulk actions */}
      {selectedIds.size > 0 && (
        <div className="bg-blue-50 border border-blue-200 rounded-xl p-3 mb-4 flex items-center justify-between animate-in fade-in slide-in-from-top-2 duration-200">
          <div className="flex items-center gap-3">
            <div className="w-7 h-7 rounded-md bg-blue-100 flex items-center justify-center">
              <CheckSquare className="w-4 h-4 text-blue-600" />
            </div>
            <span className="text-sm text-blue-900 font-medium">{selectedIds.size} selected</span>
          </div>
          <div className="flex gap-2">
            <button
              onClick={() => handleBulkResolve('under_review')}
              className="flex items-center gap-1.5 text-xs px-3 py-1.5 bg-white border border-amber-200 text-amber-800 rounded-lg hover:bg-amber-50 transition-colors font-medium"
            >
              <Eye className="w-3 h-3" />
              Review
            </button>
            <button
              onClick={() => handleBulkResolve('resolved')}
              className="flex items-center gap-1.5 text-xs px-3 py-1.5 bg-white border border-emerald-200 text-emerald-800 rounded-lg hover:bg-emerald-50 transition-colors font-medium"
            >
              <Check className="w-3 h-3" />
              Resolve
            </button>
            <button
              onClick={() => handleBulkResolve('dismissed')}
              className="flex items-center gap-1.5 text-xs px-3 py-1.5 bg-white border border-slate-200 text-slate-800 rounded-lg hover:bg-slate-50 transition-colors font-medium"
            >
              <Archive className="w-3 h-3" />
              Dismiss
            </button>
            <button
              onClick={() => setSelectedIds(new Set())}
              className="flex items-center gap-1.5 text-xs px-3 py-1.5 bg-white border border-gray-200 text-gray-600 rounded-lg hover:bg-gray-50 transition-colors font-medium"
              aria-label="Clear selection"
            >
              <X className="w-3 h-3" />
              Clear
            </button>
          </div>
        </div>
      )}

      {/* Reports Table */}
      <div className="bg-white rounded-xl border border-gray-200 overflow-hidden shadow-sm" ref={tableRef}>
        {loading ? (
          <div className="p-8 space-y-3">
            {[1, 2, 3, 4].map((i) => (
              <div key={i} className="flex items-center gap-4">
                <Skeleton className="h-5 w-5 rounded" />
                <Skeleton className="h-12 w-full rounded-lg" />
              </div>
            ))}
          </div>
        ) : reports.length === 0 ? (
          <div className="p-16 text-center">
            <div className="w-16 h-16 rounded-2xl bg-gray-50 flex items-center justify-center mx-auto mb-5">
              <Flag className="w-8 h-8 text-gray-300" />
            </div>
            <h3 className="text-lg font-semibold text-gray-900">No reports found</h3>
            <p className="text-gray-500 mt-1.5 max-w-sm mx-auto text-sm">
              {statusFilter === 'all'
                ? 'No messages have been reported yet. Reports will appear here when users flag messages.'
                : `No ${statConfig.find(s => s.key === statusFilter)?.label.toLowerCase() || statusFilter} reports match your criteria.`}
            </p>
            {statusFilter !== 'all' && (
              <button
                onClick={() => setStatusFilter('all')}
                className="mt-4 text-sm text-blue-600 hover:text-blue-700 font-medium inline-flex items-center gap-1"
              >
                View all reports
                <ArrowRight className="w-3.5 h-3.5" />
              </button>
            )}
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-gray-200 bg-gray-50/70">
                  <th className="px-4 py-3 w-10">
                    <button
                      onClick={toggleSelectAll}
                      aria-label={selectedIds.size === reports.length ? 'Deselect all' : 'Select all'}
                      className="focus:outline-none focus:ring-2 focus:ring-blue-500 rounded p-0.5"
                    >
                      {selectedIds.size === reports.length && reports.length > 0 ? (
                        <CheckSquare className="w-4 h-4 text-blue-600" />
                      ) : (
                        <Square className="w-4 h-4 text-gray-400" />
                      )}
                    </button>
                  </th>
                  <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Reporter</th>
                  <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Reason</th>
                  <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Message Preview</th>
                  <th className="px-4 py-3 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">Date</th>
                  <th className="px-4 py-3 text-right text-xs font-semibold text-gray-500 uppercase tracking-wider">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100">
                {reports.map((report) => (
                  <tr
                    key={report.id}
                    className={`transition-colors ${selectedIds.has(report.id) ? 'bg-blue-50/60' : 'hover:bg-gray-50/80'}`}
                  >
                    <td className="px-4 py-3.5">
                      <button
                        onClick={() => toggleSelect(report.id)}
                        aria-label={selectedIds.has(report.id) ? 'Deselect' : 'Select'}
                        className="focus:outline-none focus:ring-2 focus:ring-blue-500 rounded p-0.5"
                      >
                        {selectedIds.has(report.id) ? (
                          <CheckSquare className="w-4 h-4 text-blue-600" />
                        ) : (
                          <Square className="w-4 h-4 text-gray-400" />
                        )}
                      </button>
                    </td>
                    <td className="px-4 py-3.5 whitespace-nowrap">{getStatusBadge(report.status)}</td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center gap-2.5">
                        <div className="w-7 h-7 rounded-full bg-gray-100 flex items-center justify-center shrink-0">
                          <User className="w-3.5 h-3.5 text-gray-500" />
                        </div>
                        <div className="min-w-0">
                          <div className="font-medium text-gray-900 truncate">{report.reporter_name || 'Unknown'}</div>
                          {report.reporter_email && (
                            <div className="text-xs text-gray-400 truncate">{report.reporter_email}</div>
                          )}
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="font-medium text-gray-900">{report.reason}</div>
                      {report.details && (
                        <div className="text-gray-500 text-xs mt-0.5 line-clamp-1">{report.details}</div>
                      )}
                    </td>
                    <td className="px-4 py-3.5 max-w-xs">
                      <div className="truncate text-gray-600 text-sm">
                        {report.message_body || 'Message unavailable'}
                      </div>
                    </td>
                    <td className="px-4 py-3.5 whitespace-nowrap text-gray-500 text-xs">
                      {format(new Date(report.created_at), 'MMM d, yyyy')}
                      <div className="text-gray-400">{format(new Date(report.created_at), 'h:mm a')}</div>
                    </td>
                    <td className="px-4 py-3.5">
                      <div className="flex items-center justify-end gap-1.5">
                        {(report.status === 'open' || report.status === 'under_review') && (
                          <>
                            {report.status === 'open' && (
                              <button
                                onClick={() => handleResolve(report.id, 'under_review')}
                                title="Mark under review"
                                className="p-1.5 rounded-lg bg-amber-50 text-amber-600 hover:bg-amber-100 transition-colors"
                              >
                                <Eye className="w-3.5 h-3.5" />
                              </button>
                            )}
                            <button
                              onClick={() => handleResolve(report.id, 'resolved')}
                              title="Resolve"
                              className="p-1.5 rounded-lg bg-emerald-50 text-emerald-600 hover:bg-emerald-100 transition-colors"
                            >
                              <Check className="w-3.5 h-3.5" />
                            </button>
                            <button
                              onClick={() => handleResolve(report.id, 'dismissed')}
                              title="Dismiss"
                              className="p-1.5 rounded-lg bg-slate-50 text-slate-600 hover:bg-slate-100 transition-colors"
                            >
                              <Archive className="w-3.5 h-3.5" />
                            </button>
                          </>
                        )}
                        {isSuperAdmin && (
                          <button
                            onClick={() => handleDelete(report.id)}
                            title="Delete permanently"
                            className="p-1.5 rounded-lg bg-red-50 text-red-500 hover:bg-red-100 transition-colors"
                          >
                            <Trash2 className="w-3.5 h-3.5" />
                          </button>
                        )}
                      </div>
                      {/* Inline notes */}
                      {activeNoteId === report.id && (
                        <div className="mt-2 flex gap-2">
                          <input
                            type="text"
                            placeholder="Add resolution note..."
                            value={notesMap[report.id] || ''}
                            onChange={(e) => setNotesMap((prev) => ({ ...prev, [report.id]: e.target.value }))}
                            onKeyDown={(e) => {
                              if (e.key === 'Enter') {
                                e.preventDefault();
                                handleResolve(report.id, 'resolved');
                              }
                            }}
                            className="flex-1 px-3 py-1.5 text-xs border border-gray-200 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                            autoFocus
                          />
                          <button
                            onClick={() => handleResolve(report.id, 'resolved')}
                            className="px-3 py-1.5 text-xs bg-blue-600 text-white rounded-lg hover:bg-blue-700 font-medium"
                          >
                            Save
                          </button>
                          <button
                            onClick={() => { setActiveNoteId(null); setNotesMap((prev) => { const n = { ...prev }; delete n[report.id]; return n; }); }}
                            className="px-3 py-1.5 text-xs bg-white border border-gray-200 text-gray-600 rounded-lg hover:bg-gray-50"
                          >
                            Cancel
                          </button>
                        </div>
                      )}
                      {!activeNoteId && (report.status === 'open' || report.status === 'under_review') && (
                        <button
                          onClick={() => setActiveNoteId(report.id)}
                          className="mt-1.5 text-xs text-gray-400 hover:text-gray-600 transition-colors"
                        >
                          + Add note
                        </button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        {/* Pagination */}
        {!loading && reports.length > 0 && (
          <div className="flex items-center justify-between px-4 py-3 border-t border-gray-200 bg-gray-50/50">
            <div className="text-xs text-gray-500">
              Page {page + 1} &middot; {reports.length} reports
            </div>
            <div className="flex gap-2">
              <button
                onClick={() => setPage((p) => Math.max(0, p - 1))}
                disabled={page === 0}
                className="flex items-center gap-1 px-3 py-1.5 text-xs font-medium bg-white border border-gray-200 rounded-lg hover:bg-gray-50 disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
              >
                <ChevronLeft className="w-3.5 h-3.5" />
                Previous
              </button>
              <button
                onClick={() => setPage((p) => p + 1)}
                disabled={reports.length < pageSize}
                className="flex items-center gap-1 px-3 py-1.5 text-xs font-medium bg-white border border-gray-200 rounded-lg hover:bg-gray-50 disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
              >
                Next
                <ChevronRight className="w-3.5 h-3.5" />
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Helpers                                                            */
/* ------------------------------------------------------------------ */

function jsonToCsv(rows) {
  if (!rows || rows.length === 0) return '';
  const headers = Object.keys(rows[0]);
  const csvHeaders = headers.join(',');
  const csvRows = rows.map((row) =>
    headers
      .map((h) => {
        const val = row[h];
        if (val === null || val === undefined) return '';
        const str = String(val);
        if (str.includes(',') || str.includes('"') || str.includes('\n')) {
          return `"${str.replace(/"/g, '""')}"`;
        }
        return str;
      })
      .join(',')
  );
  return [csvHeaders, ...csvRows].join('\n');
}

function downloadBlob(content, filename, contentType) {
  const blob = new Blob([content], { type: contentType });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}
