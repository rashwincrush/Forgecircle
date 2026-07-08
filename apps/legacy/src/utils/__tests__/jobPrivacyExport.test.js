/**
 * @fileoverview Unit tests for jobPrivacyExport utility
 * Covers: exportJobData, toJSONBlob, downloadBlob
 * Personas: @SecurityAudit + @QAEngineer
 */

import { exportJobData, toJSONBlob, downloadBlob } from '../jobPrivacyExport';
import { supabase } from '../supabase';

jest.mock('../supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      order: jest.fn().mockResolvedValue({ data: [], error: null }),
    })),
  },
}));

describe('jobPrivacyExport', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('returns null when userId is missing', async () => {
    const result = await exportJobData('');
    expect(result).toBeNull();
  });

  test('exports structured data for a user', async () => {
    supabase.from.mockImplementation((table) => {
      const mockData = {
        job_applications: [{ id: 'app-1', job_id: 'j1', status: 'submitted' }],
        job_alerts: [{ id: 'alert-1', alert_name: 'Test' }],
        job_bookmarks: [{ id: 'bm-1', job_id: 'j1' }],
        offer_letters: [{ id: 'off-1', job_id: 'j1', status: 'sent' }],
      };
      return {
        select: jest.fn().mockReturnThis(),
        eq: jest.fn().mockReturnThis(),
        order: jest.fn().mockResolvedValue({ data: mockData[table] || [], error: null }),
      };
    });

    const result = await exportJobData('user-1');

    expect(result).toBeTruthy();
    expect(result.user_id).toBe('user-1');
    expect(result.applications).toHaveLength(1);
    expect(result.alerts).toHaveLength(1);
    expect(result.bookmarks).toHaveLength(1);
    expect(result.offers).toHaveLength(1);
    expect(result.exported_at).toBeTruthy();
  });

  test('handles query errors gracefully', async () => {
    supabase.from.mockImplementation(() => ({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      order: jest.fn().mockResolvedValue({ data: null, error: { message: 'DB error' } }),
    }));

    const result = await exportJobData('user-1');

    expect(result.applications).toEqual([]);
    expect(result.alerts).toEqual([]);
    expect(result.bookmarks).toEqual([]);
    expect(result.offers).toEqual([]);
  });

  test('toJSONBlob returns a Blob', () => {
    const blob = toJSONBlob({ test: true });
    expect(blob).toBeInstanceOf(Blob);
    expect(blob.type).toBe('application/json');
  });

  test('downloadBlob triggers anchor click', () => {
    const originalCreateObjectURL = URL.createObjectURL;
    const originalRevokeObjectURL = URL.revokeObjectURL;
    URL.createObjectURL = jest.fn(() => 'blob:test');
    URL.revokeObjectURL = jest.fn();

    const createElementSpy = jest.spyOn(document, 'createElement').mockReturnValue({
      click: jest.fn(),
    });
    const appendSpy = jest.spyOn(document.body, 'appendChild').mockImplementation(() => {});
    const removeSpy = jest.spyOn(document.body, 'removeChild').mockImplementation(() => {});

    const blob = new Blob(['test']);
    downloadBlob(blob, 'test.json');

    expect(createElementSpy).toHaveBeenCalledWith('a');

    URL.createObjectURL = originalCreateObjectURL;
    URL.revokeObjectURL = originalRevokeObjectURL;
    createElementSpy.mockRestore();
    appendSpy.mockRestore();
    removeSpy.mockRestore();
  });
});
