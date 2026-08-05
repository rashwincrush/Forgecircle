import React, { useState, useCallback } from 'react';
import { getNotificationAnalytics } from '../../api/admin';
import { useAuth } from '../../contexts/AuthContext';
import { DownloadIcon, BarChart3Icon } from 'lucide-react';
import logger from '../../utils/logger';
import useDataActionGuard from '../../hooks/useDataActionGuard';

/**
 * AdminNotificationAnalytics
 * Enterprise feature: Export notification analytics for admins
 * Shows delivery stats, read rates, type breakdowns
 */

const TIME_RANGES = [
  { value: '7d', label: 'Last 7 days' },
  { value: '30d', label: 'Last 30 days' },
  { value: '90d', label: 'Last 90 days' },
];

export default function AdminNotificationAnalytics() {
  const { isAdminLike } = useAuth();
  const { canExport, blockReason } = useDataActionGuard();
  const [range, setRange] = useState('30d');
  const [loading, setLoading] = useState(false);
  const [stats, setStats] = useState(null);
  const [error, setError] = useState(null);

  const fetchStats = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await getNotificationAnalytics(range);
      setStats(data || {});
    } catch (err) {
      logger.error('Failed to load notification analytics:', err);
      setError('Failed to load analytics. Please try again.');
    } finally {
      setLoading(false);
    }
  }, [range]);

  const exportCSV = useCallback(() => {
    if (!stats || !stats.rows) return;
    const headers = ['Type', 'Total Sent', 'Read Count', 'Unread Count', 'Read Rate %'];
    const rows = stats.rows.map((r) => [
      r.type,
      r.total_sent,
      r.read_count,
      r.unread_count,
      r.read_rate?.toFixed(2) || '0.00',
    ]);
    const csv = [headers, ...rows].map((r) => r.map((c) => `"${c}"`).join(',')).join('\n');
    const blob = new Blob([csv], { type: 'text/csv' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `notification-analytics-${range}-${new Date().toISOString().split('T')[0]}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  }, [stats, range]);

  if (!isAdminLike) {
    return (
      <div className="p-6">
        <p className="text-red-600">Access denied. Admin only.</p>
      </div>
    );
  }

  return (
    <div className="p-6 max-w-5xl mx-auto">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between mb-6 gap-3">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">Notification Analytics</h1>
          <p className="text-sm text-gray-500 mt-1">Enterprise analytics and export for notification delivery.</p>
        </div>
        <div className="flex items-center gap-2">
          <select
            value={range}
            onChange={(e) => setRange(e.target.value)}
            className="border rounded-md px-3 py-2 text-sm"
            aria-label="Time range"
          >
            {TIME_RANGES.map((r) => (
              <option key={r.value} value={r.value}>{r.label}</option>
            ))}
          </select>
          <button
            onClick={fetchStats}
            disabled={loading}
            className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-md text-sm hover:bg-ocean-700 disabled:opacity-50"
          >
            <BarChart3Icon className="w-4 h-4" />
            {loading ? 'Loading...' : 'Load'}
          </button>
          <button
            onClick={canExport ? exportCSV : undefined}
            disabled={!stats || !canExport}
            title={!canExport ? blockReason : ''}
            className="inline-flex items-center gap-2 px-4 py-2 border rounded-md text-sm hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <DownloadIcon className="w-4 h-4" />
            Export CSV
          </button>
        </div>
      </div>

      {error && (
        <div className="mb-4 p-4 bg-red-50 text-red-700 rounded-md text-sm">{error}</div>
      )}

      {stats && stats.rows && (
        <div className="bg-white rounded-lg border shadow-sm overflow-hidden">
          <table className="min-w-full text-sm">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-4 py-3 text-left font-medium text-gray-700">Type</th>
                <th className="px-4 py-3 text-right font-medium text-gray-700">Total Sent</th>
                <th className="px-4 py-3 text-right font-medium text-gray-700">Read</th>
                <th className="px-4 py-3 text-right font-medium text-gray-700">Unread</th>
                <th className="px-4 py-3 text-right font-medium text-gray-700">Read Rate</th>
              </tr>
            </thead>
            <tbody className="divide-y">
              {stats.rows.map((row) => (
                <tr key={row.type} className="hover:bg-gray-50">
                  <td className="px-4 py-3 font-medium text-gray-900">{row.type}</td>
                  <td className="px-4 py-3 text-right text-gray-700">{row.total_sent}</td>
                  <td className="px-4 py-3 text-right text-green-700">{row.read_count}</td>
                  <td className="px-4 py-3 text-right text-gray-500">{row.unread_count}</td>
                  <td className="px-4 py-3 text-right">
                    <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium ${
                      row.read_rate >= 70 ? 'bg-green-100 text-green-800' :
                      row.read_rate >= 40 ? 'bg-slate-100 text-slate-800' :
                      'bg-red-100 text-red-800'
                    }`}>
                      {row.read_rate?.toFixed(1)}%
                    </span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {stats.rows.length === 0 && (
            <div className="p-8 text-center text-gray-500">
              No data for selected period.
              <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                Try selecting a different date range or check back after notifications are sent.
              </div>
            </div>
          )}
        </div>
      )}

      {!stats && !loading && !error && (
        <div className="bg-gray-50 rounded-lg p-8 text-center text-gray-500">
          Click Load to fetch notification analytics.
        </div>
      )}
    </div>
  );
}
