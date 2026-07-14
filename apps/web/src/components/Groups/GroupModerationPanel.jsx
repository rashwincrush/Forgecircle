import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { toast } from 'react-hot-toast';
import { format } from 'date-fns';
import {
  ShieldAlert,
  CheckCircle2,
  Trash2,
  AlertTriangle,
  Archive,
  Loader2,
  RefreshCw,
  FileText,
  ScrollText,
  Clock,
  User,
} from 'lucide-react';
import {
  getGroupReports,
  resolveGroupReport,
  getGroupModerationLog,
} from '../../api/groups';
import { getFriendlyErrorMessage } from '../../utils/errors';

/* ------------------------------------------------------------------ */
/*  GroupModerationPanel                                               */
/*  - Shows reported posts with reason, reporter, status               */
/*  - Allows group admins to approve / remove / warn / archive         */
/*  - Shows moderation audit log                                       */
/*  - Shows archived / closed reports                                  */
/* ------------------------------------------------------------------ */

const STATUS_FILTERS = [
  { key: 'open', label: 'Open', icon: AlertTriangle, color: 'text-red-600' },
  { key: 'resolved', label: 'Resolved', icon: CheckCircle2, color: 'text-green-600' },
  { key: 'removed', label: 'Removed', icon: Trash2, color: 'text-gray-600' },
  { key: 'approved', label: 'Approved', icon: CheckCircle2, color: 'text-blue-600' },
  { key: 'archived', label: 'Archived', icon: Archive, color: 'text-gray-400' },
  { key: 'all', label: 'All', icon: FileText, color: 'text-gray-600' },
];

const STATUS_BADGE = {
  open: 'bg-red-100 text-red-700 border-red-200',
  resolved: 'bg-green-100 text-green-700 border-green-200',
  removed: 'bg-gray-200 text-gray-700 border-gray-300',
  approved: 'bg-blue-100 text-blue-700 border-blue-200',
  archived: 'bg-gray-100 text-gray-500 border-gray-200',
};

function displayName(profile) {
  if (!profile) return 'Unknown user';
  return profile.full_name || `${profile.first_name || ''} ${profile.last_name || ''}`.trim() || 'Unknown user';
}

