import React, { useState, useEffect, useCallback } from 'react';
import { toast } from 'react-hot-toast';
import { useAuth } from '../contexts/AuthContext';
import { Breadcrumbs } from '../components/ui/Breadcrumbs';
import { Skeleton } from '../components/ui/skeleton';
import {
  MessageSquare, Flag, Search,
  ShieldAlert, User,
} from 'lucide-react';
import { format } from 'date-fns';
import { supabase } from '../utils/supabase';

export default function AdminMessagingPage() {
  const { isAdmin, hasPermission } = useAuth();
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(true);
  const [statusFilter, setStatusFilter] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [stats, setStats] = useState({ open: 0, under_review: 0, resolved: 0, dismissed: 0 });
  const [page, setPage] = useState(0);
  const [pageSize] = useState(50);
  const [, setTotalCount] = useState(0);

  const canAccess = isAdmin || hasPermission?.('access:all');

  const fetchReports = useCallback(async () => {
    if (!canAccess) return;
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('admin_message_reports_paginated', {
        p_status: statusFilter === 'all' ? null : statusFilter,
        p_search: searchQuery.trim() || null,
        p_limit: pageSize,
        p_offset: page * pageSize,
      });
      if (error) throw error;
      setReports(data || []);
      setTotalCount((prev) => (data || []).length < pageSize ? page * pageSize + (data || []).length : prev);
    } catch (err) {
      toast.error('Failed to load reports');
    } finally {
      setLoading(false);
    }
  }, [canAccess, statusFilter, searchQuery, page, pageSize]);

  const fetchStats = useCallback(async () => {
    if (!canAccess) return;
    try {
      const { data, error } = await supabase.rpc('admin_message_report_stats');
      if (error) throw error;
      const counts = { open: 0, under_review: 0, resolved: 0, dismissed: 0 };
      (data || []).forEach((row) => {
        counts[row.status] = Number(row.count);
      });
      setStats(counts);
    } catch (err) {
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
    try {
      const { error } = await supabase.rpc('admin_resolve_message_report', {
        p_report_id: reportId,
        p_status: status,
        p_notes: null,
      });
      if (error) throw error;
      toast.success(`Report marked as ${status.replace('_', ' ')}`);
      fetchReports();
      fetchStats();
    } catch (err) {
      toast.error('Failed to update report');
      // Error logged to monitoring service in production
    }
  };

  const getStatusBadge = (status) => {
    const styles = {
      open: 'bg-red-100 text-red-800',
      under_review: 'bg-yellow-100 text-yellow-800',
      resolved: 'bg-green-100 text-green-800',
      dismissed: 'bg-gray-100 text-gray-800',
    };
    return (
      <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${styles[status] || styles.open}`}>
        {status.replace('_', ' ')}
      </span>
    );
  };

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
      <Breadcrumbs items={[{ label: 'Admin', href: '/admin' }, { label: 'Messaging Moderation' }]} />

      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2">
            <MessageSquare className="w-6 h-6" />
            Messaging Moderation
          </h1>
          <p className="text-gray-500 mt-1">Review and resolve reported messages</p>
        </div>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
        {[
          { label: 'Open', count: stats.open, color: 'text-red-600' },
          { label: 'Under Review', count: stats.under_review, color: 'text-yellow-600' },
          { label: 'Resolved', count: stats.resolved, color: 'text-green-600' },
          { label: 'Dismissed', count: stats.dismissed, color: 'text-gray-600' },
        ].map((stat) => (
          <div key={stat.label} className="bg-white rounded-lg border p-4">
            <div className={`text-2xl font-bold ${stat.color}`}>{stat.count}</div>
            <div className="text-sm text-gray-500">{stat.label}</div>
          </div>
        ))}
      </div>

      {/* Filters */}
      <div className="bg-white rounded-lg border p-4 mb-6 flex flex-col sm:flex-row gap-4">
        <div className="relative flex-1">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
          <input
            type="text"
            placeholder="Search reports..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            aria-label="Search reports"
            className="w-full pl-9 pr-4 py-2 border rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
          />
        </div>
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          aria-label="Filter by status"
          className="px-4 py-2 border rounded-lg focus:ring-2 focus:ring-blue-500"
        >
          <option value="all">All Statuses</option>
          <option value="open">Open</option>
          <option value="under_review">Under Review</option>
          <option value="resolved">Resolved</option>
          <option value="dismissed">Dismissed</option>
        </select>
      </div>

      {/* Reports Table */}
      <div className="bg-white rounded-lg border overflow-hidden">
        {loading ? (
          <div className="p-8 space-y-4">
            {[1, 2, 3].map((i) => (
              <Skeleton key={i} className="h-16 w-full" />
            ))}
          </div>
        ) : reports.length === 0 ? (
          <div className="p-12 text-center">
            <Flag className="w-12 h-12 text-gray-300 mx-auto mb-4" />
            <h3 className="text-lg font-medium text-gray-900">No reports found</h3>
            <p className="text-gray-500 mt-1">
              {statusFilter === 'all' ? 'No messages have been reported yet.' : `No ${statusFilter} reports.`}
            </p>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm text-left">
              <thead className="bg-gray-50 text-gray-700 font-medium">
                <tr>
                  <th className="px-4 py-3">Status</th>
                  <th className="px-4 py-3">Reporter</th>
                  <th className="px-4 py-3">Reason</th>
                  <th className="px-4 py-3">Message Preview</th>
                  <th className="px-4 py-3">Date</th>
                  <th className="px-4 py-3">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100">
                {reports.map((report) => (
                  <tr key={report.id} className="hover:bg-gray-50">
                    <td className="px-4 py-3">{getStatusBadge(report.status)}</td>
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        <User className="w-4 h-4 text-gray-400" />
                        <span className="font-medium">{report.reporter?.full_name || 'Unknown'}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <div className="font-medium text-gray-900">{report.reason}</div>
                      {report.details && (
                        <div className="text-gray-500 text-xs mt-1">{report.details}</div>
                      )}
                    </td>
                    <td className="px-4 py-3 max-w-xs">
                      <div className="truncate text-gray-600">
                        {report.message?.body || 'Message unavailable'}
                      </div>
                    </td>
                    <td className="px-4 py-3 text-gray-500 whitespace-nowrap">
                      {format(new Date(report.created_at), 'MMM d, yyyy h:mm a')}
                    </td>
                    <td className="px-4 py-3">
                      {report.status === 'open' && (
                        <div className="flex gap-2">
                          <button
                            onClick={() => handleResolve(report.id, 'under_review')}
                            className="text-xs px-2 py-1 bg-yellow-100 text-yellow-800 rounded hover:bg-yellow-200"
                          >
                            Review
                          </button>
                          <button
                            onClick={() => handleResolve(report.id, 'resolved')}
                            className="text-xs px-2 py-1 bg-green-100 text-green-800 rounded hover:bg-green-200"
                          >
                            Resolve
                          </button>
                          <button
                            onClick={() => handleResolve(report.id, 'dismissed')}
                            className="text-xs px-2 py-1 bg-gray-100 text-gray-800 rounded hover:bg-gray-200"
                          >
                            Dismiss
                          </button>
                        </div>
                      )}
                      {report.status === 'under_review' && (
                        <div className="flex gap-2">
                          <button
                            onClick={() => handleResolve(report.id, 'resolved')}
                            className="text-xs px-2 py-1 bg-green-100 text-green-800 rounded hover:bg-green-200"
                          >
                            Resolve
                          </button>
                          <button
                            onClick={() => handleResolve(report.id, 'dismissed')}
                            className="text-xs px-2 py-1 bg-gray-100 text-gray-800 rounded hover:bg-gray-200"
                          >
                            Dismiss
                          </button>
                        </div>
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
          <div className="px-4 py-3 border-t flex items-center justify-between">
            <div className="text-sm text-gray-500">
              Page {page + 1} · {reports.length} result{reports.length !== 1 ? 's' : ''}
            </div>
            <div className="flex gap-2">
              <button
                onClick={() => setPage((p) => Math.max(0, p - 1))}
                disabled={page === 0}
                className="px-3 py-1 text-sm border rounded disabled:opacity-50 hover:bg-gray-50"
              >
                Previous
              </button>
              <button
                onClick={() => setPage((p) => p + 1)}
                disabled={reports.length < pageSize}
                className="px-3 py-1 text-sm border rounded disabled:opacity-50 hover:bg-gray-50"
              >
                Next
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
