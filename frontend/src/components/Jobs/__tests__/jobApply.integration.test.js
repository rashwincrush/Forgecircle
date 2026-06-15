/**
 * Integration tests for job_apply RPC, RLS boundaries, and status transitions
 *
 * These tests verify:
 * 1. job_apply RPC correctly inserts applications with proper validation
 * 2. RLS policies prevent unauthorized access to job_applications
 * 3. Application status transitions follow the correct flow
 * 4. Duplicate applications are prevented
 *
 * Note: These are integration tests that require a test database or mocked Supabase client.
 * For local development, these tests are skipped by default.
 */

import { supabase } from '../../../utils/supabase';

describe.skip('job_apply RPC integration', () => {
  let testJobId;
  let testUserId;
  let testApplicationId;

  beforeAll(async () => {
    // Setup: Create a test job and user
    // In a real environment, this would use test fixtures
    const { data: job } = await supabase
      .from('jobs')
      .insert({
        title: 'Test Job for Integration',
        company_name: 'Test Company',
        location: 'Remote',
        description: 'Test description',
        posted_by: testUserId,
        is_active: true,
      })
      .select('id')
      .single();

    testJobId = job?.id;
  });

  afterAll(async () => {
    // Cleanup: Remove test data
    if (testApplicationId) {
      await supabase.from('job_applications').delete().eq('id', testApplicationId);
    }
    if (testJobId) {
      await supabase.from('jobs').delete().eq('id', testJobId);
    }
  });

  test('should create application with valid data', async () => {
    const { data, error } = await supabase.rpc('job_apply', {
      p_job_id: testJobId,
      p_applicant_id: testUserId,
      p_cover_letter: 'Test cover letter',
      p_resume_url: 'https://example.com/resume.pdf',
    });

    expect(error).toBeNull();
    expect(data).toBeTruthy();
    testApplicationId = data; // Store for cleanup

    // Verify the application was created
    const { data: application } = await supabase
      .from('job_applications')
      .select('*')
      .eq('id', data)
      .single();

    expect(application).toBeTruthy();
    expect(application.job_id).toBe(testJobId);
    expect(application.applicant_id).toBe(testUserId);
    expect(application.status).toBe('pending');
  });

  test('should prevent duplicate applications', async () => {
    const { error: firstError } = await supabase.rpc('job_apply', {
      p_job_id: testJobId,
      p_applicant_id: testUserId,
      p_cover_letter: 'First application',
    });

    expect(firstError).toBeNull();

    // Try to apply again
    const { error: secondError } = await supabase.rpc('job_apply', {
      p_job_id: testJobId,
      p_applicant_id: testUserId,
      p_cover_letter: 'Duplicate application',
    });

    expect(secondError).toBeTruthy();
    expect(secondError.message).toMatch(/already applied|duplicate/i);
  });

  test('should reject application for inactive job', async () => {
    // Deactivate the job
    await supabase.from('jobs').update({ is_active: false }).eq('id', testJobId);

    const { error } = await supabase.rpc('job_apply', {
      p_job_id: testJobId,
      p_applicant_id: testUserId,
    });

    expect(error).toBeTruthy();
    expect(error.message).toMatch(/inactive|closed/i);
  });

  test('should reject application with invalid job_id', async () => {
    const { error } = await supabase.rpc('job_apply', {
      p_job_id: '00000000-0000-0000-0000-000000000000',
      p_applicant_id: testUserId,
    });

    expect(error).toBeTruthy();
  });
});

describe.skip('RLS boundaries for job_applications', () => {
  let applicantId;
  let employerId;
  // eslint-disable-next-line no-unused-vars
  let adminId;
  let testJobId;
  // eslint-disable-next-line no-unused-vars
  let testApplicationId;

  beforeAll(async () => {
    // Setup test users with different roles
    // This would normally use test fixtures
  });

  afterAll(async () => {
    // Cleanup
  });

  test('applicant can only view their own applications', async () => {
    // Mock auth as applicant
    const { data: applications, error } = await supabase
      .from('job_applications')
      .select('*')
      .eq('applicant_id', applicantId);

    expect(error).toBeNull();
    expect(applications).toHaveLength(1);
    expect(applications[0].applicant_id).toBe(applicantId);
  });

  test('employer can view applications for their jobs', async () => {
    // Mock auth as employer
    const { data: applications, error } = await supabase
      .from('job_applications')
      .select('*')
      .eq('job_id', testJobId);

    expect(error).toBeNull();
    expect(applications).toHaveLength(1);
  });

  test('employer cannot view applications for other employers jobs', async () => {
    // Mock auth as employer
    const { data: applications, error } = await supabase
      .from('job_applications')
      .select('*')
      .neq('job.posted_by', employerId);

    // RLS should prevent this
    expect(error).toBeTruthy();
    expect(applications).toBeNull();
  });

  test('admin can view all applications', async () => {
    // Mock auth as admin
    const { data: applications, error } = await supabase
      .from('job_applications')
      .select('*');

    expect(error).toBeNull();
    expect(applications.length).toBeGreaterThan(0);
  });
});

describe.skip('Application status transitions', () => {
  let testApplicationId;

  beforeAll(async () => {
    // Setup test application
  });

  afterAll(async () => {
    // Cleanup
  });

  test('should transition from pending to shortlisted', async () => {
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'shortlisted',
    });

    expect(error).toBeNull();

    const { data: application } = await supabase
      .from('job_applications')
      .select('status')
      .eq('id', testApplicationId)
      .single();

    expect(application.status).toBe('shortlisted');
  });

  test('should transition from shortlisted to interview_scheduled', async () => {
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'interview_scheduled',
    });

    expect(error).toBeNull();

    const { data: application } = await supabase
      .from('job_applications')
      .select('status')
      .eq('id', testApplicationId)
      .single();

    expect(application.status).toBe('interview_scheduled');
  });

  test('should transition from interview_scheduled to offered', async () => {
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'offered',
    });

    expect(error).toBeNull();

    const { data: application } = await supabase
      .from('job_applications')
      .select('status')
      .eq('id', testApplicationId)
      .single();

    expect(application.status).toBe('offered');
  });

  test('should transition from offered to accepted', async () => {
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'accepted',
    });

    expect(error).toBeNull();

    const { data: application } = await supabase
      .from('job_applications')
      .select('status')
      .eq('id', testApplicationId)
      .single();

    expect(application.status).toBe('accepted');
  });

  test('should allow rejection at any stage', async () => {
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'rejected',
    });

    expect(error).toBeNull();

    const { data: application } = await supabase
      .from('job_applications')
      .select('status')
      .eq('id', testApplicationId)
      .single();

    expect(application.status).toBe('rejected');
  });

  test('should prevent invalid status transitions', async () => {
    // Try to set an invalid status
    const { error } = await supabase.rpc('set_application_status', {
      p_application_id: testApplicationId,
      p_status: 'invalid_status',
    });

    expect(error).toBeTruthy();
  });
});