export default function GroupModerationPanel({ groupId, isAdmin, isModerator }) {
  const [activeView, setActiveView] = useState('reports'); // 'reports' | 'log'
  const [statusFilter, setStatusFilter] = useState('open');
  const [reports, setReports] = useState([]);
  const [auditLog, setAuditLog] = useState([]);
  const [loading, setLoading] = useState(true);
  const [logLoading, setLogLoading] = useState(false);
  const [actionLoading, setActionLoading] = useState(null); // reportId being acted on
  const [notesMap, setNotesMap] = useState({}); // { [reportId]: notes }
  const [confirmAction, setConfirmAction] = useState(null); // { reportId, action }

  const canModerate = isAdmin || isModerator;

  const fetchReports = useCallback(async () => {
    setLoading(true);
    try {
      const data = await getGroupReports(groupId, statusFilter);
      setReports(data || []);
    } catch (err) {
      toast.error(getFriendlyErrorMessage(err, 'Failed to load reports'));
    } finally {
      setLoading(false);
    }
  }, [groupId, statusFilter]);

  const fetchAuditLog = useCallback(async () => {
    setLogLoading(true);
    try {
      const data = await getGroupModerationLog(groupId);
      setAuditLog(data || []);
    } catch (err) {
      // Audit log may be admin-only; show friendly message
      setAuditLog([]);
    } finally {
      setLogLoading(false);
    }
  }, [groupId]);

  useEffect(() => {
    fetchReports();
  }, [fetchReports]);

  useEffect(() => {
    if (activeView === 'log') fetchAuditLog();
  }, [activeView, fetchAuditLog]);

  const handleResolve = useCallback(async (reportId, action) => {
    setActionLoading(reportId);
    try {
      const notes = notesMap[reportId] || '';
      await resolveGroupReport(reportId, action, notes);
      const actionLabel = {
        remove: 'removed',
        approve: 'approved',
        warn: 'warned',
        archive: 'archived',
      }[action] || action;
      toast.success(`Report ${actionLabel} successfully`);
      setConfirmAction(null);
      setNotesMap((prev) => ({ ...prev, [reportId]: '' }));
      fetchReports();
      if (activeView === 'log') fetchAuditLog();
    } catch (err) {
      toast.error(getFriendlyErrorMessage(err, 'Failed to resolve report'));
    } finally {
      setActionLoading(null);
    }
  }, [notesMap, fetchReports, fetchAuditLog, activeView]);

  const openCount = reports.filter((r) => r.status === 'open').length;

  if (!canModerate) {
    return (
      <div className="bg-white rounded-lg shadow-md p-8 text-center">
        <ShieldAlert className="h-10 w-10 text-gray-300 mx-auto mb-3" />
        <p className="text-gray-600">Only group admins and moderators can access the moderation panel.</p>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {/* View toggle */}
      <div className="flex items-center gap-2">
        <button
          onClick={() => setActiveView('reports')}
          className={`inline-flex items-center px-4 py-2 rounded-lg text-sm font-medium transition-colors ${
            activeView === 'reports'
              ? 'bg-blue-600 text-white'
              : 'bg-white text-gray-700 border border-gray-300 hover:bg-gray-50'
          }`}
        >
          <AlertTriangle className="w-4 h-4 mr-1.5" />
          Reports
          {openCount > 0 && (
            <span className="ml-1.5 px-1.5 py-0.5 bg-red-500 text-white rounded-full text-xs font-bold">
              {openCount}
            </span>
          )}
        </button>
        <button
          onClick={() => setActiveView('log')}
          className={`inline-flex items-center px-4 py-2 rounded-lg text-sm font-medium transition-colors ${
            activeView === 'log'
              ? 'bg-blue-600 text-white'
              : 'bg-white text-gray-700 border border-gray-300 hover:bg-gray-50'
          }`}
        >
          <ScrollText className="w-4 h-4 mr-1.5" />
          Audit Log
        </button>
        <button
          onClick={() => (activeView === 'reports' ? fetchReports() : fetchAuditLog())}
          className="ml-auto inline-flex items-center px-3 py-2 text-sm text-gray-600 bg-white border border-gray-300 rounded-lg hover:bg-gray-50"
        >
          <RefreshCw className={`w-4 h-4 mr-1 ${loading || logLoading ? 'animate-spin' : ''}`} />
          Refresh
        </button>
      </div>

      {/* Reports view */}
      {activeView === 'reports' && (
        <>
          {/* Status filter chips */}
          <div className="flex flex-wrap gap-2">
            {STATUS_FILTERS.map((f) => {
              const Icon = f.icon;
              return (
                <button
                  key={f.key}
                  onClick={() => setStatusFilter(f.key)}
                  className={`inline-flex items-center px-3 py-1.5 rounded-full text-xs font-medium border transition-colors ${
                    statusFilter === f.key
                      ? 'bg-gray-800 text-white border-gray-800'
                      : 'bg-white text-gray-600 border-gray-300 hover:bg-gray-50'
                  }`}
                >
                  <Icon className={`w-3.5 h-3.5 mr-1 ${statusFilter === f.key ? 'text-white' : f.color}`} />
                  {f.label}
                </button>
              );
            })}
          </div>

          {/* Reports list */}
          {loading ? (
            <div className="bg-white rounded-lg shadow-md p-8 text-center text-gray-500">
              <Loader2 className="h-6 w-6 animate-spin mx-auto mb-2" />
              Loading reports...
            </div>
          ) : reports.length === 0 ? (
            <div className="bg-white rounded-lg shadow-md p-8 text-center">
              <CheckCircle2 className="h-10 w-10 text-green-300 mx-auto mb-3" />
              <p className="text-gray-600 font-medium">No {statusFilter !== 'all' ? statusFilter : ''} reports</p>
              <p className="text-sm text-gray-400 mt-1">All clear for now.</p>
            </div>
          ) : (
            <div className="space-y-3">
              {reports.map((report) => {
                const post = report.group_posts;
                const author = post?.profiles;
                const reporter = report.profiles;
                const isClosed = ['removed', 'approved', 'archived'].includes(report.status);
                return (
                  <div
                    key={report.id}
                    className="bg-white rounded-lg shadow-md border border-gray-200 p-4"
                  >
                    {/* Header */}
                    <div className="flex items-start justify-between gap-3 mb-3">
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center gap-2 mb-1">
                          <span className={`px-2 py-0.5 rounded-full text-xs font-semibold border ${STATUS_BADGE[report.status] || STATUS_BADGE.open}`}>
                            {report.status}
                          </span>
                          <span className="text-xs text-gray-400 inline-flex items-center">
                            <Clock className="w-3 h-3 mr-1" />
                            {format(new Date(report.created_at), 'MMM d, yyyy h:mm a')}
                          </span>
                        </div>
                        <p className="text-sm text-gray-700">
                          <span className="font-medium">Reason:</span>{' '}
                          {report.reason || 'No reason provided'}
                        </p>
                        <p className="text-xs text-gray-500 mt-1 inline-flex items-center">
                          <User className="w-3 h-3 mr-1" />
                          Reported by {displayName(reporter)}
                        </p>
                      </div>
                    </div>

                    {/* Reported content */}
                    {post && (
                      <div className="bg-gray-50 rounded-md p-3 mb-3 border border-gray-100">
                        <p className="text-xs text-gray-500 mb-1">
                          Post by <span className="font-medium">{displayName(author)}</span>
                        </p>
                        <p className="text-sm text-gray-800 line-clamp-3">
                          {post.content}
                        </p>
                      </div>
                    )}

                    {/* Notes input (only for open reports) */}
                    {!isClosed && (
                      <div className="mb-3">
                        <input
                          type="text"
                          value={notesMap[report.id] || ''}
                          onChange={(e) => setNotesMap((prev) => ({ ...prev, [report.id]: e.target.value }))}
                          placeholder="Add moderation notes (optional)..."
                          className="w-full text-sm px-3 py-2 border border-gray-200 rounded-md focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                        />
                      </div>
                    )}

                    {/* Action buttons (only for open reports) */}
                    {!isClosed ? (
                      <div className="flex flex-wrap gap-2">
                        <button
                          onClick={() => setConfirmAction({ reportId: report.id, action: 'remove' })}
                          disabled={actionLoading === report.id}
                          className="inline-flex items-center px-3 py-1.5 text-xs font-medium text-white bg-red-600 rounded-md hover:bg-red-700 disabled:opacity-50"
                        >
                          {actionLoading === report.id ? <Loader2 className="w-3.5 h-3.5 mr-1 animate-spin" /> : <Trash2 className="w-3.5 h-3.5 mr-1" />}
                          Remove Content
                        </button>
                        <button
                          onClick={() => setConfirmAction({ reportId: report.id, action: 'approve' })}
                          disabled={actionLoading === report.id}
                          className="inline-flex items-center px-3 py-1.5 text-xs font-medium text-blue-700 bg-blue-50 border border-blue-200 rounded-md hover:bg-blue-100 disabled:opacity-50"
                        >
                          <CheckCircle2 className="w-3.5 h-3.5 mr-1" />
                          Approve
                        </button>
                        <button
                          onClick={() => handleResolve(report.id, 'warn')}
                          disabled={actionLoading === report.id}
                          className="inline-flex items-center px-3 py-1.5 text-xs font-medium text-yellow-700 bg-yellow-50 border border-yellow-200 rounded-md hover:bg-yellow-100 disabled:opacity-50"
                        >
                          <AlertTriangle className="w-3.5 h-3.5 mr-1" />
                          Warn
                        </button>
                        <button
                          onClick={() => handleResolve(report.id, 'archive')}
                          disabled={actionLoading === report.id}
                          className="inline-flex items-center px-3 py-1.5 text-xs font-medium text-gray-600 bg-gray-50 border border-gray-200 rounded-md hover:bg-gray-100 disabled:opacity-50"
                        >
                          <Archive className="w-3.5 h-3.5 mr-1" />
                          Archive
                        </button>
                      </div>
                    ) : (
                      <p className="text-xs text-gray-400 italic">This report has been closed.</p>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </>
      )}

      {/* Audit Log view */}
      {activeView === 'log' && (
        <div className="bg-white rounded-lg shadow-md border border-gray-200 overflow-hidden">
          {logLoading ? (
            <div className="p-8 text-center text-gray-500">
              <Loader2 className="h-6 w-6 animate-spin mx-auto mb-2" />
              Loading audit log...
            </div>
          ) : auditLog.length === 0 ? (
            <div className="p-8 text-center">
              <ScrollText className="h-10 w-10 text-gray-300 mx-auto mb-3" />
              <p className="text-gray-600 font-medium">No moderation actions logged yet</p>
              <p className="text-sm text-gray-400 mt-1">Actions taken on reports will appear here.</p>
            </div>
          ) : (
            <div className="divide-y divide-gray-100">
              {auditLog.map((entry) => {
                const actor = entry.profiles;
                const actionLabel = (entry.action || '').replace(/_/g, ' ');
                const isRemove = (entry.action || '').includes('remove');
                const isApprove = (entry.action || '').includes('approve');
                return (
                  <div key={entry.id} className="px-4 py-3 flex items-start gap-3">
                    <div className={`flex-shrink-0 p-2 rounded-full ${
                      isRemove ? 'bg-red-50' : isApprove ? 'bg-blue-50' : 'bg-gray-50'
                    }`}>
                      {isRemove ? (
                        <Trash2 className="w-4 h-4 text-red-500" />
                      ) : isApprove ? (
                        <CheckCircle2 className="w-4 h-4 text-blue-500" />
                      ) : (
                        <AlertTriangle className="w-4 h-4 text-yellow-500" />
                      )}
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="text-sm text-gray-800">
                        <span className="font-medium capitalize">{actionLabel}</span>
                        {' — '}
                        <span className="text-gray-600">{displayName(actor)}</span>
                      </p>
                      {entry.details?.notes && (
                        <p className="text-xs text-gray-500 mt-0.5">{entry.details.notes}</p>
                      )}
                      <p className="text-xs text-gray-400 mt-0.5 inline-flex items-center">
                        <Clock className="w-3 h-3 mr-1" />
                        {format(new Date(entry.created_at), 'MMM d, yyyy h:mm a')}
                      </p>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      )}

      {/* Confirmation dialog */}
      {confirmAction && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
            <div className="flex items-start gap-3 mb-4">
              <div className="flex-shrink-0 p-2 bg-red-50 rounded-full">
                <AlertTriangle className="w-5 h-5 text-red-600" />
              </div>
              <div>
                <h3 className="text-lg font-semibold text-gray-900">Confirm action</h3>
                <p className="text-sm text-gray-600 mt-1">
                  {confirmAction.action === 'remove'
                    ? 'This will remove the reported content and mark the report as resolved. This action affects all group members.'
                    : 'This will resolve the report with the selected action.'}
                </p>
              </div>
            </div>
            <div className="flex justify-end gap-2">
              <button
                onClick={() => setConfirmAction(null)}
                className="px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={() => handleResolve(confirmAction.reportId, confirmAction.action)}
                disabled={actionLoading === confirmAction.reportId}
                className={`px-4 py-2 text-sm font-medium text-white rounded-md disabled:opacity-50 ${
                  confirmAction.action === 'remove' ? 'bg-red-600 hover:bg-red-700' : 'bg-blue-600 hover:bg-blue-700'
                }`}
              >
                {actionLoading === confirmAction.reportId ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

GroupModerationPanel.propTypes = {
  groupId: PropTypes.string.isRequired,
  isAdmin: PropTypes.bool,
  isModerator: PropTypes.bool,
};
