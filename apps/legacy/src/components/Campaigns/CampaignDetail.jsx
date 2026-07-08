import React, { useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlags } from '../../hooks/usePayments';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import {
  useCampaign,
  useCampaignStats,
  useCampaignContributions,
  useSubmitCampaignContribution,
  useVerifyCampaignContribution,
  useConfirmCampaignContribution,
  campaignStatusLabels,
  campaignStatusColors,
  contributionStatusLabels,
  contributionStatusColors,
} from '../../hooks/useCampaigns';
import { useAlumniGivingItemsForEntity } from '../../hooks/useAlumniGiving';
import { toast } from 'react-hot-toast';
import { format } from 'date-fns';
import {
  ArrowLeft,
  HeartHandshake,
  Target,
  Calendar,
  Users,
  AlertTriangle,
  Lock,
  CheckCircle2,
  Loader2,
} from 'lucide-react';

export default function CampaignDetail() {
  const { groupId, campaignId } = useParams();
  const navigate = useNavigate();
  const { user, profile } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const campaignsEnabled = !!featureFlags?.group_campaigns_enabled;

  const { data: campaign, isLoading: campaignLoading } = useCampaign(campaignId);
  const { data: stats } = useCampaignStats(campaignId);
  const { data: contributions } = useCampaignContributions(campaignId);
  const submitMutation = useSubmitCampaignContribution();
  const verifyMutation = useVerifyCampaignContribution();
  const confirmMutation = useConfirmCampaignContribution();

  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const { data: hubItems } = useAlumniGivingItemsForEntity('group', campaignId);
  const hasHubItem = hubEnabled && (hubItems || []).length > 0;

  const [amount, setAmount] = useState('');
  const [contributorNote, setContributorNote] = useState('');
  const [proofReference, setProofReference] = useState('');
  const [isAnonymous, setIsAnonymous] = useState(false);
  const [showContribute, setShowContribute] = useState(false);
  const [adminNotes, setAdminNotes] = useState('');
  const [actionContribId, setActionContribId] = useState(null);

  const isSiteAdmin = profile?.is_admin === true;
  const canAdmin = isSiteAdmin || campaign?.creator?.id === user?.id;

  const pct =
    campaign?.goal_amount && campaign.goal_amount > 0
      ? Math.min(100, Math.round(((stats?.totalRaised || 0) / campaign.goal_amount) * 100))
      : 0;

  const myContribution = (contributions || []).find((c) => c.contributor_id === user?.id);
  const isActive = campaign?.status === 'active';

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!amount || parseFloat(amount) <= 0) {
      toast.error('Please enter a valid amount');
      return;
    }
    try {
      await submitMutation.mutateAsync({
        campaignId,
        amount: parseFloat(amount),
        isAnonymous,
        contributorNote,
        proofReference,
      });
      toast.success('Contribution submitted for verification.');
      setAmount('');
      setContributorNote('');
      setProofReference('');
      setIsAnonymous(false);
      setShowContribute(false);
    } catch (err) {
      toast.error(err?.message || 'Failed to submit contribution');
    }
  };

  const handleAdminAction = async (contributionId, decision) => {
    try {
      if (decision === 'confirm') {
        const result = await confirmMutation.mutateAsync({ contributionId });
        if (result === null) {
          toast.error('You cannot confirm your own contribution.');
          return;
        }
        toast.success('Contribution confirmed.');
      } else {
        if (decision === 'reject' && (!adminNotes || !adminNotes.trim())) {
          toast.error('Admin notes are required for reject actions');
          return;
        }
        const result = await verifyMutation.mutateAsync({
          contributionId,
          decision,
          notes: adminNotes.trim() || null,
        });
        if (result === null) {
          toast.error('You cannot verify your own contribution.');
          return;
        }
        toast.success(`Contribution ${decision}d.`);
      }
      setActionContribId(null);
      setAdminNotes('');
    } catch (err) {
      toast.error(err?.message || 'Action failed');
    }
  };

  if (!campaignsEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <Lock className="w-12 h-12 text-gray-400 mx-auto mb-4" />
        <h2 className="text-xl font-bold text-gray-900">Campaigns Not Enabled</h2>
        <p className="text-gray-600 mt-2">Group campaigns are not enabled yet.</p>
        <button
          onClick={() => navigate(`/groups/${groupId}`)}
          className="mt-4 inline-flex items-center gap-1.5 text-blue-600 hover:text-blue-800 font-medium"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to Group
        </button>
      </div>
    );
  }

  if (campaignLoading) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center text-gray-500">
        <Loader2 className="w-8 h-8 animate-spin mx-auto mb-3" />
        Loading campaign...
      </div>
    );
  }

  if (!campaign) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <h2 className="text-xl font-bold text-gray-900">Campaign Not Found</h2>
        <button
          onClick={() => navigate(`/groups/${groupId}`)}
          className="mt-4 inline-flex items-center gap-1.5 text-blue-600 hover:text-blue-800 font-medium"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to Group
        </button>
      </div>
    );
  }

  const statusClass = campaignStatusColors[campaign.status] || 'bg-gray-100 text-gray-800';

  return (
    <div className="max-w-4xl mx-auto px-4 py-8">
      {/* Breadcrumb */}
      <button
        onClick={() => navigate(`/groups/${groupId}`)}
        className="inline-flex items-center gap-1.5 text-sm text-gray-500 hover:text-gray-800 mb-4"
      >
        <ArrowLeft className="w-4 h-4" />
        Back to Group
      </button>

      {/* Header */}
      <div className="bg-white rounded-xl border shadow-sm p-6 mb-6">
        <div className="flex items-start justify-between mb-3">
          <div>
            <h1 className="text-2xl font-bold text-gray-900">{campaign.title}</h1>
            <p className="text-gray-600 mt-1">{campaign.description}</p>
          </div>
          <span className={`inline-flex px-3 py-1 text-sm font-medium rounded-full ${statusClass}`}>
            {campaignStatusLabels[campaign.status] || campaign.status}
          </span>
        </div>

        {/* Progress */}
        {campaign.goal_amount > 0 && (
          <div className="mb-4">
            <div className="flex items-center justify-between text-sm mb-1.5">
              <span className="text-gray-600">{pct}% of goal</span>
              <span className="font-semibold text-gray-900">
                ₹{(stats?.totalRaised || 0).toLocaleString()} / ₹{parseFloat(campaign.goal_amount).toLocaleString()}
              </span>
            </div>
            <div className="w-full bg-gray-200 rounded-full h-3">
              <div
                className="bg-blue-600 h-3 rounded-full transition-all"
                style={{ width: `${pct}%` }}
              />
            </div>
            <div className="flex items-center gap-4 mt-2 text-xs text-gray-500">
              <span className="flex items-center gap-1">
                <Users className="w-3.5 h-3.5" />
                {stats?.verifiedContributorCount || 0} contributors
              </span>
              {campaign.allow_anonymous && (
                <span className="flex items-center gap-1">
                  <HeartHandshake className="w-3.5 h-3.5" />
                  Anonymous allowed
                </span>
              )}
            </div>
          </div>
        )}

        {/* Meta */}
        <div className="flex flex-wrap items-center gap-4 text-sm text-gray-500 mt-4 pt-4 border-t border-gray-100">
          {campaign.starts_at && (
            <span className="flex items-center gap-1">
              <Calendar className="w-4 h-4" />
              Starts {format(new Date(campaign.starts_at), 'PPP')}
            </span>
          )}
          {campaign.ends_at && (
            <span className="flex items-center gap-1">
              <Target className="w-4 h-4" />
              Ends {format(new Date(campaign.ends_at), 'PPP')}
            </span>
          )}
          <span className="flex items-center gap-1">
            <Users className="w-4 h-4" />
            By {campaign.creator?.full_name || 'Group Admin'}
          </span>
        </div>
      </div>

      {/* Compliance Disclaimer */}
      <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <AlertTriangle className="w-5 h-5 text-amber-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-amber-800">
          <p className="font-medium mb-1">Important Notice</p>
          <p>
            {campaign.compliance_disclaimer ||
              'This campaign is an institution/community campaign record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.'}
          </p>
        </div>
      </div>

      {/* My Contribution Status */}
      {myContribution && (
        <div className="bg-white rounded-lg border shadow-sm p-5 mb-6">
          <h3 className="text-sm font-semibold text-gray-900 mb-2 flex items-center gap-2">
            <CheckCircle2 className="w-4 h-4 text-blue-600" />
            My Contribution
          </h3>
          <div className="flex items-center gap-3">
            <span className="text-lg font-bold text-gray-900">
              ₹{parseFloat(myContribution.amount).toLocaleString()}
            </span>
            <span
              className={`inline-flex px-2 py-0.5 text-xs font-medium rounded-full ${
                contributionStatusColors[myContribution.status] || 'bg-gray-100 text-gray-800'
              }`}
            >
              {contributionStatusLabels[myContribution.status] || myContribution.status}
            </span>
            {myContribution.is_anonymous && (
              <span className="text-xs text-gray-500">(Anonymous)</span>
            )}
          </div>
          {myContribution.contributor_note && (
            <p className="text-sm text-gray-600 mt-2">Note: {myContribution.contributor_note}</p>
          )}
        </div>
      )}

      {/* Contribute CTA */}
      {isActive && !myContribution && (
        <div className="bg-white rounded-lg border shadow-sm p-5 mb-6">
          {hasHubItem ? (
            <div className="space-y-3">
              <div className="bg-blue-50 border border-blue-200 rounded-lg p-3">
                <p className="text-sm text-blue-800 font-medium">
                  Campaign contributions are now managed via Alumni Giving.
                </p>
                <p className="text-xs text-blue-600 mt-1">
                  Please use the Alumni Giving link below to contribute. Legacy contribution records remain available for reference.
                </p>
              </div>
              {hubItems?.[0] && (
                <Link
                  to={`/alumni-giving/${hubItems[0].id}`}
                  className="w-full inline-flex items-center justify-center gap-2 px-6 py-3 text-white bg-blue-600 hover:bg-blue-700 rounded-lg font-medium transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500"
                >
                  <HeartHandshake className="w-5 h-5" />
                  Contribute via Alumni Giving
                </Link>
              )}
            </div>
          ) : (
            <>
              {!showContribute ? (
                <button
                  onClick={() => setShowContribute(true)}
                  className="w-full inline-flex items-center justify-center gap-2 px-6 py-3 text-white bg-blue-600 hover:bg-blue-700 rounded-lg font-medium transition-colors focus:outline-none focus:ring-2 focus:ring-blue-500"
                >
                  <HeartHandshake className="w-5 h-5" />
                  Contribute to this Campaign
                </button>
              ) : (
                <form onSubmit={handleSubmit} className="space-y-4">
                  <h3 className="font-semibold text-gray-900">Submit Contribution</h3>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Amount (INR) *</label>
                    <input
                      type="number"
                      min="1"
                      step="0.01"
                      required
                      value={amount}
                      onChange={(e) => setAmount(e.target.value)}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      placeholder="e.g., 1000"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Reference / UTR / Note
                    </label>
                    <input
                      type="text"
                      value={proofReference}
                      onChange={(e) => setProofReference(e.target.value)}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      placeholder="Transaction reference or note"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Personal Note (optional)</label>
                    <textarea
                      rows={2}
                      value={contributorNote}
                      onChange={(e) => setContributorNote(e.target.value)}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      placeholder="A short message with your contribution"
                    />
                  </div>
                  {campaign.allow_anonymous && (
                    <div className="flex items-center gap-2">
                      <input
                        type="checkbox"
                        checked={isAnonymous}
                        onChange={(e) => setIsAnonymous(e.target.checked)}
                        className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                      />
                      <span className="text-sm text-gray-700">Contribute anonymously</span>
                    </div>
                  )}
                  <div className="flex gap-3">
                    <button
                      type="button"
                      onClick={() => setShowContribute(false)}
                      className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
                    >
                      Cancel
                    </button>
                    <button
                      type="submit"
                      disabled={submitMutation.isPending}
                      className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors disabled:opacity-50"
                    >
                      {submitMutation.isPending ? 'Submitting...' : 'Submit'}
                    </button>
                  </div>
                </form>
              )}
            </>
          )}
        </div>
      )}

      {/* Recent Contributors (admin only or public if not anonymous) */}
      {(canAdmin || isActive) && contributions && contributions.length > 0 && (
        <div className="bg-white rounded-lg border shadow-sm p-5">
          <h3 className="text-sm font-semibold text-gray-900 mb-3">Recent Contributions</h3>
          <div className="space-y-3">
            {contributions.slice(0, 10).map((c) => (
              <div key={c.id} className="flex items-center justify-between py-2 border-b border-gray-50 last:border-0">
                <div className="flex items-center gap-3">
                  {!c.is_anonymous || canAdmin ? (
                    <img
                      src={c.contributor?.avatar_url || '/default-avatar.svg'}
                      alt={`${c.contributor?.full_name || 'Contributor'}'s avatar`}
                      className="w-8 h-8 rounded-full"
                      onError={(e) => {
                        e.target.onerror = null;
                        e.target.src = '/default-avatar.svg';
                      }}
                    />
                  ) : (
                    <div className="w-8 h-8 rounded-full bg-gray-200 flex items-center justify-center text-xs text-gray-500">
                      ?
                    </div>
                  )}
                  <div>
                    <p className="text-sm font-medium text-gray-900">
                      {c.is_anonymous && !canAdmin
                        ? 'Anonymous'
                        : c.contributor?.full_name || 'Contributor'}
                    </p>
                    <p className="text-xs text-gray-500">
                      {format(new Date(c.created_at), 'PP')}
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <span className="text-sm font-semibold text-gray-900">
                    ₹{parseFloat(c.amount).toLocaleString()}
                  </span>
                  <span
                    className={`inline-flex px-2 py-0.5 text-xs font-medium rounded-full ${
                      contributionStatusColors[c.status] || 'bg-gray-100 text-gray-800'
                    }`}
                  >
                    {contributionStatusLabels[c.status] || c.status}
                  </span>
                </div>

                {/* Admin Actions */}
                {canAdmin && c.status === 'payment_submitted' && (
                  <div className="flex items-center gap-2 mt-2">
                    {actionContribId === c.id ? (
                      <div className="flex items-center gap-2 w-full">
                        <input
                          type="text"
                          value={adminNotes}
                          onChange={(e) => setAdminNotes(e.target.value)}
                          placeholder="Notes (required for reject)"
                          className="flex-1 px-2 py-1 text-xs border border-gray-300 rounded"
                        />
                        <button
                          onClick={() => handleAdminAction(c.id, 'verify')}
                          className="px-2 py-1 text-xs text-white bg-green-600 hover:bg-green-700 rounded"
                        >
                          Verify
                        </button>
                        <button
                          onClick={() => handleAdminAction(c.id, 'reject')}
                          className="px-2 py-1 text-xs text-red-700 bg-red-100 hover:bg-red-200 rounded"
                        >
                          Reject
                        </button>
                        <button
                          onClick={() => { setActionContribId(null); setAdminNotes(''); }}
                          className="px-2 py-1 text-xs text-gray-600 bg-gray-100 hover:bg-gray-200 rounded"
                        >
                          Cancel
                        </button>
                      </div>
                    ) : (
                      <div className="flex items-center gap-2">
                        <button
                          onClick={() => setActionContribId(c.id)}
                          className="px-2 py-1 text-xs text-blue-700 bg-blue-50 hover:bg-blue-100 rounded"
                        >
                          Review
                        </button>
                      </div>
                    )}
                  </div>
                )}
                {canAdmin && c.status === 'admin_verified' && (
                  <div className="flex items-center gap-2 mt-2">
                    <button
                      onClick={() => handleAdminAction(c.id, 'confirm')}
                      className="px-2 py-1 text-xs text-white bg-blue-600 hover:bg-blue-700 rounded"
                    >
                      Confirm
                    </button>
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
