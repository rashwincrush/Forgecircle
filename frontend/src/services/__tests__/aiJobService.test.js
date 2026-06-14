/**
 * @fileoverview Unit tests for aiJobService
 * Covers: callJobPostAI validation, error mapping, timeout handling
 * Personas: @QAEngineer + @SecurityAudit
 */

import { callJobPostAI } from '../aiJobService';

// ─── Mocks ──────────────────────────────────────────────────────────────────

global.fetch = jest.fn();

// ─── Test Suite ─────────────────────────────────────────────────────────────

describe('aiJobService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  // ── A. Input Validation ─────────────────────────────────────────────────

  test('rejects empty job text', async () => {
    const result = await callJobPostAI('', 'valid-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/paste job description/i);
    expect(global.fetch).not.toHaveBeenCalled();
  });

  test('rejects whitespace-only job text', async () => {
    const result = await callJobPostAI('   ', 'valid-token');
    expect(result.success).toBe(false);
    expect(global.fetch).not.toHaveBeenCalled();
  });

  test('rejects job text shorter than 50 characters', async () => {
    const result = await callJobPostAI('Short text.', 'valid-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/add more details/i);
    expect(global.fetch).not.toHaveBeenCalled();
  });

  test('rejects job text longer than 8000 characters', async () => {
    const longText = 'a'.repeat(8001);
    const result = await callJobPostAI(longText, 'valid-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/too long/i);
    expect(global.fetch).not.toHaveBeenCalled();
  });

  test('rejects when token is missing', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL.';
    const result = await callJobPostAI(validText, null);
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/authentication required/i);
    expect(global.fetch).not.toHaveBeenCalled();
  });

  // ── B. Successful Call ────────────────────────────────────────────────────

  test('calls Edge Function with correct headers and body', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL. Location: Bangalore.';
    const mockResponse = {
      success: true,
      suggestions: {
        job_title: 'Senior Software Engineer',
        company_name: 'Example Corp',
      },
    };

    global.fetch.mockResolvedValue({
      ok: true,
      json: async () => mockResponse,
    });

    const result = await callJobPostAI(validText, 'test-token');

    expect(global.fetch).toHaveBeenCalledWith(
      expect.stringContaining('/ai-job-post-assistant'),
      expect.objectContaining({
        method: 'POST',
        headers: expect.objectContaining({
          'Content-Type': 'application/json',
          'Authorization': 'Bearer test-token',
        }),
        body: JSON.stringify({ jobText: validText }),
      })
    );
    expect(result.success).toBe(true);
    expect(result.suggestions.job_title).toBe('Senior Software Engineer');
  });

  // ── C. Edge Function Errors ───────────────────────────────────────────────

  test('returns error when Edge Function returns non-OK status', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL.';

    global.fetch.mockResolvedValue({
      ok: false,
      status: 429,
      json: async () => ({ error: 'Rate limit exceeded' }),
    });

    const result = await callJobPostAI(validText, 'test-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/rate limit exceeded/i);
  });

  test('returns generic error when Edge Function body is unparseable', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL.';

    global.fetch.mockResolvedValue({
      ok: false,
      status: 500,
      json: async () => { throw new Error('Invalid JSON'); },
    });

    const result = await callJobPostAI(validText, 'test-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/Edge Function error: 500/i);
  });

  // ── D. Network Errors ─────────────────────────────────────────────────────

  test('handles network fetch failure gracefully', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL.';
    global.fetch.mockRejectedValue(new Error('Network error'));

    const result = await callJobPostAI(validText, 'test-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/network error|failed to process/i);
  });

  test('handles AbortError (timeout) gracefully', async () => {
    const validText = 'We are hiring a Senior Software Engineer with 5+ years of experience in React, Node.js, and PostgreSQL.';
    const abortError = new Error('The operation was aborted');
    abortError.name = 'AbortError';
    global.fetch.mockRejectedValue(abortError);

    const result = await callJobPostAI(validText, 'test-token');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/took too long|try a shorter description/i);
  });

  // ── E. Boundary Values ──────────────────────────────────────────────────

  test('accepts exactly 50 character job text (boundary)', async () => {
    const text50 = 'a'.repeat(50);
    global.fetch.mockResolvedValue({
      ok: true,
      json: async () => ({ success: true, suggestions: {} }),
    });

    const result = await callJobPostAI(text50, 'token');
    expect(result.success).toBe(true);
  });

  test('accepts exactly 8000 character job text (boundary)', async () => {
    const text8000 = 'a'.repeat(8000);
    global.fetch.mockResolvedValue({
      ok: true,
      json: async () => ({ success: true, suggestions: {} }),
    });

    const result = await callJobPostAI(text8000, 'token');
    expect(result.success).toBe(true);
  });
});
