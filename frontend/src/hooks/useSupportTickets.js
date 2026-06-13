// Help & Feedback OS — Support Ticket Hooks
// Batch 1C: Frontend Foundation

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  listMySupportTickets,
  getSupportTicketDetail,
  createSupportTicket,
  addSupportTicketMessage,
} from '../api/support';

const TICKETS_KEY = 'supportTickets';
const TICKET_DETAIL_KEY = 'supportTicketDetail';

// ============================================================================
// Query: list my tickets
// ============================================================================

export function useMySupportTickets({ status = null, limit = 20, offset = 0 } = {}) {
  return useQuery({
    queryKey: [TICKETS_KEY, 'list', { status, limit, offset }],
    queryFn: () => listMySupportTickets({ status, limit, offset }),
    staleTime: 1000 * 60 * 2, // 2 minutes
    retry: 1,
  });
}

// ============================================================================
// Query: single ticket detail
// ============================================================================

export function useSupportTicketDetail(ticketId) {
  return useQuery({
    queryKey: [TICKET_DETAIL_KEY, ticketId],
    queryFn: () => getSupportTicketDetail(ticketId),
    enabled: !!ticketId,
    staleTime: 1000 * 60, // 1 minute
    retry: 1,
  });
}

// ============================================================================
// Mutation: create ticket
// ============================================================================

export function useCreateSupportTicket() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: createSupportTicket,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: [TICKETS_KEY, 'list'] });
    },
  });
}

// ============================================================================
// Mutation: add message
// ============================================================================

export function useAddSupportTicketMessage() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: addSupportTicketMessage,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({
        queryKey: [TICKET_DETAIL_KEY, variables?.ticket_id],
      });
    },
  });
}
