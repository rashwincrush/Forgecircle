/**
 * @fileoverview Unit tests for jobErrors utility
 * Covers: error mapping, retryable detection, status codes
 * Personas: @QAEngineer + @DebugDeep
 */

import {
  JOB_ERROR_CODES,
  mapJobError,
  isRetryableError,
  getErrorStatusCode,
} from '../jobErrors';

describe('jobErrors', () => {
  describe('JOB_ERROR_CODES', () => {
    test('contains all expected error messages', () => {
      expect(JOB_ERROR_CODES.JOB_NOT_FOUND).toBeTruthy();
      expect(JOB_ERROR_CODES.NOT_AUTHORIZED).toBeTruthy();
      expect(JOB_ERROR_CODES.ALREADY_APPLIED).toBeTruthy();
      expect(JOB_ERROR_CODES.NETWORK_ERROR).toBeTruthy();
      expect(JOB_ERROR_CODES.UNKNOWN_ERROR).toBeTruthy();
    });
  });

  describe('mapJobError', () => {
    test('maps null error to UNKNOWN_ERROR', () => {
      expect(mapJobError(null)).toBe(JOB_ERROR_CODES.UNKNOWN_ERROR);
      expect(mapJobError(undefined)).toBe(JOB_ERROR_CODES.UNKNOWN_ERROR);
    });

    test('maps rate limit errors', () => {
      expect(mapJobError({ message: 'Rate limit exceeded' })).toBe(
        JOB_ERROR_CODES.RATE_LIMIT_EXCEEDED
      );
    });

    test('maps blocked user errors', () => {
      expect(mapJobError({ message: 'User is blocked' })).toBe(
        JOB_ERROR_CODES.BLOCKED_USER
      );
    });

    test('maps not found errors', () => {
      expect(mapJobError({ code: 'PGRST116' })).toBe(
        JOB_ERROR_CODES.JOB_NOT_FOUND
      );
      expect(mapJobError({ message: 'Record not found' })).toBe(
        JOB_ERROR_CODES.JOB_NOT_FOUND
      );
    });

    test('maps permission errors', () => {
      expect(mapJobError({ code: '42501' })).toBe(
        JOB_ERROR_CODES.NOT_AUTHORIZED
      );
      expect(mapJobError({ message: 'Not authorized' })).toBe(
        JOB_ERROR_CODES.NOT_AUTHORIZED
      );
    });

    test('maps already applied errors', () => {
      expect(mapJobError({ message: 'already applied' })).toBe(
        JOB_ERROR_CODES.ALREADY_APPLIED
      );
    });

    test('maps network TypeError', () => {
      const err = new TypeError('Failed to fetch');
      expect(mapJobError(err)).toBe(JOB_ERROR_CODES.NETWORK_ERROR);
    });

    test('returns user-friendly original message if short enough', () => {
      expect(mapJobError({ message: 'Custom user message' })).toBe(
        'Custom user message'
      );
    });

    test('falls back to UNKNOWN_ERROR for SQL leakage', () => {
      expect(mapJobError({ message: 'SQL syntax error near pg_' })).toBe(
        JOB_ERROR_CODES.UNKNOWN_ERROR
      );
    });
  });

  describe('isRetryableError', () => {
    test('returns false for null', () => {
      expect(isRetryableError(null)).toBe(false);
    });

    test('detects network TypeError', () => {
      const err = new TypeError('Failed to fetch');
      expect(isRetryableError(err)).toBe(true);
    });

    test('detects rate limit', () => {
      expect(isRetryableError({ message: 'Rate limit exceeded' })).toBe(true);
    });

    test('detects timeout', () => {
      expect(isRetryableError({ message: 'Request timeout', code: 'ETIMEDOUT' })).toBe(true);
    });

    test('detects 5xx server errors', () => {
      expect(isRetryableError({ status: 503 })).toBe(true);
      expect(isRetryableError({ status: 502 })).toBe(true);
    });

    test('returns false for 4xx client errors', () => {
      expect(isRetryableError({ status: 404 })).toBe(false);
      expect(isRetryableError({ status: 403 })).toBe(false);
    });
  });

  describe('getErrorStatusCode', () => {
    test('returns 403 for permission errors', () => {
      expect(getErrorStatusCode({ code: '42501' })).toBe(403);
    });

    test('returns 404 for not found', () => {
      expect(getErrorStatusCode({ code: 'PGRST116' })).toBe(404);
    });

    test('returns 409 for duplicates', () => {
      expect(getErrorStatusCode({ code: '23505' })).toBe(409);
    });

    test('returns 429 for rate limits', () => {
      expect(getErrorStatusCode({ message: 'Rate limit exceeded' })).toBe(429);
    });

    test('returns 400 for validation errors', () => {
      expect(getErrorStatusCode({ code: '23514' })).toBe(400);
    });

    test('returns 500 by default', () => {
      expect(getErrorStatusCode({})).toBe(500);
    });
  });
});
