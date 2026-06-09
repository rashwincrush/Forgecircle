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
      <p className="text-sm text-gray-500 bg-gray-50 rounded-lg p-4 border">
        Use the Campaign Detail page for each campaign to verify individual contributions.
        This queue view will be expanded in Phase 3B with a unified admin dashboard.
      </p>
    </div>
  );
}
