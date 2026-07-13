// Alumni Giving Hub Hooks
// Branch: feature/alumni-giving-hub-p0b

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  createAlumniGivingItem,
  getAlumniGivingItemsForEntity,
  listActiveAlumniGivingItemsWithStats,
  listAllAlumniGivingItems,
  getAlumniGivingItemById,
  getAlumniGivingItemStats,
  updateAlumniGivingItemStatus,
  submitAlumniGivingContribution,
  verifyAlumniGivingContribution,
  confirmAlumniGivingContribution,
  getMyAlumniGivingContributions,
  getAlumniGivingAdminQueue,
  createAlumniGivingItemLink,
  inventoryLegacyAlumniGivingData,
  backfillLegacyEventPayments,
  backfillLegacyGroupCampaigns,
  validateBackfillStatus,
  exportAlumniGivingAuditEvents,
  exportAlumniGivingAnalytics,
  createRecurringSchedule,
  getMyRecurringSchedules,
  cancelRecurringSchedule,
  advanceRecurringSchedule,
  getOrgBranding,
  updateOrgBranding,
  getAlumniGivingLeaderboard,
} from '../api/alumniGiving';
import { captureException } from '../utils/sentry';

// ============================================================================
// Status Labels and Colors
// ============================================================================

export const contributionStatusLabels = {
  not_required: 'Not Required',
  pending: 'Pending',
  payment_submitted: 'Payment Submitted',
  admin_verified: 'Admin Verified',
  confirmed: 'Confirmed',
  failed: 'Failed',
  cancelled: 'Cancelled',
  refunded: 'Refunded',
};

export const contributionStatusColors = {
  not_required: 'bg-gray-100 text-gray-800',
  pending: 'bg-yellow-100 text-yellow-800',
  payment_submitted: 'bg-blue-100 text-blue-800',
  admin_verified: 'bg-purple-100 text-purple-800',
  confirmed: 'bg-green-100 text-green-800',
  failed: 'bg-red-100 text-red-800',
  cancelled: 'bg-gray-100 text-gray-600',
  refunded: 'bg-orange-100 text-orange-800',
};

export const itemPurposeTypeLabels = {
  event_fee: 'Event Fee',
  group_campaign: 'Group Campaign',
  chapter_fund: 'Chapter Fund',
  batch_gift: 'Batch Gift',
  department_project: 'Department Project',
  institution_general: 'Institution General',
};

export const itemStatusLabels = {
  draft: 'Draft',
  admin_review: 'Admin Review',
  active: 'Active',
  paused: 'Paused',
  completed: 'Completed',
  rejected: 'Rejected',
  cancelled: 'Cancelled',
};

// ============================================================================
// Giving Items
// ============================================================================

export function useActiveAlumniGivingItems() {
  return useQuery({
    queryKey: ['activeAlumniGivingItems'],
    queryFn: listActiveAlumniGivingItemsWithStats,
  });
}

export function useAllAlumniGivingItems() {
  return useQuery({
    queryKey: ['allAlumniGivingItems'],
    queryFn: listAllAlumniGivingItems,
  });
}

export function useUpdateAlumniGivingItemStatus() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: ({ itemId, newStatus }) => updateAlumniGivingItemStatus(itemId, newStatus),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['allAlumniGivingItems'] });
      queryClient.invalidateQueries({ queryKey: ['activeAlumniGivingItems'] });
      queryClient.invalidateQueries({ queryKey: ['alumniGivingItems'] });
    },
  });
}

export function useAlumniGivingItem(itemId) {
  return useQuery({
    queryKey: ['alumniGivingItem', itemId],
    queryFn: async () => {
      if (!itemId) return null;
      return getAlumniGivingItemById(itemId);
    },
    enabled: !!itemId,
  });
}

export function useAlumniGivingItemStats(itemId) {
  return useQuery({
    queryKey: ['alumniGivingItemStats', itemId],
    queryFn: async () => {
      if (!itemId) return { totalRaised: 0, contributorCount: 0 };
      return getAlumniGivingItemStats(itemId);
    },
    enabled: !!itemId,
  });
}

export function useAlumniGivingItemsForEntity(linkType, linkedEntityId) {
  return useQuery({
    queryKey: ['alumniGivingItems', linkType, linkedEntityId],
    queryFn: async () => {
      if (!linkType || !linkedEntityId) return [];
      return getAlumniGivingItemsForEntity(linkType, linkedEntityId);
    },
    enabled: !!linkType && !!linkedEntityId,
  });
}

export function useCreateAlumniGivingItem() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: createAlumniGivingItem,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['alumniGivingItems'] });
    },
  });
}

