/**
 * Support API — Unit Tests
 * P0-3 — @QAEngineer
 *
 * Verifies that support ticket functions call the correct RPC names,
 * return data on success, and throw on error.
 *
 * NOTE: support.js exports createSupportTicket, listMySupportTickets,
 * getSupportTicketDetail, addSupportTicketMessage (not createTicket/fetchTickets).
 * Functions throw on error (no withErrorHandler wrapper).
 */

import {
  createSupportTicket,
  listMySupportTickets,
  getSupportTicketDetail,
  addSupportTicketMessage,
} from '../support';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

// withRetry: pass-through so we can test the underlying supabase calls directly
jest.mock('../../utils/withRetry', () => ({
  withRetry: (fn) => fn(),
}));

jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: { warn: jest.fn(), error: jest.fn(), info: jest.fn() },
}));

beforeEach(() => {
  jest.clearAllMocks();
});

// ---------------------------------------------------------------------------
// createSupportTicket
// ---------------------------------------------------------------------------

describe('createSupportTicket', () => {
  it('calls create_support_ticket RPC with correct params and returns data', async () => {
    const mockTicket = { id: 'ticket-1', status: 'open' };
    supabase.rpc.mockResolvedValue({ data: mockTicket, error: null });

    const result = await createSupportTicket({
      ticket_type: 'bug',
      subject: 'Login button broken',
      description: 'The login button does not respond on Safari.',
      page: '/login',
      severity: 'high',
    });

    expect(result).toEqual(mockTicket);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'create_support_ticket',
      expect.objectContaining({
        p_ticket_type: 'bug',
        p_subject: 'Login button broken',
        p_description: 'The login button does not respond on Safari.',
        p_page: '/login',
        p_severity: 'high',
      })
    );
  });

  it('throws when subject is missing', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'bug', subject: '', description: 'desc' })
    ).rejects.toThrow('Subject is required');
  });

  it('throws when description is missing', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'bug', subject: 'Title', description: '' })
    ).rejects.toThrow('Description is required');
  });

  it('throws when ticket_type is invalid', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'invalid_type', subject: 'Title', description: 'desc' })
    ).rejects.toThrow('Invalid ticket type');
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Rate limit exceeded' },
    });

    try {
      await createSupportTicket({ ticket_type: 'bug', subject: 'Title', description: 'desc' });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Rate limit exceeded');
    }
  });
});

// ---------------------------------------------------------------------------
// listMySupportTickets
// ---------------------------------------------------------------------------

describe('listMySupportTickets', () => {
  it('calls list_my_support_tickets RPC and returns data', async () => {
    const mockTickets = [
      { id: 'ticket-1', subject: 'Bug 1', status: 'open' },
      { id: 'ticket-2', subject: 'Feature 2', status: 'resolved' },
    ];
    supabase.rpc.mockResolvedValue({ data: mockTickets, error: null });

    const result = await listMySupportTickets({ limit: 10, offset: 0 });

    expect(result).toEqual(mockTickets);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'list_my_support_tickets',
      expect.objectContaining({
        p_limit: 10,
        p_offset: 0,
        p_status: null,
      })
    );
  });

  it('returns empty array when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await listMySupportTickets();
    expect(result).toEqual([]);
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied' },
    });

    try {
      await listMySupportTickets();
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Permission denied');
    }
  });
});

// ---------------------------------------------------------------------------
// getSupportTicketDetail
// ---------------------------------------------------------------------------

describe('getSupportTicketDetail', () => {
  it('calls get_support_ticket_detail RPC and returns data', async () => {
    const mockDetail = { id: 'ticket-1', subject: 'Bug', messages: [] };
    supabase.rpc.mockResolvedValue({ data: mockDetail, error: null });

    const result = await getSupportTicketDetail('ticket-1');

    expect(result).toEqual(mockDetail);
    expect(supabase.rpc).toHaveBeenCalledWith('get_support_ticket_detail', {
      p_ticket_id: 'ticket-1',
    });
  });

  it('returns null when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await getSupportTicketDetail('ticket-1');
    expect(result).toBeNull();
  });

  it('throws when ticketId is missing', async () => {
    await expect(getSupportTicketDetail('')).rejects.toThrow('ticketId is required');
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Ticket not found' },
    });

    try {
      await getSupportTicketDetail('ticket-1');
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Ticket not found');
    }
  });
});

// ---------------------------------------------------------------------------
// addSupportTicketMessage
// ---------------------------------------------------------------------------

describe('addSupportTicketMessage', () => {
  it('calls add_support_ticket_message RPC with correct params', async () => {
    const mockResult = { id: 'msg-1', ticket_id: 'ticket-1' };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await addSupportTicketMessage({
      ticket_id: 'ticket-1',
      body: 'This is a reply',
      attachment_paths: ['/uploads/file1.png'],
      is_internal: false,
    });

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'add_support_ticket_message',
      expect.objectContaining({
        p_ticket_id: 'ticket-1',
        p_body: 'This is a reply',
        p_attachment_paths: ['/uploads/file1.png'],
        p_is_internal: false,
      })
    );
  });

  it('throws when ticket_id is missing', async () => {
    await expect(
      addSupportTicketMessage({ ticket_id: '', body: 'reply' })
    ).rejects.toThrow('ticket_id is required');
  });

  it('throws when body is missing', async () => {
    await expect(
      addSupportTicketMessage({ ticket_id: 'ticket-1', body: '' })
    ).rejects.toThrow('Message body is required');
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Ticket is closed' },
    });

    try {
      await addSupportTicketMessage({ ticket_id: 'ticket-1', body: 'reply' });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Ticket is closed');
    }
  });
});
