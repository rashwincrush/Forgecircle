// Campaign Hooks — Group Campaigns
// Branch: feature/group-campaigns-ui-manual-mock

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  fetchGroupCampaigns,
  fetchCampaignById,
  createCampaign,
  reviewCampaign,
  fetchAllCampaigns,
  fetchCampaignContributions,
  fetchMyCampaignContributions,
  submitCampaignContribution,
  verifyCampaignContribution,
  confirmCampaignContribution,
  getCampaignStats,
} from '../api/campaigns';

export function useGroupCampaigns(groupId) {
  return useQuery({
    queryKey: ['groupCampaigns', groupId],
    queryFn: async () => {
      if (!groupId) return [];
      return fetchGroupCampaigns(groupId);
    },
    enabled: !!groupId,
  });
}

export function useCampaign(campaignId) {
  return useQuery({
    queryKey: ['campaign', campaignId],
    queryFn: async () => {
      if (!campaignId) return null;
      return fetchCampaignById(campaignId);
    },
    enabled: !!campaignId,
  });
}

export function useCampaignStats(campaignId) {
  return useQuery({
    queryKey: ['campaignStats', campaignId],
    queryFn: async () => {
      if (!campaignId) return { totalRaised: 0, verifiedContributorCount: 0 };
      return getCampaignStats(campaignId);
    },
    enabled: !!campaignId,
  });
}

export function useCreateCampaign() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: createCampaign,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['groupCampaigns', variables.groupId] });
    },
  });
}

// NOTE: useUpdateCampaignStatus and useUpdateCampaign are intentionally removed.
// Campaign status transitions and field edits on non-draft campaigns require
// a backend RPC with audit logging (review_campaign). This is planned for
// Phase 3B. Until then, campaign creators can only create drafts and cannot
// edit or transition status from the frontend.

export function useReviewCampaign() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: reviewCampaign,
    onSuccess: (data) => {
      if (data?.group_id) {
        queryClient.invalidateQueries({ queryKey: ['groupCampaigns', data.group_id] });
      }
      queryClient.invalidateQueries({ queryKey: ['campaign', data.id] });
      queryClient.invalidateQueries({ queryKey: ['allCampaigns'] });
    },
  });
}

export function useAllCampaigns(status) {
  return useQuery({
    queryKey: ['allCampaigns', status],
    queryFn: async () => fetchAllCampaigns({ status }),
  });
}

export function useCampaignContributions(campaignId) {
  return useQuery({
    queryKey: ['campaignContributions', campaignId],
    queryFn: async () => {
      if (!campaignId) return [];
      return fetchCampaignContributions(campaignId);
    },
    enabled: !!campaignId,
  });
}

export function useMyCampaignContributions() {
  return useQuery({
    queryKey: ['myCampaignContributions'],
    queryFn: fetchMyCampaignContributions,
  });
}

export function useSubmitCampaignContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: submitCampaignContribution,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['campaignContributions', variables.campaignId] });
      queryClient.invalidateQueries({ queryKey: ['campaignStats', variables.campaignId] });
      queryClient.invalidateQueries({ queryKey: ['myCampaignContributions'] });
    },
  });
}

export function useVerifyCampaignContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: verifyCampaignContribution,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['campaignContributions', variables.contributionId] });
      queryClient.invalidateQueries({ queryKey: ['campaignStats'] });
    },
  });
}

export function useConfirmCampaignContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: confirmCampaignContribution,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['campaignContributions', variables.contributionId] });
      queryClient.invalidateQueries({ queryKey: ['campaignStats'] });
    },
  });
}

// ============================================================================
// Human-readable status labels
// ============================================================================
export const campaignStatusLabels = {
  draft: 'Draft',
  admin_review: 'Awaiting Review',
  active: 'Active',
  paused: 'Paused',
  completed: 'Completed',
  rejected: 'Rejected',
  cancelled: 'Cancelled',
};

export const campaignStatusColors = {
  draft: 'bg-gray-100 text-gray-800',
  admin_review: 'bg-yellow-100 text-yellow-800',
  active: 'bg-green-100 text-green-800',
  paused: 'bg-orange-100 text-orange-800',
  completed: 'bg-blue-100 text-blue-800',
  rejected: 'bg-red-100 text-red-800',
  cancelled: 'bg-gray-100 text-gray-600',
};

export const contributionStatusLabels = {
  pending: 'Pending',
  payment_submitted: 'Awaiting Verification',
  admin_verified: 'Verified',
  confirmed: 'Confirmed',
  failed: 'Rejected',
  cancelled: 'Cancelled',
  refunded: 'Refunded',
};

export const contributionStatusColors = {
  pending: 'bg-yellow-100 text-yellow-800',
  payment_submitted: 'bg-blue-100 text-blue-800',
  admin_verified: 'bg-green-100 text-green-800',
  confirmed: 'bg-green-200 text-green-900',
  failed: 'bg-red-100 text-red-800',
  cancelled: 'bg-gray-100 text-gray-600',
  refunded: 'bg-orange-100 text-orange-800',
};