export function useCreateAlumniGivingItemLink() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: createAlumniGivingItemLink,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['alumniGivingItems', variables.linkType, variables.linkedEntityId] });
      queryClient.invalidateQueries({ queryKey: ['alumniGivingItemLinks', variables.givingItemId] });
    },
  });
}

// ============================================================================
// Contributions
// ============================================================================

export function useMyAlumniGivingContributions() {
  return useQuery({
    queryKey: ['myAlumniGivingContributions'],
    queryFn: getMyAlumniGivingContributions,
  });
}

export function useAlumniGivingAdminQueue(statusFilter) {
  return useQuery({
    queryKey: ['alumniGivingAdminQueue', statusFilter],
    queryFn: async () => getAlumniGivingAdminQueue(statusFilter),
  });
}

export function useSubmitAlumniGivingContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: submitAlumniGivingContribution,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['myAlumniGivingContributions'] });
      queryClient.invalidateQueries({ queryKey: ['alumniGivingAdminQueue'] });
      queryClient.invalidateQueries({ queryKey: ['alumniGivingItems'] });
      if (variables?.givingItemId) {
        queryClient.invalidateQueries({ queryKey: ['alumniGivingItemStats', variables.givingItemId] });
      }
    },
    onError: (error, variables) => {
      captureException(error, {
        component: 'useSubmitAlumniGivingContribution',
        action: 'submit_contribution',
        extra: { givingItemId: variables?.givingItemId, amount: variables?.amount },
      });
    },
  });
}

export function useVerifyAlumniGivingContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: verifyAlumniGivingContribution,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['alumniGivingAdminQueue'] });
      queryClient.invalidateQueries({ queryKey: ['myAlumniGivingContributions'] });
    },
  });
}

export function useConfirmAlumniGivingContribution() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: confirmAlumniGivingContribution,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['alumniGivingAdminQueue'] });
      queryClient.invalidateQueries({ queryKey: ['myAlumniGivingContributions'] });
    },
  });
}

// ============================================================================
// P0E: Backfill Dry Run & Validation Hooks
// ============================================================================

export function useInventoryLegacyAlumniGivingData() {
  return useQuery({
    queryKey: ['inventoryLegacyAlumniGivingData'],
    queryFn: inventoryLegacyAlumniGivingData,
  });
}

export function useValidateBackfillStatus() {
  return useQuery({
    queryKey: ['validateBackfillStatus'],
    queryFn: validateBackfillStatus,
  });
}

export function useBackfillLegacyEventPayments() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: backfillLegacyEventPayments,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['inventoryLegacyAlumniGivingData'] });
      queryClient.invalidateQueries({ queryKey: ['validateBackfillStatus'] });
      queryClient.invalidateQueries({ queryKey: ['allAlumniGivingItems'] });
    },
  });
}

export function useBackfillLegacyGroupCampaigns() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: backfillLegacyGroupCampaigns,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['inventoryLegacyAlumniGivingData'] });
      queryClient.invalidateQueries({ queryKey: ['validateBackfillStatus'] });
      queryClient.invalidateQueries({ queryKey: ['allAlumniGivingItems'] });
    },
  });
}

// ============================================================================
// Enterprise: Audit Export Hook
// ============================================================================

export function useExportAlumniGivingAuditEvents() {
  return useMutation({
    mutationFn: exportAlumniGivingAuditEvents,
  });
}

// ============================================================================
// Enterprise: Analytics Export Hook
// ============================================================================

export function useExportAlumniGivingAnalytics() {
  return useMutation({
    mutationFn: exportAlumniGivingAnalytics,
  });
}

// ============================================================================
// Recurring Contribution Schedules
// ============================================================================

export function useMyRecurringSchedules() {
  return useQuery({
    queryKey: ['myRecurringSchedules'],
    queryFn: getMyRecurringSchedules,
  });
}

export function useCreateRecurringSchedule() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: createRecurringSchedule,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['myRecurringSchedules'] });
    },
  });
}

export function useCancelRecurringSchedule() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: cancelRecurringSchedule,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['myRecurringSchedules'] });
    },
  });
}

export function useAdvanceRecurringSchedule() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: advanceRecurringSchedule,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['myRecurringSchedules'] });
    },
  });
}

// ============================================================================
// White-Label Branding
// ============================================================================

export function useOrgBranding() {
  return useQuery({
    queryKey: ['orgBranding'],
    queryFn: getOrgBranding,
  });
}

export function useUpdateOrgBranding() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: updateOrgBranding,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['orgBranding'] });
    },
  });
}

// ============================================================================
// Public Leaderboard
// ============================================================================

export function useAlumniGivingLeaderboard(limit = 20) {
  return useQuery({
    queryKey: ['alumniGivingLeaderboard', limit],
    queryFn: () => getAlumniGivingLeaderboard(limit),
  });
}
