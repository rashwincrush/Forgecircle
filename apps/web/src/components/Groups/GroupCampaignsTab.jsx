import React, { useState, useEffect, useRef } from 'react';
import PropTypes from 'prop-types';
import { useNavigate } from 'react-router-dom';
import { useFocusTrap } from '../../hooks/useFocusTrap';
import { useAuth } from '../../contexts/AuthContext';
import { isAlumni } from '../../utils/roleIdentity';
import { useFeatureFlagChecker } from '../../hooks/useFeatureFlag';
import {
  useGroupCampaigns,
  useCreateCampaign,
  campaignStatusLabels,
  campaignStatusColors,
} from '../../hooks/useCampaigns';
import { ensureAlumniGivingItemForGroupCampaign } from '../../api/alumniGiving';
import { toast } from 'react-hot-toast';
import {
  Plus,
  HeartHandshake,
  Target,
  Calendar,
  Users,
  Lock,
} from 'lucide-react';
import { format } from 'date-fns';
import LinkedGivingWidget from '../AlumniGiving/LinkedGivingWidget';
import { useAlumniGivingItemsForEntity } from '../../hooks/useAlumniGiving';

export default function GroupCampaignsTab({ groupId, isAdmin, isModerator }) {
  const { user, userRole, isAdminLike } = useAuth();
  const navigate = useNavigate();
  const isEnabled = useFeatureFlagChecker();
  const campaignsEnabled = isEnabled('group_campaigns_enabled');

  const { data: campaigns, isLoading } = useGroupCampaigns(groupId);
  const hubEnabled = isEnabled('alumni_giving_enabled');
  const { data: hubItems } = useAlumniGivingItemsForEntity('group', groupId);

  const campaignHubMap = React.useMemo(() => {
    const map = {};
    if (!hubItems) return map;
    hubItems.forEach((item) => {
      if (item.legacy_source_type === 'group_campaign' && item.legacy_source_id) {
        map[item.legacy_source_id] = item;
      }
    });
    return map;
  }, [hubItems]);

  const createMutation = useCreateCampaign();
  const [showCreate, setShowCreate] = useState(false);
  const modalRef = useRef(null);

  useFocusTrap(modalRef, showCreate, () => setShowCreate(false));

  useEffect(() => {
    if (!showCreate) return;
    requestAnimationFrame(() => {
      const firstInput = modalRef.current?.querySelector('input, textarea, select, button');
      if (firstInput) firstInput.focus();
    });
  }, [showCreate]);

  const [form, setForm] = useState({
    title: '',
    description: '',
    goalAmount: '',
    startsAt: '',
    endsAt: '',
    allowAnonymous: false,
    complianceDisclaimer: '',
  });

  if (!campaignsEnabled) {
    return (
      <div className="bg-white rounded-lg shadow-sm border p-8 text-center">
        <Lock className="w-10 h-10 text-gray-400 mx-auto mb-3" />
        <p className="text-gray-600">Group campaigns are not enabled yet.</p>
      </div>
    );
  }

  const visibleCampaigns = (campaigns || []).filter((c) => {
    if (isAdmin || isModerator) return true;
    if (c.created_by === user?.id) return true;
    return ['active', 'completed'].includes(c.status);
  });

  const handleCreate = async (e) => {
    e.preventDefault();
    try {
      const data = await createMutation.mutateAsync({
        groupId,
        title: form.title,
        description: form.description,
        goalAmount: form.goalAmount ? parseFloat(form.goalAmount) : null,
        startsAt: form.startsAt || null,
        endsAt: form.endsAt || null,
        allowAnonymous: form.allowAnonymous,
        complianceDisclaimer:
          form.complianceDisclaimer ||
          'This campaign is an institution/community campaign record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.',
      });
      toast.success('Campaign created as draft.');

      // P0D: Bridge campaign to Alumni Giving hub (non-blocking)
      if (data?.id) {
        try {
          await ensureAlumniGivingItemForGroupCampaign(data.id);
        } catch {
          // Non-blocking: bridge failure should not break campaign creation
        }
      }

      setShowCreate(false);
      setForm({
        title: '',
        description: '',
        goalAmount: '',
        startsAt: '',
        endsAt: '',
        allowAnonymous: false,
        complianceDisclaimer: '',
      });
    } catch (err) {
      toast.error(err?.message || 'Failed to create campaign');
    }
  };

  const progressPct = (campaign) => {
    if (!campaign.goal_amount || campaign.goal_amount <= 0) return 0;
    const raised = parseFloat(campaign.raised_amount || 0);
    return Math.min(100, Math.round((raised / campaign.goal_amount) * 100));
  };

  return (
    <div>
      {/* Header */}
      <div className="flex items-center justify-between mb-6">
        <h3 className="text-lg font-semibold text-gray-900 flex items-center gap-2">
          <HeartHandshake className="w-5 h-5 text-blue-600" />
          Campaigns
        </h3>
        {(isAdmin || isModerator) && (
          <button
            onClick={() => setShowCreate(true)}
            className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500"
          >
            <Plus className="w-4 h-4" />
            New Campaign
          </button>
        )}
      </div>

      {/* Create Modal */}
      {showCreate && (
        <div
          ref={modalRef}
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
          role="dialog"
          aria-modal="true"
          aria-labelledby="create-campaign-title"
          onClick={(e) => { if (e.target === e.currentTarget) setShowCreate(false); }}
        >
          <div className="bg-white rounded-xl shadow-xl w-full max-w-lg max-h-[90vh] overflow-y-auto p-6">
            <h4 id="create-campaign-title" className="text-lg font-bold mb-4">Create Campaign</h4>
            <form onSubmit={handleCreate} className="space-y-4" aria-describedby="campaign-form-error">
              <div aria-live="polite" id="campaign-form-error" className="sr-only" />
              <div>
                <label htmlFor="campaign-title" className="block text-sm font-medium text-gray-700 mb-1">Title *</label>
                <input
                  id="campaign-title"
                  required
                  value={form.title}
                  onChange={(e) => setForm((f) => ({ ...f, title: e.target.value }))}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="e.g., Alumni Scholarship Fund"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Description</label>
                <textarea
                  rows={3}
                  value={form.description}
                  onChange={(e) => setForm((f) => ({ ...f, description: e.target.value }))}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="What is this campaign for?"
                />
              </div>
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Goal Amount (INR)</label>
                  <input
                    type="number"
                    min="0"
                    step="0.01"
                    value={form.goalAmount}
                    onChange={(e) => setForm((f) => ({ ...f, goalAmount: e.target.value }))}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                    placeholder="50000"
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Allow Anonymous</label>
                  <div className="flex items-center h-10">
                    <input
                      type="checkbox"
                      checked={form.allowAnonymous}
                      onChange={(e) => setForm((f) => ({ ...f, allowAnonymous: e.target.checked }))}
                      className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                    />
                    <span className="ml-2 text-sm text-gray-600">Yes</span>
                  </div>
                </div>
              </div>
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Start Date</label>
                  <input
                    type="date"
                    value={form.startsAt}
                    onChange={(e) => setForm((f) => ({ ...f, startsAt: e.target.value }))}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">End Date</label>
                  <input
                    type="date"
                    value={form.endsAt}
                    onChange={(e) => setForm((f) => ({ ...f, endsAt: e.target.value }))}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                  />
                </div>
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Compliance Disclaimer</label>
                <textarea
                  rows={2}
                  value={form.complianceDisclaimer}
                  onChange={(e) => setForm((f) => ({ ...f, complianceDisclaimer: e.target.value }))}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                  placeholder="Legal disclaimer shown to contributors..."
                  defaultValue="This campaign is an institution/community campaign record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution."
                />
              </div>
              <div className="flex gap-3 pt-2">
                <button
                  type="button"
                  onClick={() => setShowCreate(false)}
                  className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={createMutation.isPending || !form.title.trim()}
                  className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors disabled:opacity-50"
                >
                  {createMutation.isPending ? 'Creating...' : 'Create Draft'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Campaigns List */}
      {isLoading ? (
        <div className="text-center py-12 text-gray-500">Loading campaigns...</div>
      ) : visibleCampaigns.length === 0 ? (
        <div className="bg-white rounded-lg shadow-sm border p-8 text-center">
          <HeartHandshake className="w-12 h-12 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">No campaigns yet</p>
          <p className="text-gray-500 text-sm">
            {(isAdmin || isModerator)
              ? 'Create a campaign to support your group\'s goals.'
              : 'Check back later for active campaigns.'}
          </p>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {visibleCampaigns.map((campaign) => {
            const pct = progressPct(campaign);
            const statusClass = campaignStatusColors[campaign.status] || 'bg-gray-100 text-gray-800';
            const isActive = campaign.status === 'active';
            return (
              <div
                key={campaign.id}
                onClick={() => navigate(`/groups/${groupId}/campaigns/${campaign.id}`)}
                className="bg-white rounded-lg border shadow-sm hover:shadow-md transition-shadow p-5 cursor-pointer"
              >
                <div className="flex items-start justify-between mb-2">
                  <h4 className="font-semibold text-gray-900 line-clamp-1">{campaign.title}</h4>
                  <span className={`inline-flex px-2 py-0.5 text-xs font-medium rounded-full whitespace-nowrap ${statusClass}`}>
                    {campaignStatusLabels[campaign.status] || campaign.status}
                  </span>
                </div>
                <p className="text-sm text-gray-600 line-clamp-2 mb-3">{campaign.description}</p>

                {campaign.goal_amount > 0 && (
                  <div className="mb-3">
                    <div className="flex items-center justify-between text-sm mb-1">
                      <span className="text-gray-600">{pct}% of goal</span>
                      <span className="font-medium text-gray-900">
                        ₹{parseFloat(campaign.raised_amount || 0).toLocaleString()} / ₹{parseFloat(campaign.goal_amount).toLocaleString()}
                      </span>
                    </div>
                    <div className="w-full bg-gray-200 rounded-full h-2">
                      <div
                        className="bg-blue-600 h-2 rounded-full transition-all"
                        style={{ width: `${pct}%` }}
                      />
                    </div>
                  </div>
                )}

                <div className="flex items-center gap-4 text-xs text-gray-500">
                  {campaign.starts_at && (
                    <span className="flex items-center gap-1">
                      <Calendar className="w-3.5 h-3.5" />
                      {format(new Date(campaign.starts_at), 'MMM d')}
                    </span>
                  )}
                  {campaign.ends_at && (
                    <span className="flex items-center gap-1">
                      <Target className="w-3.5 h-3.5" />
                      Ends {format(new Date(campaign.ends_at), 'MMM d')}
                    </span>
                  )}
                  {campaign.allow_anonymous && (
                    <span className="flex items-center gap-1">
                      <Users className="w-3.5 h-3.5" />
                      Anonymous allowed
                    </span>
                  )}
                </div>

                {isActive && (() => {
                  const hubItem = hubEnabled ? campaignHubMap[campaign.id] : null;
                  if (hubItem) {
                    if (!isAlumni(userRole) && !isAdminLike) return null;
                    return (
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          navigate(`/alumni-giving/${hubItem.id}`);
                        }}
                        className="mt-4 w-full inline-flex items-center justify-center gap-1.5 px-4 py-2 text-sm font-medium text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition-colors"
                      >
                        <HeartHandshake className="w-4 h-4" />
                        Contribute via Contributions
                      </button>
                    );
                  }
                  return (
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        navigate(`/groups/${groupId}/campaigns/${campaign.id}`);
                      }}
                      className="mt-4 w-full inline-flex items-center justify-center gap-1.5 px-4 py-2 text-sm font-medium text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition-colors"
                    >
                      <HeartHandshake className="w-4 h-4" />
                      Contribute
                    </button>
                  );
                })()}
              </div>
            );
          })}
        </div>
      )}

      {/* P0B: Alumni Giving Hub contextual widget */}
      <div className="mt-6">
        <LinkedGivingWidget entityType="group" entityId={groupId} />
      </div>
    </div>
  );
}

GroupCampaignsTab.propTypes = {
  groupId: PropTypes.string.isRequired,
  isAdmin: PropTypes.bool,
  isModerator: PropTypes.bool,
};
