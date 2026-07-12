import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useNavigate } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import {
  useAllCampaigns,
  useReviewCampaign,
  campaignStatusLabels,
  campaignStatusColors,
} from '../../hooks/useCampaigns';
import { ensureAlumniGivingItemForGroupCampaign } from '../../api/alumniGiving';
import { format } from 'date-fns';
import {
  CheckCircle,
  XCircle,
  PauseCircle,
  PlayCircle,
  Flag,
  Ban,
  AlertTriangle,
  Loader2,
} from 'lucide-react';

const decisionButtons = [
  { key: 'approve', label: 'Approve', icon: CheckCircle, color: 'bg-green-600 hover:bg-green-700 text-white' },
  { key: 'reject', label: 'Reject', icon: XCircle, color: 'bg-red-600 hover:bg-red-700 text-white' },
  { key: 'pause', label: 'Pause', icon: PauseCircle, color: 'bg-orange-600 hover:bg-orange-700 text-white' },
  { key: 'resume', label: 'Resume', icon: PlayCircle, color: 'bg-blue-600 hover:bg-blue-700 text-white' },
  { key: 'complete', label: 'Complete', icon: Flag, color: 'bg-blue-800 hover:bg-blue-900 text-white' },
  { key: 'cancel', label: 'Cancel', icon: Ban, color: 'bg-gray-600 hover:bg-gray-700 text-white' },
];

const decisionsRequiringNotes = ['reject', 'pause', 'cancel'];

