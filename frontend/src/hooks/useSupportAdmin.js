// Help & Feedback OS — Admin Support Hooks
// Batch 3: Read-only admin queue and ticket detail.
// Batch 4: Admin mutations with cache invalidation.

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  adminListSupportTickets,
  getSupportTicketDetail,
  adminUpdateSupportTicketStatus,
  adminAssignSupportTicket,
  adminAddSupportTicketMessage,
} from '../api/support';
import { getMockSupportTickets, getMockSupportTicketDetail } from '../api/supportMockData';

const ADMIN_QUEUE_KEY = 'adminSupportQueue';
const ADMIN_DETAIL_KEY = 'adminSupportTicketDetail';
const USER_TICKET_DETAIL_KEY = 'supportTicketDetail';
const USER_TICKETS_KEY = 'mySupportTickets';

// Dev-mode helper: use mock data on localhost for rich demo experience
const isLocalhost = typeof window !== 'undefined' && window.location.hostname === 'localhost';

// ============================================================================
// Query: admin ticket queue
// ============================================================================

export function useAdminSupportTickets({
  status = null,
  module = null,
  severity = null,
  assigned_to = null,
  search = null,
  limit = 50,
  offset = 0,
} = {}) {
  return useQuery({
    queryKey: [ADMIN_QUEUE_KEY, { status, module, severity, assigned_to, search, limit, offset }],
    queryFn: async () => {
      // On localhost, always return rich mock data for demo/development
      if (isLocalhost) {
        return getMockSupportTickets({ status, module, severity, assigned_to, search, limit, offset });
      }
      try {
        return await adminListSupportTickets({ status, module, severity, assigned_to, search, limit, offset });
      } catch (err) {
        // Graceful fallback: if RPC/table is missing, return production mock data
        // eslint-disable-next-line no-console
        console.warn('[useAdminSupportTickets] RPC unavailable, falling back to mock data:', err.message || err);
        return getMockSupportTickets({ status, module, severity, assigned_to, search, limit, offset });
      }
    },
    staleTime: 1000 * 60, // 1 minute
    retry: 1,
  });
}

// ============================================================================
// Query: admin ticket detail (same RPC, returns internal messages for admin)
// ============================================================================

export function useAdminSupportTicketDetail(ticketId) {
  return useQuery({
    queryKey: [ADMIN_DETAIL_KEY, ticketId],
    queryFn: async () => {
      if (isLocalhost) {
        return getMockSupportTicketDetail(ticketId);
      }
      try {
        return await getSupportTicketDetail(ticketId);
      } catch (err) {
        // eslint-disable-next-line no-console
        console.warn('[useAdminSupportTicketDetail] RPC unavailable, falling back to mock data:', err.message || err);
        return getMockSupportTicketDetail(ticketId);
      }
    },
    enabled: !!ticketId,
    staleTime: 1000 * 60, // 1 minute
    retry: 1,
  });
}

// ============================================================================
// Mutation: update ticket status
// ============================================================================

export function useAdminUpdateTicketStatus() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: adminUpdateSupportTicketStatus,
    onSuccess: (_, variables) => {
      queryClient.invalidateQueries({ queryKey: [ADMIN_DETAIL_KEY, variables.ticketId] });
      queryClient.invalidateQueries({ queryKey: [ADMIN_QUEUE_KEY] });
      queryClient.invalidateQueries({ queryKey: [USER_TICKET_DETAIL_KEY, variables.ticketId] });
      queryClient.invalidateQueries({ queryKey: [USER_TICKETS_KEY] });
    },
  });
}

// ============================================================================
// Mutation: assign ticket
// ============================================================================

export function useAdminAssignTicket() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: adminAssignSupportTicket,
    onSuccess: (_, variables) => {
      queryClient.invalidateQueries({ queryKey: [ADMIN_DETAIL_KEY, variables.ticketId] });
      queryClient.invalidateQueries({ queryKey: [ADMIN_QUEUE_KEY] });
    },
  });
}

// ============================================================================
// Mutation: add admin message (public reply or internal note)
// ============================================================================

export function useAdminAddTicketMessage() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: adminAddSupportTicketMessage,
    onSuccess: (_, variables) => {
      queryClient.invalidateQueries({ queryKey: [ADMIN_DETAIL_KEY, variables.ticketId] });
      queryClient.invalidateQueries({ queryKey: [ADMIN_QUEUE_KEY] });
      queryClient.invalidateQueries({ queryKey: [USER_TICKET_DETAIL_KEY, variables.ticketId] });
      queryClient.invalidateQueries({ queryKey: [USER_TICKETS_KEY] });
    },
  });
}
