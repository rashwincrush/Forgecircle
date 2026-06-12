import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { toast } from 'react-hot-toast';
import { useNavigate } from 'react-router-dom';
import {
  useCampaignContributions,
  useVerifyCampaignContribution,
  useConfirmCampaignContribution,
  contributionStatusLabels,
  contributionStatusColors,
} from '../../hooks/useCampaigns';
import {
  useCampaign,
  useCampaignStats,
} from '../../hooks/useCampaigns';
import {
  CheckIcon,
  XMarkIcon,
  ClipboardDocumentCheckIcon,
  ArrowPathIcon,
} from '@heroicons/react/24/outline';

export default function CampaignContributionQueue() {
  const { isAdmin, getUserRole } = useAuth();
  const navigate = useNavigate();
  const userRole = typeof getUserRole === 'function' ? getUserRole() : null;
  const canAccess = isAdmin || userRole === 'admin' || userRole === 'super_admin';

  const [selectedCampaignId, setSelectedCampaignId] = useState('');
  const [selectedContribution, setSelectedContribution] = useState(null);
  const [adminNotes, setAdminNotes] = useState('');
  const [actionLoading, setActionLoading] = useState(false);

  // Fetch all campaigns for dropdown (simplified: we could fetch from a list)
  // For now, assume the admin has the campaignId from params or context.
  // This component is designed to be embedded or routed with a campaignId.

  if (!canAccess) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <h2 className="text-xl font-bold text-red-600">Access Denied</h2>
        <p className="text-gray-600 mt-2">You do not have permission to view this page.</p>
      </div>
    );
  }

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-900 mb-2">Campaign Contribution Verification</h1>
      <p className="text-gray-600 mb-6">Review and verify campaign contribution proofs.</p>

      {/* P0I: Alumni Giving redirect banner */}
      <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <ClipboardDocumentCheckIcon className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-blue-800">
          <p className="font-medium mb-1">Contribution verification is now managed in Alumni Giving</p>
          <p>
            Legacy campaign contribution records remain available on each Campaign Detail page for compatibility.
            New contributions should be verified through the Alumni Giving verification queue.
          </p>
          <button
            onClick={() => window.location.href = '/admin/alumni-giving/verification'}
            className="mt-2 text-blue-700 font-medium hover:underline"
          >
            Go to Alumni Giving Verification Queue &rarr;
          </button>
        </div>
      </div>

      <p className="text-sm text-gray-500 bg-gray-50 rounded-lg p-4 border">
        Use the Campaign Detail page for each campaign to verify legacy contributions.
        This queue view is superseded by the Alumni Giving verification queue.
      </p>
    </div>
  );
}
