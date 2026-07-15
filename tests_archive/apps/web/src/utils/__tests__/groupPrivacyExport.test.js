/**
 * @fileoverview Unit tests for groupPrivacyExport utility
 * Covers: export structure, null safety, Blob generation
 * Personas: @QAEngineer + @SecurityAudit
 */

import { exportGroupData, toJSONBlob, downloadJSON } from '../groupPrivacyExport';

// Mock supabase and logger
jest.mock('../logger', () => ({
  __esModule: true,
  default: {
    error: jest.fn(),
    log: jest.fn(),
    warn: jest.fn(),
  },
}));

jest.mock('../supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      order: jest.fn().mockReturnThis(),
    })),
  },
}));

describe('groupPrivacyExport', () => {
  describe('toJSONBlob', () => {
    test('returns a Blob with correct type', () => {
      const blob = toJSONBlob({ test: true });
      expect(blob).toBeInstanceOf(Blob);
      expect(blob.type).toBe('application/json');
    });
  });

  describe('exportGroupData', () => {
    test('returns null when userId is missing', async () => {
      const result = await exportGroupData('');
      expect(result).toBeNull();
    });

    test('returns null when userId is null', async () => {
      const result = await exportGroupData(null);
      expect(result).toBeNull();
    });

    test('returns structured payload for valid userId', async () => {
      const { supabase } = require('../supabase');
      supabase.from.mockImplementation((table) => {
        const chain = {
          select: jest.fn().mockReturnThis(),
          eq: jest.fn().mockReturnThis(),
          order: jest.fn().mockResolvedValue({ data: [{ id: '1' }], error: null }),
        };
        return chain;
      });

      const result = await exportGroupData('user-123');
      expect(result).toBeTruthy();
      expect(result.user_id).toBe('user-123');
      expect(result.module).toBe('groups');
      expect(result.exported_at).toBeTruthy();
      expect(Array.isArray(result.memberships)).toBe(true);
      expect(Array.isArray(result.posts)).toBe(true);
      expect(Array.isArray(result.comments)).toBe(true);
      expect(Array.isArray(result.polls)).toBe(true);
      expect(Array.isArray(result.resources)).toBe(true);
      expect(Array.isArray(result.campaigns)).toBe(true);
    });
  });
});
