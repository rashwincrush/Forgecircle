/**
 * Admin Moderation API — Unit Tests
 * FADOS V4 — @SecurityAudit + @QAEngineer + @SaaSArchitect
 * Date: 2026-06-16
 */

import {
  adminListMessageReports,
  adminMessageReportStats,
  adminResolveMessageReport,
  adminBulkResolveMessageReports,
  adminExportMessageReports,
  adminDeleteMessageReport,
} from '../adminModeration';
import { supabase } from '../../utils/supabase';
import { withRetry } from '../../utils/withRetry';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
    auth: {
      getUser: jest.fn().mockResolvedValue({
        data: { user: { id: 'super-admin-id' } },
      }),
    },
    from: jest.fn().mockReturnValue({
      select: jest.fn().mockReturnValue({
        eq: jest.fn().mockReturnValue({
          maybeSingle: jest.fn().mockResolvedValue({
            data: { role: 'super_admin' },
          }),
        }),
      }),
    }),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: jest.fn((fn) => fn()),
}));

const mockRpc = supabase.rpc;

beforeEach(() => {
  jest.clearAllMocks();
  withRetry.mockImplementation((fn) => fn());
  // Re-establish auth/profile mock for requireSuperAdmin guard
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'super-admin-id' } },
  });
  supabase.from.mockReturnValue({
    select: jest.fn().mockReturnValue({
      eq: jest.fn().mockReturnValue({
        maybeSingle: jest.fn().mockResolvedValue({
          data: { role: 'super_admin' },
        }),
      }),
    }),
  });
});

describe('adminModeration.js — enterprise readiness', () => {
  const VALID_UUID = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';

  describe('adminListMessageReports', () => {
    it('returns reports on success', async () => {
      const reports = [{ id: VALID_UUID, reason: 'Spam' }];
      mockRpc.mockResolvedValue({ data: reports, error: null });
      const result = await adminListMessageReports({ status: 'open', search: 'spam', limit: 10, offset: 5 });
      expect(result).toEqual(reports);
      expect(mockRpc).toHaveBeenCalledWith('admin_message_reports_paginated', {
        p_status: 'open',
        p_search: 'spam',
        p_limit: 10,
        p_offset: 5,
      });
    });

    it('defaults status and search to null', async () => {
      mockRpc.mockResolvedValue({ data: [], error: null });
      await adminListMessageReports({});
      expect(mockRpc).toHaveBeenCalledWith('admin_message_reports_paginated', {
        p_status: null,
        p_search: null,
        p_limit: 50,
        p_offset: 0,
      });
    });

    it('returns empty array when data is null', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      const result = await adminListMessageReports({});
      expect(result).toEqual([]);
    });

    it('throws on RPC error', async () => {
      mockRpc.mockRejectedValue(new Error('DB fail'));
      await expect(adminListMessageReports({})).rejects.toThrow('DB fail');
    });
  });

  describe('adminMessageReportStats', () => {
    it('returns normalized counts', async () => {
      mockRpc.mockResolvedValue({
        data: [
          { status: 'open', count: '3' },
          { status: 'resolved', count: '7' },
        ],
        error: null,
      });
      const result = await adminMessageReportStats();
      expect(result).toEqual({ open: 3, under_review: 0, resolved: 7, dismissed: 0 });
    });

    it('returns zeros when data is null', async () => {
      mockRpc.mockResolvedValue({ data: null, error: null });
      const result = await adminMessageReportStats();
      expect(result).toEqual({ open: 0, under_review: 0, resolved: 0, dismissed: 0 });
    });
  });

  describe('adminResolveMessageReport', () => {
    it('resolves with notes', async () => {
      mockRpc.mockResolvedValue({ error: null });
      const result = await adminResolveMessageReport({ reportId: VALID_UUID, status: 'resolved', notes: 'Fixed' });
      expect(result).toEqual({ ok: true });
      expect(mockRpc).toHaveBeenCalledWith('admin_resolve_message_report', {
        p_report_id: VALID_UUID,
        p_status: 'resolved',
        p_notes: 'Fixed',
      });
    });

    it('throws when reportId is missing', async () => {
      await expect(adminResolveMessageReport({ status: 'resolved' })).rejects.toThrow('reportId is required');
    });

    it('throws on invalid status', async () => {
      await expect(adminResolveMessageReport({ reportId: VALID_UUID, status: 'open' }))
        .rejects.toThrow('Invalid status');
    });

    it('truncates notes to max length', async () => {
      mockRpc.mockResolvedValue({ error: null });
      const longNotes = 'x'.repeat(2001);
      await adminResolveMessageReport({ reportId: VALID_UUID, status: 'resolved', notes: longNotes });
      const callArg = mockRpc.mock.calls[0][1];
      expect(callArg.p_notes.length).toBe(2000);
    });
  });

  describe('adminBulkResolveMessageReports', () => {
    it('bulk resolves with correct params', async () => {
      mockRpc.mockResolvedValue({ data: 3, error: null });
      const result = await adminBulkResolveMessageReports({
        reportIds: [VALID_UUID, 'b1ffcdaa-ad1c-5f19-cc7e-7ccace491b22'],
        status: 'resolved',
      });
      expect(result).toEqual({ updated: 3 });
      expect(mockRpc).toHaveBeenCalledWith('admin_bulk_resolve_message_reports', {
        p_report_ids: [VALID_UUID, 'b1ffcdaa-ad1c-5f19-cc7e-7ccace491b22'],
        p_status: 'resolved',
        p_notes: null,
      });
    });

    it('throws when reportIds is empty', async () => {
      await expect(adminBulkResolveMessageReports({ reportIds: [], status: 'resolved' }))
        .rejects.toThrow('reportIds must be a non-empty array');
    });

    it('throws when reportIds is not an array', async () => {
      await expect(adminBulkResolveMessageReports({ reportIds: 'bad', status: 'resolved' }))
        .rejects.toThrow('reportIds must be a non-empty array');
    });
  });

  describe('adminExportMessageReports', () => {
    it('returns export data', async () => {
      const rows = [{ id: VALID_UUID, reason: 'Spam' }];
      mockRpc.mockResolvedValue({ data: rows, error: null });
      const result = await adminExportMessageReports({ status: 'open', search: 'spam' });
      expect(result).toEqual(rows);
      expect(mockRpc).toHaveBeenCalledWith('admin_export_message_reports', {
        p_status: 'open',
        p_search: 'spam',
      });
    });

    it('defaults to null filters', async () => {
      mockRpc.mockResolvedValue({ data: [], error: null });
      await adminExportMessageReports({});
      expect(mockRpc).toHaveBeenCalledWith('admin_export_message_reports', {
        p_status: null,
        p_search: null,
      });
    });
  });

  describe('adminDeleteMessageReport', () => {
    it('deletes a report', async () => {
      mockRpc.mockResolvedValue({ error: null });
      const result = await adminDeleteMessageReport(VALID_UUID);
      expect(result).toEqual({ ok: true });
      expect(mockRpc).toHaveBeenCalledWith('admin_delete_message_report', {
        p_report_id: VALID_UUID,
      });
    });

    it('throws when reportId is missing', async () => {
      await expect(adminDeleteMessageReport('')).rejects.toThrow('reportId is required');
    });
  });
});
