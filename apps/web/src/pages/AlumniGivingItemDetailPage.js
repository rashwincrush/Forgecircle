import React, { useState, useRef } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useApproval } from '../hooks/useApproval';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import {
  useAlumniGivingItem,
  useAlumniGivingItemStats,
  useSubmitAlumniGivingContribution,
  useMyAlumniGivingContributions,
  useCreateRecurringSchedule,
  contributionStatusLabels,
  contributionStatusColors,
  itemPurposeTypeLabels,
} from '../hooks/useAlumniGiving';
import { notifyAdminsAlumniGivingContribution } from '../api/alumniGiving';
import { toast } from 'react-hot-toast';
import { captureException } from '../utils/sentry';
import {
  ArrowLeft,
  HeartHandshake,
  Target,
  AlertTriangle,
  CheckCircle,
  EyeOff,
  Loader2,
  ShieldCheck,
  ClipboardCheck,
  RotateCcw,
} from 'lucide-react';

export default function AlumniGivingItemDetailPage() {
  const { itemId } = useParams();
  const navigate = useNavigate();
  const { user, profile } = useAuth();
  const { role, isApproved, isRejected, isPending, isBlocked } = useApproval();
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const recurringEnabled = useFeatureFlag('alumni_giving_recurring_enabled');

  const { data: item, isLoading: itemLoading } = useAlumniGivingItem(itemId);
  const { data: stats } = useAlumniGivingItemStats(itemId);
  const { data: myContributions } = useMyAlumniGivingContributions();
  const submitMutation = useSubmitAlumniGivingContribution();
  const createRecurringMutation = useCreateRecurringSchedule();

  const [amount, setAmount] = useState('');
  const [proofReference, setProofReference] = useState('');
  const [contributorNote, setContributorNote] = useState('');
  const [isAnonymous, setIsAnonymous] = useState(false);
  const [acknowledged, setAcknowledged] = useState(false);
  const [setupRecurring, setSetupRecurring] = useState(false);
  const [recurringFrequency, setRecurringFrequency] = useState('monthly');
  const [submitting, setSubmitting] = useState(false);
  const lastSubmitRef = useRef(0);
  const SUBMIT_COOLDOWN_MS = 5000;

  const myContribution = (myContributions || []).find(
    (c) => c.giving_item_id === itemId
  );

  const isEligibleContributor =
    isApproved && role === 'alumni' && user && profile?.is_active !== false && !isBlocked;

  const isAdminLike = role === 'admin' || role === 'super_admin';

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!isEligibleContributor) {
      toast.error('You are not eligible to contribute.');
      return;
    }
    if (!acknowledged) {
      toast.error('Please acknowledge the compliance disclaimer.');
      return;
    }
    if (!amount || parseFloat(amount) <= 0) {
      toast.error('Amount must be greater than 0.');
      return;
    }
    if (!proofReference.trim()) {
      toast.error('Please enter a transaction reference.');
      return;
    }

    const now = Date.now();
    if (now - lastSubmitRef.current < SUBMIT_COOLDOWN_MS) {
      toast.error('Please wait a few seconds before submitting again.');
      return;
    }
    lastSubmitRef.current = now;

    setSubmitting(true);
    try {
      await submitMutation.mutateAsync({
        givingItemId: itemId,
        amount: parseFloat(amount),
        proofReference: proofReference.trim(),
        contributorNote: contributorNote.trim() || null,
        isAnonymous,
      });

      // P2 fix: Notify admins that a contribution needs verification (fire-and-forget)
      notifyAdminsAlumniGivingContribution({
        givingItemId: itemId,
        itemTitle: item?.title || 'Alumni Giving',
        amount: parseFloat(amount),
        contributorName: isAnonymous ? 'An anonymous contributor' : (profile?.full_name || user?.email),
      }).catch(() => { /* non-critical */ });

      // Create recurring schedule if requested
      if (setupRecurring && recurringEnabled) {
        try {
          await createRecurringMutation.mutateAsync({
            givingItemId: itemId,
            amount: parseFloat(amount),
            currency: item?.currency || 'INR',
            frequency: recurringFrequency,
          });
          toast.success('Recurring schedule created.');
        } catch (recurringErr) {
          toast.error(recurringErr?.message || 'Failed to create recurring schedule.');
        }
        setSetupRecurring(false);
      }

      toast.success('Contribution submitted for verification.');
      setAmount('');
      setProofReference('');
      setContributorNote('');
      setIsAnonymous(false);
      setAcknowledged(false);
    } catch (err) {
      captureException(err, {
        component: 'AlumniGivingItemDetailPage',
        action: 'handleSubmit',
        extra: { itemId, amount: parseFloat(amount || 0) },
      });
      toast.error(err?.message || 'Failed to submit contribution.');
    } finally {
      setSubmitting(false);
    }
  };

  if (!hubEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">Contributions</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <p className="text-gray-600">The Contributions hub is not enabled yet.</p>
        </div>
      </div>
    );
  }

  if (itemLoading) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10" aria-live="polite" aria-busy="true" role="status" data-testid="item-detail-loading">
        <div className="animate-pulse space-y-4">
          <div className="h-6 bg-gray-200 rounded w-1/2" />
          <div className="h-4 bg-gray-200 rounded w-2/3" />
          <div className="h-32 bg-gray-200 rounded" />
        </div>
      </div>
    );
  }

  if (!item) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10" data-testid="item-not-found">
        <button
          onClick={() => navigate('/alumni-giving')}
          className="inline-flex items-center gap-1 text-sm text-gray-600 hover:text-gray-900 mb-4"
          aria-label="Back to Contributions"
        >
          <ArrowLeft className="w-4 h-4" aria-hidden="true" /> Back to Contributions
        </button>
        <p className="text-gray-600">Giving item not found or no longer active.</p>
      </div>
    );
  }

  const pct =
    item.goal_amount && item.goal_amount > 0
      ? Math.min(100, Math.round(((stats?.totalRaised || 0) / item.goal_amount) * 100))
      : 0;

  const statusLabel = contributionStatusLabels[myContribution?.status] || myContribution?.status;
  const statusClass = contributionStatusColors[myContribution?.status] || 'bg-gray-100 text-gray-800';

  return (
    <div className="max-w-4xl mx-auto px-4 py-10" data-testid="item-detail-page">
      <button
        onClick={() => navigate('/alumni-giving')}
        className="inline-flex items-center gap-1 text-sm text-gray-600 hover:text-gray-900 mb-4"
        aria-label="Back to Contributions"
      >
        <ArrowLeft className="w-4 h-4" aria-hidden="true" /> Back to Contributions
      </button>

      <div className="bg-white rounded-lg border shadow-sm p-6 mb-6">
        <div className="flex items-center gap-2 mb-2">
          <span className="inline-flex items-center gap-1 text-xs font-medium px-2 py-0.5 rounded-full bg-blue-50 text-blue-700">
            {itemPurposeTypeLabels[item.purpose_type] || item.purpose_type}
          </span>
        </div>
        <h1 className="text-2xl font-bold text-gray-900" id="item-detail-title">{item.title}</h1>
        {item.description && (
          <p className="text-gray-600 mt-2 whitespace-pre-wrap">{item.description}</p>
        )}

        {item.goal_amount && (
          <div className="mt-4">
            <div className="flex items-center justify-between text-sm text-gray-600 mb-1">
              <span className="flex items-center gap-1">
                <Target className="w-4 h-4" />
                Goal: {item.currency === 'INR' ? '₹' : item.currency} {item.goal_amount}
              </span>
              <span>{pct}% raised</span>
            </div>
            <div
              className="w-full bg-gray-200 rounded-full h-2.5"
              role="progressbar"
              aria-valuenow={pct}
              aria-valuemin={0}
              aria-valuemax={100}
              aria-label={`Funding progress: ${pct}%`}
              data-testid="item-progress"
            >
              <div
                className="bg-blue-600 h-2.5 rounded-full transition-all"
                style={{ width: `${pct}%` }}
              />
            </div>
            <p className="text-xs text-gray-500 mt-1">
              {stats?.contributorCount || 0} contributor(s) · {item.currency === 'INR' ? '₹' : item.currency} {stats?.totalRaised || 0} raised
            </p>
          </div>
        )}
      </div>

      {/* My Contribution Status */}
      {myContribution && (
        <div className="bg-white rounded-lg border shadow-sm p-5 mb-6" data-testid="my-contribution-status" aria-live="polite">
          <h2 className="text-sm font-semibold text-gray-900 mb-3 flex items-center gap-2">
            <CheckCircle className="w-4 h-4 text-blue-600" aria-hidden="true" />
            My Contribution
          </h2>
          <div className={`inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded-full ${statusClass}`}>
            {statusLabel}
          </div>
          <div className="mt-2 text-sm text-gray-600 space-y-1">
            <p>Amount: {item.currency === 'INR' ? '₹' : item.currency} {myContribution.amount}</p>
            {myContribution.proof_reference && (
              <p>Reference: {myContribution.proof_reference}</p>
            )}
            {myContribution.is_anonymous && (
              <p className="text-gray-500">(Anonymous)</p>
            )}
            {myContribution.contributor_note && (
              <p>Note: {myContribution.contributor_note}</p>
            )}
          </div>
        </div>
      )}

      {/* Contribution Form */}
      {isEligibleContributor && item.status === 'active' && (
        <div className="bg-white rounded-lg border shadow-sm p-6">
          <h2 className="text-lg font-semibold text-gray-900 mb-4 flex items-center gap-2">
            <HeartHandshake className="w-5 h-5 text-blue-600" />
            Contribute
          </h2>

          {/* Compliance Disclaimer */}
          <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-5">
            <div className="flex items-start gap-2">
              <AlertTriangle className="w-5 h-5 text-amber-600 flex-shrink-0 mt-0.5" />
              <div className="text-sm text-amber-800">
                <p className="font-medium mb-1">Important Notice</p>
                <p>{item.compliance_disclaimer || 'This is an institution/community contribution record. Tax benefit, 80G, FCRA, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.'}</p>
              </div>
            </div>
          </div>

          {/* Manual Instructions */}
          {item.manual_instructions && (
            <div className="bg-gray-50 rounded-lg p-4 mb-5 text-sm text-gray-700">
              <p className="font-medium text-gray-900 mb-1">How to contribute:</p>
              <p className="whitespace-pre-wrap">{item.manual_instructions}</p>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4" data-testid="contribution-form" aria-busy={submitting}>
            <div>
              <label htmlFor="contribution-amount" className="block text-sm font-medium text-gray-700 mb-1">
                Amount ({item.currency === 'INR' ? '₹' : item.currency}) *
              </label>
              <input
                id="contribution-amount"
                type="number"
                min="1"
                step="0.01"
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                placeholder="Enter amount"
                required
                aria-required="true"
              />
            </div>

            <div>
              <label htmlFor="contribution-reference" className="block text-sm font-medium text-gray-700 mb-1">
                {item.reference_label || 'Transaction Reference / UTR'} *
              </label>
              <input
                id="contribution-reference"
                type="text"
                value={proofReference}
                onChange={(e) => setProofReference(e.target.value)}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                placeholder="Enter reference number"
                required
                aria-required="true"
              />
            </div>

            <div>
              <label htmlFor="contribution-note" className="block text-sm font-medium text-gray-700 mb-1">
                Personal Note (optional)
              </label>
              <textarea
                id="contribution-note"
                rows={2}
                value={contributorNote}
                onChange={(e) => setContributorNote(e.target.value)}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                placeholder="A short message with your contribution"
              />
            </div>

            {item.allow_anonymous && (
              <div className="flex items-center gap-2">
                <input
                  type="checkbox"
                  id="anonymous"
                  checked={isAnonymous}
                  onChange={(e) => setIsAnonymous(e.target.checked)}
                  className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                />
                <label htmlFor="anonymous" className="text-sm text-gray-700 flex items-center gap-1">
                  <EyeOff className="w-4 h-4" />
                  Keep my contribution anonymous
                </label>
              </div>
            )}

            {recurringEnabled && (
              <div className="space-y-2">
                <div className="flex items-center gap-2">
                  <input
                    type="checkbox"
                    id="setup-recurring"
                    checked={setupRecurring}
                    onChange={(e) => setSetupRecurring(e.target.checked)}
                    className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                  />
                  <label htmlFor="setup-recurring" className="text-sm text-gray-700 flex items-center gap-1">
                    <RotateCcw className="w-4 h-4" />
                    Set up recurring contribution
                  </label>
                </div>
                {setupRecurring && (
                  <div className="ml-6">
                    <label htmlFor="recurring-frequency" className="block text-xs font-medium text-gray-600 mb-1">
                      Frequency
                    </label>
                    <select
                      id="recurring-frequency"
                      value={recurringFrequency}
                      onChange={(e) => setRecurringFrequency(e.target.value)}
                      className="px-3 py-1.5 text-sm border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                    >
                      <option value="weekly">Weekly</option>
                      <option value="monthly">Monthly</option>
                      <option value="quarterly">Quarterly</option>
                      <option value="yearly">Yearly</option>
                    </select>
                  </div>
                )}
              </div>
            )}

            <div className="flex items-start gap-2">
              <input
                type="checkbox"
                id="acknowledge"
                checked={acknowledged}
                onChange={(e) => setAcknowledged(e.target.checked)}
                className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500 mt-0.5"
                required
              />
              <label htmlFor="acknowledge" className="text-sm text-gray-700">
                I acknowledge that this is a voluntary community contribution and does not qualify for tax deductions unless separately enabled and legally approved by the institution.
              </label>
            </div>

            <button
              type="submit"
              disabled={submitting || !acknowledged}
              className="w-full md:w-auto inline-flex items-center justify-center gap-2 px-6 py-2.5 bg-blue-600 text-white text-sm font-medium rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
              aria-label={submitting ? 'Submitting contribution, please wait' : 'Submit contribution'}
              data-testid="submit-contribution-btn"
            >
              {submitting ? (
                <>
                  <Loader2 className="w-4 h-4 animate-spin" aria-hidden="true" />
                  Submitting...
                </>
              ) : (
                <>Submit Contribution</>
              )}
            </button>
          </form>
        </div>
      )}

      {/* Admin info card */}
      {isAdminLike && user && (
        <div className="bg-blue-50 border border-blue-200 rounded-lg p-5 mb-6">
          <h2 className="text-sm font-semibold text-blue-900 mb-2 flex items-center gap-2">
            <ShieldCheck className="w-4 h-4" />
            Administrator view
          </h2>
          <p className="text-sm text-blue-800 mb-3">
            Admins can review this item and verify contributions from <span className="font-medium">Giving & Contributions</span>.
            Contributions are restricted to approved alumni by default.
          </p>
          <div className="flex flex-wrap gap-2">
            <Link
              to="/admin/alumni-giving/verification"
              className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-blue-600 text-white text-xs font-medium rounded-md hover:bg-blue-700 transition-colors"
            >
              <ClipboardCheck className="w-3.5 h-3.5" />
              Open Verification Queue
            </Link>
            <Link
              to="/admin/alumni-giving"
              className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-white text-blue-700 border border-blue-200 text-xs font-medium rounded-md hover:bg-blue-100 transition-colors"
            >
              Manage Giving Items
            </Link>
          </div>
        </div>
      )}

      {/* Blocked message for ineligible non-admin users */}
      {!isEligibleContributor && !isAdminLike && user && (
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-5 text-center">
          <p className="text-gray-900 font-medium mb-1">Contribution not available</p>
          {isPending && (
            <p className="text-sm text-gray-600">Your profile is pending approval. Please wait for admin approval before contributing.</p>
          )}
          {isRejected && (
            <p className="text-sm text-gray-600">Your profile has been rejected. You cannot contribute.</p>
          )}
          {isBlocked && (
            <p className="text-sm text-gray-600">Your account is blocked. You cannot contribute.</p>
          )}
          {role !== 'alumni' && isApproved && (
            <p className="text-sm text-gray-600">Contributions is currently available to approved alumni only.</p>
          )}
        </div>
      )}
    </div>
  );
}
