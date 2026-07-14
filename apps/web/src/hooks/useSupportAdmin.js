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
// Mock data is dev-only — static import is safe (tree-shaken in prod by Vite),
// but usage is gated behind NODE_ENV so mock data never leaks to production
import { getMockSupportTickets, getMockSupportTicketDetail } from '../api/supportMockData';

const isDev = process.env.NODE_ENV === 'development';

const ADMIN_QUEUE_KEY = 'adminSupportQueue';
const ADMIN_DETAIL_KEY = 'adminSupportTicketDetail';
const USER_TICKET_DETAIL_KEY = 'supportTicketDetail';
const USER_TICKETS_KEY = 'mySupportTickets';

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
      // Dev-only mock data for local demo/development
      if (isDev && getMockSupportTickets) {
        return getMockSupportTickets({ status, module, severity, assigned_to, search, limit, offset });
      }
      // Production: call the real API — no mock fallback
      return await adminListSupportTickets({ status, module, severity, assigned_to, search, limit, offset });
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
      // Dev-only mock data for local demo/development
      if (isDev && getMockSupportTicketDetail) {
        return getMockSupportTicketDetail(ticketId);
      }
      // Production: call the real API — no mock fallback
      return await getSupportTicketDetail(ticketId);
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
