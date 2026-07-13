import React, { useState, useEffect, useCallback } from 'react';
import { toast } from 'react-hot-toast';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import {
  Flag, ShieldAlert, User, MessageSquare, Users,
  AlertCircle, CheckCircle, X, Eye, Ban, AlertTriangle,
} from 'lucide-react';
import { format } from 'date-fns';
import { adminListReports, adminReportStats, adminResolveReport } from '../api/reports';
import { adminWarnUser, adminBlockUser } from '../api/warnings';
import logger from '../utils/logger';

const SOURCE_LABELS = {
  dm: { label: 'DM Message', icon: MessageSquare, color: 'blue' },
  group_post: { label: 'Group Post', icon: Users, color: 'purple' },
  profile: { label: 'Profile', icon: User, color: 'amber' },
};

const STATUS_CONFIG = {
  open: { label: 'Open', color: 'red', bg: 'bg-red-50', text: 'text-red-700', border: 'border-red-200' },
  reviewing: { label: 'Reviewing', color: 'amber', bg: 'bg-amber-50', text: 'text-amber-700', border: 'border-amber-200' },
  actioned: { label: 'Actioned', color: 'green', bg: 'bg-green-50', text: 'text-green-700', border: 'border-green-200' },
  dismissed: { label: 'Dismissed', color: 'gray', bg: 'bg-gray-50', text: 'text-gray-700', border: 'border-gray-200' },
};