export default function CampaignReviewQueue() {
  const { isAdmin, getUserRole } = useAuth();
  const userRole = typeof getUserRole === 'function' ? getUserRole() : null;
  const canAccess = isAdmin || userRole === 'admin' || userRole === 'super_admin';
  const navigate = useNavigate();

  const [statusFilter, setStatusFilter] = useState('');
  const { data: campaigns, isLoading } = useAllCampaigns(statusFilter || undefined);
  const reviewMutation = useReviewCampaign();

  const [actionCampaign, setActionCampaign] = useState(null);
  const [actionDecision, setActionDecision] = useState('');
  const [actionNotes, setActionNotes] = useState('');

  if (!canAccess) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <h2 className="text-xl font-bold text-red-600">Access Denied</h2>
        <p className="text-gray-600 mt-2">You do not have permission to view this page.</p>
      </div>
    );
  }

  const openActionModal = (campaign, decision) => {
    setActionCampaign(campaign);
    setActionDecision(decision);
    setActionNotes('');
  };

  const closeActionModal = () => {
    setActionCampaign(null);
    setActionDecision('');
    setActionNotes('');
  };

  const handleConfirm = async () => {
    if (!actionCampaign || !actionDecision) return;
    if (decisionsRequiringNotes.includes(actionDecision) && (!actionNotes || !actionNotes.trim())) {
      toast.error('Notes are required for this action');
      return;
    }
    try {
      const result = await reviewMutation.mutateAsync({
        campaignId: actionCampaign.id,
        decision: actionDecision,
        notes: actionNotes.trim() || null,
      });
      if (result === null) {
        toast.error('Self-review is not permitted. Another admin must review this campaign.');
        closeActionModal();
        return;
      }
      toast.success(`Campaign ${actionDecision}d successfully`);

      // P0D: Bridge campaign status to Alumni Giving hub (non-blocking)
      try {
        await ensureAlumniGivingItemForGroupCampaign(actionCampaign.id);
      } catch {
        // Non-blocking: bridge failure should not break campaign review
      }

      closeActionModal();
    } catch (err) {
      toast.error(err?.message || 'Action failed');
    }
  };

  const visibleCampaigns = (campaigns || []).filter((c) => {
    if (!statusFilter) return true;
    return c.status === statusFilter;
  });

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-900 mb-2">Campaign Review Queue</h1>
      <p className="text-gray-600 mb-6">Review and manage group campaigns.</p>

      {/* P0I: Alumni Giving redirect banner */}
      <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <PlayCircle className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-blue-800">
          <p className="font-medium mb-1">Campaign contributions are now managed in Contributions</p>
          <p>
            Campaign review and approval remain here. Contribution verification is handled in the Alumni Giving queue.
          </p>
          <button
            onClick={() => window.location.href = '/admin/alumni-giving/verification'}
            className="mt-2 text-blue-700 font-medium hover:underline"
          >
            Go to Contributions Verification Queue &rarr;
          </button>
        </div>
      </div>

      {/* Compliance Disclaimer */}
      <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <AlertTriangle className="w-5 h-5 text-amber-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-amber-800">
          <p className="font-medium mb-1">Compliance Notice</p>
          <p>
            Campaigns are institution/community records inside ForgeCircle. Tax benefit, 80G, FCRA,
            foreign contribution, and official contribution receipt support are disabled unless separately
            enabled and legally approved by the institution.
          </p>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap items-center gap-3 mb-6">
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"
        >
          <option value="">All Statuses</option>
          {Object.entries(campaignStatusLabels).map(([key, label]) => (
            <option key={key} value={key}>{label}</option>
          ))}
        </select>
        <span className="text-sm text-gray-500">{visibleCampaigns.length} campaigns</span>
      </div>

      {/* Campaigns Table */}
      {isLoading ? (
        <div className="text-center py-12 text-gray-500">
          <Loader2 className="w-8 h-8 animate-spin mx-auto mb-3" />
          Loading campaigns...
        </div>
      ) : visibleCampaigns.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-8 text-center">
          <p className="text-gray-600">No campaigns found.</p>
        </div>
      ) : (
        <div className="bg-white rounded-lg border shadow-sm overflow-hidden">
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Campaign</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Group</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Goal</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Dates</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-200">
                {visibleCampaigns.map((campaign) => {
                  const statusClass = campaignStatusColors[campaign.status] || 'bg-gray-100 text-gray-800';
                  return (
                    <tr key={campaign.id} className="hover:bg-gray-50">
                      <td className="px-4 py-3">
                        <div>
                          <p
                            className="font-medium text-gray-900 cursor-pointer hover:text-blue-600"
                            onClick={() => navigate(`/groups/${campaign.group_id}/campaigns/${campaign.id}`)}
                          >
                            {campaign.title}
                          </p>
                          <p className="text-xs text-gray-500">
                            by {campaign.creator?.full_name || 'Unknown'}
                          </p>
                        </div>
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-600">
                        {campaign.group?.name || 'Unknown'}
                      </td>
                      <td className="px-4 py-3">
                        <span className={`inline-flex px-2 py-0.5 text-xs font-medium rounded-full ${statusClass}`}>
                          {campaignStatusLabels[campaign.status] || campaign.status}
                        </span>
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-600">
                        {campaign.goal_amount ? `₹${parseFloat(campaign.goal_amount).toLocaleString()}` : '—'}
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-600 whitespace-nowrap">
                        {campaign.starts_at ? format(new Date(campaign.starts_at), 'MMM d') : '—'}
                        {campaign.ends_at ? ` – ${format(new Date(campaign.ends_at), 'MMM d')}` : ''}
                      </td>
                      <td className="px-4 py-3">
                        <div className="flex flex-wrap gap-1.5">
                          {decisionButtons
                            .filter((db) => {
                              // Filter valid transitions based on current status
                              const s = campaign.status;
                              if (db.key === 'approve') return s === 'draft' || s === 'admin_review';
                              if (db.key === 'reject') return s === 'draft' || s === 'admin_review';
                              if (db.key === 'pause') return s === 'active';
                              if (db.key === 'resume') return s === 'paused';
                              if (db.key === 'complete') return s === 'active';
                              if (db.key === 'cancel') return s === 'active' || s === 'paused';
                              return false;
                            })
                            .map((db) => (
                              <button
                                key={db.key}
                                onClick={() => openActionModal(campaign, db.key)}
                                disabled={reviewMutation.isPending}
                                className={`inline-flex items-center gap-1 px-2 py-1 text-xs font-medium rounded transition-colors disabled:opacity-50 ${db.color}`}
                                title={db.label}
                              >
                                <db.icon className="w-3.5 h-3.5" />
                                {db.label}
                              </button>
                            ))}
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Action Modal */}
      {actionCampaign && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="bg-white rounded-xl shadow-xl w-full max-w-md p-6">
            <h3 className="text-lg font-bold mb-2">
              {decisionButtons.find((d) => d.key === actionDecision)?.label} Campaign
            </h3>
            <p className="text-gray-600 mb-4">
              <span className="font-medium text-gray-900">{actionCampaign.title}</span>
            </p>
            <div className="mb-4">
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Notes {decisionsRequiringNotes.includes(actionDecision) && <span className="text-red-500">*</span>}
              </label>
              <textarea
                rows={3}
                value={actionNotes}
                onChange={(e) => setActionNotes(e.target.value)}
                placeholder="Reason for this action..."
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
              />
            </div>
            <div className="flex gap-3">
              <button
                onClick={closeActionModal}
                className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
              >
                Cancel
              </button>
              <button
                onClick={handleConfirm}
                disabled={reviewMutation.isPending || (decisionsRequiringNotes.includes(actionDecision) && !actionNotes.trim())}
                className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors disabled:opacity-50"
              >
                {reviewMutation.isPending ? 'Processing...' : 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

