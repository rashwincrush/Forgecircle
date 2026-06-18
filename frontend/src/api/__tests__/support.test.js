/**
 * Support API — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit + @SaaSArchitect
 * Date: 2026-06-16
 */

import {
  createSupportTicket,
  listMySupportTickets,
  getSupportTicketDetail,
  addSupportTicketMessage,
  searchSupportArticles,
  recordSupportSearch,
  adminListSupportTickets,
  adminUpdateSupportTicketStatus,
  adminAssignSupportTicket,
  adminAddSupportTicketMessage,
} from '../support';

import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: (fn) => fn(),
}));

beforeEach(() => {
  jest.clearAllMocks();
});

describe('createSupportTicket', () => {
  it('creates a ticket with valid payload', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 't1', ticket_number: 'SUP-00001' }, error: null });
    const result = await createSupportTicket({
      ticket_type: 'bug',
      subject: 'Test subject',
      description: 'Test description',
      severity: 'medium',
    });
    expect(result.ticket_number).toBe('SUP-00001');
    expect(supabase.rpc).toHaveBeenCalledWith('create_support_ticket', expect.any(Object));
  });

  it('throws on empty subject', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'bug', subject: '', description: 'desc' })
    ).rejects.toThrow('Subject is required');
  });

  it('throws on empty description', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'bug', subject: 'subj', description: '' })
    ).rejects.toThrow('Description is required');
  });

  it('throws on invalid ticket type', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'invalid', subject: 'subj', description: 'desc' })
    ).rejects.toThrow('Invalid ticket type');
  });

  it('throws on invalid severity', async () => {
    await expect(
      createSupportTicket({ ticket_type: 'bug', subject: 'subj', description: 'desc', severity: 'invalid' })
    ).rejects.toThrow('Invalid severity');
  });

  it('sanitizes subject to max 500 chars', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 't1' }, error: null });
    const longSubject = 'a'.repeat(1000);
    await createSupportTicket({
      ticket_type: 'bug',
      subject: longSubject,
      description: 'desc',
    });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_subject.length).toBe(500);
  });

  it('sanitizes description to max 5000 chars', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 't1' }, error: null });
    const longDesc = 'b'.repeat(10000);
    await createSupportTicket({
      ticket_type: 'bug',
      subject: 'subj',
      description: longDesc,
    });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_description.length).toBe(5000);
  });
});

describe('listMySupportTickets', () => {
  it('returns tickets with default pagination', async () => {
    supabase.rpc.mockResolvedValue({ data: [{ id: 't1' }], error: null });
    const result = await listMySupportTickets();
    expect(result).toEqual([{ id: 't1' }]);
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_limit).toBe(20);
    expect(args.p_offset).toBe(0);
  });

  it('clamps limit to 100', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });
    await listMySupportTickets({ limit: 500 });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_limit).toBe(100);
  });

  it('uses status filter when provided', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });
    await listMySupportTickets({ status: 'open' });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_status).toBe('open');
  });
});

describe('getSupportTicketDetail', () => {
  it('returns ticket detail', async () => {
    supabase.rpc.mockResolvedValue({ data: { ticket: { id: 't1' } }, error: null });
    const result = await getSupportTicketDetail('t1');
    expect(result.ticket.id).toBe('t1');
  });

  it('throws when ticketId is missing', async () => {
    await expect(getSupportTicketDetail('')).rejects.toThrow('ticketId is required');
    await expect(getSupportTicketDetail(null)).rejects.toThrow('ticketId is required');
  });
});

describe('addSupportTicketMessage', () => {
  it('adds a message with valid payload', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'm1' }, error: null });
    const result = await addSupportTicketMessage({
      ticket_id: 't1',
      body: 'Hello',
      attachment_paths: ['/a.png'],
    });
    expect(result.id).toBe('m1');
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_attachment_paths).toEqual(['/a.png']);
  });

  it('throws when ticket_id is missing', async () => {
    await expect(addSupportTicketMessage({ body: 'Hello' })).rejects.toThrow('ticket_id is required');
  });

  it('throws on empty body', async () => {
    await expect(addSupportTicketMessage({ ticket_id: 't1', body: '' })).rejects.toThrow('Message body is required');
  });

  it('filters non-string attachment paths', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'm1' }, error: null });
    await addSupportTicketMessage({
      ticket_id: 't1',
      body: 'Hello',
      attachment_paths: ['/a.png', 123, null, '/b.pdf'],
    });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_attachment_paths).toEqual(['/a.png', '/b.pdf']);
  });

  it('caps attachment paths at 500 chars', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'm1' }, error: null });
    const longPath = '/path/' + 'x'.repeat(1000);
    await addSupportTicketMessage({
      ticket_id: 't1',
      body: 'Hello',
      attachment_paths: [longPath],
    });
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_attachment_paths[0].length).toBe(500);
  });
});

