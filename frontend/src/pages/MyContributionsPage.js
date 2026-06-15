import React from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useApproval } from '../hooks/useApproval';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import {
  useMyAlumniGivingContributions,
  contributionStatusLabels,
  contributionStatusColors,
  itemPurposeTypeLabels,
} from '../hooks/useAlumniGiving';
import { ArrowLeft, HeartHandshake, AlertCircle, ShieldCheck, Download } from 'lucide-react';
import { downloadContributionReceipt } from '../utils/generateContributionReceipt';

export default function MyContributionsPage() {
  const { user } = useAuth();
  const { isApproved, role } = useApproval();
  const isAdminLike = role === 'admin' || role === 'super_admin';
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const { data: contributions, isLoading } = useMyAlumniGivingContributions();

  if (!hubEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">My Contributions</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <p className="text-gray-600">The Alumni Giving hub is not enabled yet.</p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-4xl mx-auto px-4 py-10">
      <div className="mb-6">
        <Link
          to="/alumni-giving"
          className="inline-flex items-center gap-1 text-sm text-gray-600 hover:text-gray-900 mb-2"
        >
          <ArrowLeft className="w-4 h-4" /> Back to Alumni Giving
        </Link>
        <h1 className="text-2xl font-bold text-gray-900">My Contributions</h1>
        <p className="text-gray-600 mt-1">View your contribution history and statuses.</p>
      </div>

      {!isApproved && !isAdminLike && user && (
        <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-6 text-sm text-amber-800">
          <div className="flex items-start gap-2">
            <AlertCircle className="w-5 h-5 flex-shrink-0 mt-0.5" />
            <p>Contributions are shown for approved alumni only.</p>
          </div>
        </div>
      )}

      {isLoading ? (
        <div className="space-y-3">
          {[1, 2].map((i) => (
            <div key={i} className="bg-white rounded-lg border shadow-sm p-4 animate-pulse">
              <div className="h-4 bg-gray-200 rounded w-1/3 mb-2" />
              <div className="h-3 bg-gray-200 rounded w-1/2" />
            </div>
          ))}
        </div>
      ) : !contributions || contributions.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center">
          {isAdminLike ? (
            <>
              <ShieldCheck className="w-10 h-10 text-blue-400 mx-auto mb-3" />
              <p className="text-gray-900 font-medium mb-1">Admin contributions</p>
              <p className="text-gray-500 text-sm">
                Administrators do not submit contributions by default. Open Giving & Contributions to manage records.
              </p>
              <Link
                to="/admin/alumni-giving"
                className="inline-flex items-center gap-1 mt-4 text-sm font-medium text-blue-600 hover:text-blue-700"
              >
                Open Giving & Contributions
              </Link>
            </>
          ) : (
            <>
              <HeartHandshake className="w-10 h-10 text-gray-400 mx-auto mb-3" />
              <p className="text-gray-900 font-medium mb-1">No contributions yet</p>
              <p className="text-gray-500 text-sm">
                Browse active giving campaigns and make your first contribution.
              </p>
              <Link
                to="/alumni-giving"
                className="inline-flex items-center gap-1 mt-4 text-sm font-medium text-blue-600 hover:text-blue-700"
              >
                Browse Campaigns
              </Link>
            </>
          )}
        </div>
      ) : (
        <div className="space-y-3">
          {contributions.map((c) => {
            const statusLabel = contributionStatusLabels[c.status] || c.status;
            const statusClass = contributionStatusColors[c.status] || 'bg-gray-100 text-gray-800';
            return (
              <div
                key={c.contribution_id}
                className="bg-white rounded-lg border shadow-sm p-4 hover:shadow-md transition-shadow"
              >
                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                  <div>
                    <Link
                      to={`/alumni-giving/${c.giving_item_id}`}
                      className="text-base font-semibold text-gray-900 hover:text-blue-600"
                    >
                      {c.item_title}
                    </Link>
                    <p className="text-xs text-gray-500 mt-0.5">
                      {itemPurposeTypeLabels[c.item_purpose_type] || c.item_purpose_type}
                    </p>
                  </div>
                  <div className="flex items-center gap-3">
                    <span className={`inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded-full ${statusClass}`}>
                      {statusLabel}
                    </span>
                    <span className="text-sm font-medium text-gray-900">
                      {c.currency === 'INR' ? '₹' : c.currency} {c.amount}
                    </span>
                  </div>
                </div>
                <div className="mt-2 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                  <div className="text-xs text-gray-500 space-y-0.5">
                    {c.proof_reference && (
                      <p>Reference: {c.proof_reference}</p>
                    )}
                    {c.submitted_at && (
                      <p>Submitted: {new Date(c.submitted_at).toLocaleDateString()}</p>
                    )}
                    {c.verified_at && (
                      <p>Verified: {new Date(c.verified_at).toLocaleDateString()}</p>
                    )}
                  </div>
                  <button
                    onClick={() => downloadContributionReceipt(c)}
                    className="inline-flex items-center gap-1.5 text-xs font-medium text-blue-600 hover:text-blue-700 bg-blue-50 hover:bg-blue-100 px-2.5 py-1.5 rounded-md transition-colors"
                    aria-label={`Download receipt for contribution to ${c.item_title}`}
                    data-testid={`download-receipt-${c.contribution_id}`}
                  >
                    <Download className="w-3.5 h-3.5" />
                    Download Receipt
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
