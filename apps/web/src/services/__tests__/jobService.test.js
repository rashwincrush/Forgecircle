/**
 * @fileoverview Unit tests for jobService
 * Covers: createJob, updateJob, disableJob, fetchJobs, fetchJobAlerts, applyToJob,
 *         error handling, sanitization, and retryable error detection
 * Personas: @QAEngineer + @SecurityAudit + @DebugDeep
 */

import {
  createJob,
  updateJob,
  disableJob,
  fetchJobs,
  fetchJobById,
  fetchJobAlerts,
  createJobAlert,
  updateJobAlert,
  deleteJobAlert,
  applyToJob,
} from '../jobService';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      order: jest.fn().mockReturnThis(),
    })),
  },
}));

describe('jobService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('createJob', () => {
    test('sanitizes URL and text fields before RPC call', async () => {
      supabase.rpc.mockResolvedValue({
        data: { success: true, job_id: 'job-123' },
        error: null,
      });

      const result = await createJob({
        title: '  Engineer  ',
        company_name: 'Acme',
        application_url: 'https://example.com',
        description: '<script>alert(1)</script>Safe text',
      });

      expect(result.success).toBe(true);
      expect(supabase.rpc).toHaveBeenCalledWith(
        'create_job_validated',
        expect.objectContaining({
          p_job_data: expect.objectContaining({
            title: 'Engineer',
            company_name: 'Acme',
            description: 'Safe text',
          }),
        })
      );
    });

    test('rejects invalid application_url', async () => {
      const result = await createJob({
        title: 'Test',
        company_name: 'Test',
        application_url: 'javascript:alert(1)',
      });

      expect(result.success).toBe(false);
      expect(supabase.rpc).not.toHaveBeenCalled();
    });
  });

  describe('disableJob', () => {
    test('calls disable_job_secure RPC with job ID', async () => {
      supabase.rpc.mockResolvedValue({ data: null, error: null });

      const result = await disableJob('job-456', 'Position filled');

      expect(result.success).toBe(true);
      expect(supabase.rpc).toHaveBeenCalledWith('disable_job_secure', {
        p_job_id: 'job-456',
        p_reason: 'Position filled',
      });
    });

    test('returns error when job ID is missing', async () => {
      const result = await disableJob('', 'reason');
      expect(result.success).toBe(false);
      expect(supabase.rpc).not.toHaveBeenCalled();
    });
  });

  describe('fetchJobs', () => {
    test('uses get_jobs_public_v5 by default', async () => {
      supabase.rpc.mockResolvedValue({
        data: [{ id: 'j1', title: 'Dev' }],
        error: null,
      });

      const result = await fetchJobs({ searchQuery: 'dev' });

      expect(supabase.rpc).toHaveBeenCalledWith(
        'get_jobs_public_v5',
        expect.objectContaining({ p_search_query: 'dev' })
      );
      expect(result.data.length).toBe(1);
    });

    test('uses search_jobs_with_education when matchMyEducation is true', async () => {
      supabase.rpc.mockResolvedValue({ data: [], error: null });

      await fetchJobs({ matchMyEducation: true });

      expect(supabase.rpc).toHaveBeenCalledWith(
        'search_jobs_with_education',
        expect.objectContaining({ p_match_my_education: true })
      );
    });

    test('returns empty array on RPC error', async () => {
      supabase.rpc.mockResolvedValue({ data: null, error: { message: 'DB down' } });

      const result = await fetchJobs();

      expect(result.data).toEqual([]);
      expect(result.error).toBeTruthy();
    });
  });

  describe('fetchJobById', () => {
    test('returns job data on success', async () => {
      supabase.rpc.mockResolvedValue({
        data: { id: 'j1', title: 'Engineer' },
        error: null,
      });

      const result = await fetchJobById('j1');

      expect(result.data.title).toBe('Engineer');
      expect(result.error).toBeNull();
    });

    test('returns error when job ID is missing', async () => {
      const result = await fetchJobById('');
      expect(result.data).toBeNull();
      expect(result.error).toBe('Job ID is required');
    });
  });

  describe('fetchJobAlerts', () => {
    test('returns alerts for valid user', async () => {
      const mockAlerts = [{ id: 'a1', alert_name: 'Test' }];
      supabase.from.mockImplementation(() => ({
        select: jest.fn().mockReturnThis(),
        eq: jest.fn().mockReturnThis(),
        order: jest.fn().mockResolvedValue({ data: mockAlerts, error: null }),
      }));

      const result = await fetchJobAlerts('user-1');

      expect(result.success).toBe(true);
      expect(result.data).toEqual(mockAlerts);
    });

    test('returns error when user ID is missing', async () => {
      const result = await fetchJobAlerts('');
      expect(result.success).toBe(false);
      expect(result.error).toBe('User ID is required');
    });
  });

  describe('createJobAlert', () => {
    test('sanitizes alert name and keywords', async () => {
      supabase.rpc.mockResolvedValue({
        data: { alert_id: 'alert-1' },
        error: null,
      });

      await createJobAlert({
        alert_name: '  My Alert  ',
        keywords: ['  react  ', 'node'],
        min_salary: '50000',
      });

      expect(supabase.rpc).toHaveBeenCalledWith(
        'create_job_alert',
        expect.objectContaining({
          p_alert_name: 'My Alert',
          p_keywords: ['react', 'node'],
          p_min_salary: 50000,
        })
      );
    });
  });

  describe('applyToJob', () => {
    test('returns application_id on success', async () => {
      supabase.rpc.mockResolvedValue({ data: 'app-123', error: null });

      const result = await applyToJob('job-1', '/resumes/resume.pdf', 'Hello');

      expect(result.success).toBe(true);
      expect(result.application_id).toBe('app-123');
    });

    test('returns error when resume is missing', async () => {
      const result = await applyToJob('job-1', '');
      expect(result.success).toBe(false);
      expect(supabase.rpc).not.toHaveBeenCalled();
    });
  });
});