describe('searchSupportArticles', () => {
  it('searches with query and module', async () => {
    supabase.rpc.mockResolvedValue({ data: [{ id: 'a1', title: 'How to' }], error: null });
    const result = await searchSupportArticles({ query: 'profile', module: 'profile', limit: 5 });
    expect(result.length).toBe(1);
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_query).toBe('profile');
    expect(args.p_module).toBe('profile');
    expect(args.p_limit).toBe(5);
  });

  it('clamps limit between 1 and 50', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });
    await searchSupportArticles({ query: 'x', limit: 0 });
    expect(supabase.rpc.mock.calls[0][1].p_limit).toBe(1);

    jest.clearAllMocks();
    supabase.rpc.mockResolvedValue({ data: [], error: null });
    await searchSupportArticles({ query: 'x', limit: 100 });
    expect(supabase.rpc.mock.calls[0][1].p_limit).toBe(50);
  });
});

describe('recordSupportSearch', () => {
  it('records search without throwing on error', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: new Error('db down') });
    const spy = jest.spyOn(console, 'error').mockImplementation(() => {});
    const result = await recordSupportSearch({ query: 'test' });
    expect(result).toBeNull();
    spy.mockRestore();
  });

  it('returns log entry on success', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'log1' }, error: null });
    const result = await recordSupportSearch({ query: 'jobs', results_count: 3 });
    expect(result.id).toBe('log1');
  });
});

describe('adminListSupportTickets', () => {
  it('lists tickets with filters', async () => {
    supabase.rpc.mockResolvedValue({ data: [{ id: 't1' }], error: null });
    const result = await adminListSupportTickets({ status: 'open', severity: 'critical', search: 'payment' });
    expect(result.length).toBe(1);
    const args = supabase.rpc.mock.calls[0][1];
    expect(args.p_status).toBe('open');
    expect(args.p_severity).toBe('critical');
    expect(args.p_search).toBe('payment');
  });

  it('clamps limit to 100', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });
    await adminListSupportTickets({ limit: 200 });
    expect(supabase.rpc.mock.calls[0][1].p_limit).toBe(100);
  });
});

describe('adminUpdateSupportTicketStatus', () => {
  it('updates status with reason', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 't1', status: 'resolved' }, error: null });
    const result = await adminUpdateSupportTicketStatus({ ticketId: 't1', newStatus: 'resolved', reason: 'Fixed' });
    expect(result.status).toBe('resolved');
  });

  it('throws on invalid status', async () => {
    await expect(
      adminUpdateSupportTicketStatus({ ticketId: 't1', newStatus: 'invalid' })
    ).rejects.toThrow('Invalid status');
  });

  it('throws when ticketId is missing', async () => {
    await expect(
      adminUpdateSupportTicketStatus({ ticketId: '', newStatus: 'closed' })
    ).rejects.toThrow('ticketId is required');
  });
});

describe('adminAssignSupportTicket', () => {
  it('assigns ticket to admin', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 't1', assigned_to: 'admin-1' }, error: null });
    const result = await adminAssignSupportTicket({ ticketId: 't1', assignedTo: 'admin-1' });
    expect(result.assigned_to).toBe('admin-1');
  });

  it('throws when ticketId is missing', async () => {
    await expect(adminAssignSupportTicket({ ticketId: '' })).rejects.toThrow('ticketId is required');
  });
});

describe('adminAddSupportTicketMessage', () => {
  it('adds internal note', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'm1', is_internal: true }, error: null });
    const result = await adminAddSupportTicketMessage({ ticketId: 't1', body: 'Internal note', isInternal: true });
    expect(result.is_internal).toBe(true);
  });

  it('throws when ticketId is missing', async () => {
    await expect(adminAddSupportTicketMessage({ body: 'note' })).rejects.toThrow('ticketId is required');
  });

  it('throws on empty body', async () => {
    await expect(adminAddSupportTicketMessage({ ticketId: 't1', body: '' })).rejects.toThrow('Message body is required');
  });
});