export default function SupportReportsDashboard() {
  const { getUserRole } = useAuth();
  const contentReportsEnabled = useFeatureFlag('content_reports_enabled');
  const userRole = getUserRole?.();
  const isPlatformAdmin = userRole === 'admin' || userRole === 'super_admin';

  const [activeTab, setActiveTab] = useState('reports');
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(true);
  const [statusFilter, setStatusFilter] = useState('all');
  const [sourceFilter, setSourceFilter] = useState('all');
  const [stats, setStats] = useState({ total: 0, open: 0, reviewing: 0, actioned: 0, dismissed: 0, dm: 0, group_post: 0, profile: 0 });
  const [page, setPage] = useState(0);
  const [pageSize] = useState(20);
  const [actionModal, setActionModal] = useState(null); // { type: 'warn'|'block'|'dismiss', report } | null
  const [actionReason, setActionReason] = useState('');
  const [actionSubmitting, setActionSubmitting] = useState(false);

  const fetchReports = useCallback(async () => {
    setLoading(true);
    try {
      const { reports: data } = await adminListReports({
        status: statusFilter === 'all' ? null : statusFilter,
        source: sourceFilter === 'all' ? null : sourceFilter,
        page: page + 1,
        pageSize,
      });
      setReports(data);
    } catch (err) {
      logger.error('Failed to fetch reports:', err);
      toast.error('Failed to load reports');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, sourceFilter, page, pageSize]);

  const fetchStats = useCallback(async () => {
    try {
      const s = await adminReportStats();
      setStats(s);
    } catch (err) {
      logger.error('Failed to fetch report stats:', err);
    }
  }, []);

  useEffect(() => { fetchReports(); }, [fetchReports]);
  useEffect(() => { fetchStats(); }, [fetchStats]);

  if (!contentReportsEnabled) {
    return (
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12 text-center">
        <ShieldAlert className="w-12 h-12 text-gray-400 mx-auto mb-4" />
        <h2 className="text-lg font-semibold text-gray-900">Content Reports Disabled</h2>
        <p className="text-sm text-gray-500 mt-1">The content reporting module is currently turned off.</p>
      </div>
    );
  }

  const openActionModal = (type, report) => {
    setActionModal({ type, report });
    setActionReason('');
  };

  const closeActionModal = () => {
    setActionModal(null);
    setActionReason('');
    setActionSubmitting(false);
  };

  const handleAction = async () => {
    if (!actionModal) return;
    if (!actionReason.trim()) {
      toast.error('Please provide a reason');
      return;
    }

    const { type, report } = actionModal;
    setActionSubmitting(true);

    try {
      if (type === 'warn') {
        await adminWarnUser({
          targetUserId: report.target_user_id,
          reason: actionReason.trim(),
          reportId: report.id,
          groupId: report.group_id,
        });
        toast.success('Warning issued — user suspended for 7 days');
      } else if (type === 'block') {
        if (!isPlatformAdmin) {
          toast.error('Only platform admins can block users');
          return;
        }
        await adminBlockUser({
          targetUserId: report.target_user_id,
          reason: actionReason.trim(),
          reportId: report.id,
        });
        toast.success('User blocked');
      } else if (type === 'dismiss') {
        await adminResolveReport(report.id, 'dismissed', actionReason.trim());
        toast.success('Report dismissed');
      }
      closeActionModal();
      fetchReports();
      fetchStats();
    } catch (err) {
      logger.error('Action failed:', err);
      toast.error(err.message || 'Action failed');
    } finally {
      setActionSubmitting(false);
    }
  };

  const statCards = [
    { key: 'open', label: 'Open', icon: AlertCircle, color: 'red', bg: 'bg-red-50', text: 'text-red-700' },
    { key: 'reviewing', label: 'Reviewing', icon: Eye, color: 'amber', bg: 'bg-amber-50', text: 'text-amber-700' },
    { key: 'actioned', label: 'Actioned', icon: CheckCircle, color: 'green', bg: 'bg-green-50', text: 'text-green-700' },
    { key: 'dismissed', label: 'Dismissed', icon: X, color: 'gray', bg: 'bg-gray-50', text: 'text-gray-700' },
  ];

  return (
    <div className="min-h-screen bg-gray-50">
      <div className="max-w-7xl mx-auto px-4 py-6 sm:px-6 lg:px-8">
        {/* Header */}
        <div className="mb-6">
          <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-lg bg-red-100 flex items-center justify-center">
              <ShieldAlert className="w-5 h-5 text-red-700" strokeWidth={2.5} />
            </div>
            Support & Reports
          </h1>
          <p className="text-gray-500 mt-1.5 ml-11 text-sm">Review reports, issue warnings, and manage blocks</p>
        </div>

        {/* Tabs */}
        <div className="flex gap-1 mb-6 border-b border-gray-200">
          <button
            onClick={() => setActiveTab('reports')}
            className={`px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
              activeTab === 'reports' ? 'border-red-500 text-red-600' : 'border-transparent text-gray-500 hover:text-gray-700'
            }`}
          >
            Content Reports
          </button>
          <button
            onClick={() => setActiveTab('tickets')}
            className={`px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
              activeTab === 'tickets' ? 'border-red-500 text-red-600' : 'border-transparent text-gray-500 hover:text-gray-700'
            }`}
          >
            Support & Feedback
          </button>
        </div>

        {activeTab === 'reports' && (
          <>
            {/* Stats Cards */}
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
              {statCards.map((stat) => {
                const Icon = stat.icon;
                const isActive = statusFilter === stat.key;
                return (
                  <button
                    key={stat.key}
                    onClick={() => { setStatusFilter(isActive ? 'all' : stat.key); setPage(0); }}
                    className={`relative text-left rounded-xl border p-4 transition-all duration-200 ${
                      isActive ? `${stat.bg} ${stat.border || 'border-' + stat.color + '-200'} ring-2 ring-offset-2 ring-${stat.color}-400` : 'bg-white border-gray-200 hover:border-gray-300 hover:shadow-sm'
                    }`}
                  >
                    <div className="flex items-start justify-between">
                      <div className={`w-8 h-8 rounded-lg ${stat.bg} flex items-center justify-center ${stat.text}`}>
                        <Icon className="w-4 h-4" />
                      </div>
                      <span className={`text-2xl font-bold ${stat.text}`}>{stats[stat.key] || 0}</span>
                    </div>
                    <div className={`mt-2 text-sm font-medium ${isActive ? stat.text : 'text-gray-600'}`}>{stat.label}</div>
                  </button>
                );
              })}
            </div>

            {/* Source Filter */}
            <div className="flex gap-2 mb-4">
              {['all', 'dm', 'group_post', 'profile'].map((src) => (
                <button
                  key={src}
                  onClick={() => { setSourceFilter(src); setPage(0); }}
                  className={`px-3 py-1.5 rounded-lg text-sm font-medium transition-colors ${
                    sourceFilter === src ? 'bg-gray-900 text-white' : 'bg-white border border-gray-200 text-gray-600 hover:bg-gray-50'
                  }`}
                >
                  {src === 'all' ? 'All Sources' : SOURCE_LABELS[src]?.label || src}
                </button>
              ))}
            </div>

            {/* Reports List */}
            {loading ? (
              <div className="bg-white rounded-xl border border-gray-200 p-8 text-center text-gray-400">
                Loading reports...
              </div>
            ) : reports.length === 0 ? (
              <div className="bg-white rounded-xl border border-gray-200 p-8 text-center text-gray-400">
                <CheckCircle className="w-8 h-8 mx-auto mb-2 text-green-400" />
                No reports found. The community is behaving well.
              </div>
            ) : (
              <div className="space-y-3">
                {reports.map((report) => {
                  const srcCfg = SOURCE_LABELS[report.source] || SOURCE_LABELS.profile;
                  const SrcIcon = srcCfg.icon;
                  const statusCfg = STATUS_CONFIG[report.status] || STATUS_CONFIG.open;

                  return (
                    <div key={report.id} className="bg-white rounded-xl border border-gray-200 p-4 hover:shadow-sm transition-shadow">
                      <div className="flex items-start justify-between gap-4">
                        <div className="flex-1 min-w-0">
                          {/* Header row */}
                          <div className="flex items-center gap-2 mb-2">
                            <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-md text-xs font-medium ${srcCfg.color === 'blue' ? 'bg-blue-50 text-blue-700' : srcCfg.color === 'purple' ? 'bg-purple-50 text-purple-700' : 'bg-amber-50 text-amber-700'}`}>
                              <SrcIcon className="w-3 h-3" />
                              {srcCfg.label}
                            </span>
                            <span className={`inline-flex items-center px-2 py-0.5 rounded-md text-xs font-medium ${statusCfg.bg} ${statusCfg.text}`}>
                              {statusCfg.label}
                            </span>
                            {report.group_name && (
                              <span className="text-xs text-gray-500">in {report.group_name}</span>
                            )}
                            <span className="text-xs text-gray-400">{format(new Date(report.created_at), 'MMM d, yyyy h:mm a')}</span>
                          </div>

                          {/* Report details */}
                          <p className="text-sm font-medium text-gray-900">{report.reason}</p>
                          {report.details && <p className="text-sm text-gray-600 mt-1">{report.details}</p>}

                          {/* People */}
                          <div className="flex items-center gap-4 mt-2 text-xs text-gray-500">
                            <span>Reported: <span className="font-medium text-gray-700">{report.target_name || 'Unknown'}</span></span>
                            <span>By: <span className="font-medium text-gray-700">{report.reporter_name || 'Unknown'}</span></span>
                          </div>

                          {/* Resolution */}
                          {report.resolution && report.resolved_at && (
                            <p className="text-xs text-gray-400 mt-2">
                              Resolved as {report.resolution} on {format(new Date(report.resolved_at), 'MMM d, yyyy')}
                              {report.resolution_notes && ` — ${report.resolution_notes}`}
                            </p>
                          )}
                        </div>

                        {/* Action buttons */}
                        {report.status === 'open' && (
                          <div className="flex flex-col gap-2 shrink-0">
                            <button
                              onClick={() => openActionModal('warn', report)}
                              className="px-3 py-1.5 bg-amber-50 text-amber-700 border border-amber-200 rounded-lg text-xs font-medium hover:bg-amber-100 transition-colors flex items-center gap-1"
                            >
                              <AlertTriangle className="w-3.5 h-3.5" />
                              Warn User
                            </button>
                            {isPlatformAdmin && (
                              <button
                                onClick={() => openActionModal('block', report)}
                                className="px-3 py-1.5 bg-red-50 text-red-700 border border-red-200 rounded-lg text-xs font-medium hover:bg-red-100 transition-colors flex items-center gap-1"
                              >
                                <Ban className="w-3.5 h-3.5" />
                                Block User
                              </button>
                            )}
                            <button
                              onClick={() => openActionModal('dismiss', report)}
                              className="px-3 py-1.5 bg-gray-50 text-gray-600 border border-gray-200 rounded-lg text-xs font-medium hover:bg-gray-100 transition-colors"
                            >
                              Dismiss
                            </button>
                          </div>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>
            )}

            {/* Pagination */}
            {reports.length === pageSize && (
              <div className="flex justify-center mt-6">
                <button
                  onClick={() => setPage(p => p + 1)}
                  className="px-4 py-2 bg-white border border-gray-200 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-50"
                >
                  Load More
                </button>
              </div>
            )}
          </>
        )}

        {activeTab === 'tickets' && (
          <div className="bg-white rounded-xl border border-gray-200 p-8 text-center">
            <Flag className="w-8 h-8 mx-auto mb-3 text-gray-300" />
            <p className="text-gray-500 text-sm">Support tickets are managed via the Support Widget.</p>
            <p className="text-gray-400 text-xs mt-1">Users submit bugs, feature requests, and questions through the in-app support widget.</p>
          </div>
        )}
      </div>

      {/* Action Modal */}
      {actionModal && (
        <div
          className="fixed inset-0 bg-black bg-opacity-50 z-50 flex items-center justify-center p-4"
          onClick={closeActionModal}
        >
          <div
            className="bg-white rounded-xl shadow-2xl p-6 max-w-md w-full"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center gap-3 mb-4">
              <div className={`p-2.5 rounded-full ${actionModal.type === 'warn' ? 'bg-amber-100' : actionModal.type === 'block' ? 'bg-red-100' : 'bg-gray-100'}`}>
                {actionModal.type === 'warn' && <AlertTriangle className="w-5 h-5 text-amber-600" />}
                {actionModal.type === 'block' && <Ban className="w-5 h-5 text-red-600" />}
                {actionModal.type === 'dismiss' && <X className="w-5 h-5 text-gray-600" />}
              </div>
              <div>
                <h3 className="text-base font-semibold text-gray-900">
                  {actionModal.type === 'warn' && 'Issue Warning (7-day suspension)'}
                  {actionModal.type === 'block' && 'Block User'}
                  {actionModal.type === 'dismiss' && 'Dismiss Report'}
                </h3>
                <p className="text-xs text-gray-500">
                  {actionModal.type === 'warn' && 'User will be suspended from messaging and groups for 7 days'}
                  {actionModal.type === 'block' && 'User will be blocked from logging in until manually unblocked'}
                  {actionModal.type === 'dismiss' && 'No action will be taken against the reported user'}
                </p>
              </div>
            </div>

            {actionModal.type === 'block' && (
              <div className="mb-4 p-3 bg-red-50 border border-red-200 rounded-lg text-xs text-red-700">
                <p className="font-medium mb-1">This will:</p>
                <ul className="list-disc list-inside space-y-0.5">
                  <li>Block user from logging in</li>
                  <li>Withdraw job applications</li>
                  <li>Cancel mentorship relationships</li>
                  <li>Remove as event organizer</li>
                  <li>Cancel pending connections</li>
                </ul>
                <p className="mt-1.5">User must contact support@alumni.com to request reinstatement.</p>
              </div>
            )}

            <div className="mb-4">
              <label className="block text-sm font-medium text-gray-700 mb-1.5">Reason</label>
              <textarea
                value={actionReason}
                onChange={(e) => setActionReason(e.target.value)}
                placeholder="Enter reason for this action..."
                className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-red-500 focus:border-red-500"
                rows={3}
                maxLength={500}
              />
            </div>

            <div className="flex gap-3 justify-end">
              <button
                onClick={closeActionModal}
                className="px-4 py-2.5 bg-gray-200 text-gray-700 rounded-lg font-medium hover:bg-gray-300"
              >
                Cancel
              </button>
              <button
                onClick={handleAction}
                disabled={!actionReason.trim() || actionSubmitting}
                className={`px-4 py-2.5 text-white rounded-lg font-medium disabled:opacity-50 disabled:cursor-not-allowed ${
                  actionModal.type === 'warn' ? 'bg-amber-600 hover:bg-amber-700' :
                  actionModal.type === 'block' ? 'bg-red-600 hover:bg-red-700' :
                  'bg-gray-600 hover:bg-gray-700'
                }`}
              >
                {actionSubmitting ? 'Processing...' : actionModal.type === 'warn' ? 'Issue Warning' : actionModal.type === 'block' ? 'Block User' : 'Dismiss'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
