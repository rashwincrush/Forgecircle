/**
 * Placement Drive Application — DB-level duplicate prevention unit tests
 * FADOS V4 — @DatabaseRLS + @SecurityAudit
 * Date: 2026-07-16
 *
 * P1-4: Verifies that applyToPlacementDrive handles duplicate application
 * errors gracefully when:
 *   1. The DB-level unique index (uq_job_applications_drive_applicant_active)
 *      rejects a concurrent duplicate insert (PostgreSQL code 23505).
 *   2. The RPC-level duplicate check returns a "already applied" error.
 *
 * Also verifies the success path.
 */

import { applyToPlacementDrive } from '../placementApi';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
    rpc: jest.fn(),
  },
}));

jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: { warn: jest.fn(), error: jest.fn(), info: jest.fn() },
}));

beforeEach(() => {
  jest.clearAllMocks();
});

const DRIVE_ID = '11111111-1111-4111-8111-111111111111';
const JOB_ID = '22222222-2222-4222-8222-222222222222';
const APPLICANT_ID = '33333333-3333-4333-8333-333333333333';

describe('applyToPlacementDrive — P1-4 DB-level duplicate prevention', () => {
  // -------------------------------------------------------------------------
  // Duplicate handling: DB-level unique violation (code 23505)
  // -------------------------------------------------------------------------
  it('handles DB unique constraint violation (23505) gracefully', async () => {
    // The RPC passes its internal duplicate check, but the DB-level unique
    // index rejects the insert because a concurrent request already created
    // the same application. This is the TOCTOU race P1-4 fixes.
    supabase.rpc.mockResolvedValue({
      data: null,
      error: {
        message: 'duplicate key value violates unique constraint "uq_job_applications_drive_applicant_active"',
        code: '23505',
      },
    });

    const result = await applyToPlacementDrive(DRIVE_ID, JOB_ID, APPLICANT_ID);

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.code).toBe('23505');
    expect(result.error.message).toContain('duplicate key value');

    // Verify the RPC was called with correct params
    expect(supabase.rpc).toHaveBeenCalledWith('apply_to_placement_drive_secure', {
      p_drive_id: DRIVE_ID,
      p_job_id: JOB_ID,
      p_applicant_id: APPLICANT_ID,
    });
  });

  // -------------------------------------------------------------------------
  // Duplicate handling: RPC-level "already applied" error
  // -------------------------------------------------------------------------
  it('handles RPC-level duplicate detection (already applied) gracefully', async () => {
    // The RPC detects the duplicate via its internal SELECT check and returns
    // a jsonb error response (no PostgREST error — data contains the error).
    supabase.rpc.mockResolvedValue({
      data: {
        success: false,
        error: 'You have already applied to this job',
        existing_application_id: 'app-existing-1',
      },
      error: null,
    });

    const result = await applyToPlacementDrive(DRIVE_ID, JOB_ID, APPLICANT_ID);

    // logAndReturn returns { data, error } — data contains the RPC jsonb
    expect(result.data).toBeTruthy();
    expect(result.data.success).toBe(false);
    expect(result.data.error).toContain('already applied');
    expect(result.data.existing_application_id).toBe('app-existing-1');
    expect(result.error).toBeNull();
  });

  // -------------------------------------------------------------------------
  // Duplicate handling: RPC returns other error (drive closed, deadline passed)
  // -------------------------------------------------------------------------
  it('handles RPC validation errors (drive not open) gracefully', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        success: false,
        error: 'This placement drive is not accepting applications (status: closed)',
      },
      error: null,
    });

    const result = await applyToPlacementDrive(DRIVE_ID, JOB_ID, APPLICANT_ID);

    expect(result.data).toBeTruthy();
    expect(result.data.success).toBe(false);
    expect(result.data.error).toContain('not accepting applications');
    expect(result.error).toBeNull();
  });

  // -------------------------------------------------------------------------
  // Success path
  // -------------------------------------------------------------------------
  it('successfully applies to a placement drive', async () => {
    const applicationId = '44444444-4444-4444-8444-444444444444';
    supabase.rpc.mockResolvedValue({
      data: {
        success: true,
        application_id: applicationId,
      },
      error: null,
    });

    const result = await applyToPlacementDrive(DRIVE_ID, JOB_ID, APPLICANT_ID);

    expect(result.data).toEqual({ success: true, application_id: applicationId });
    expect(result.error).toBeNull();

    // Verify the RPC was called with correct params
    expect(supabase.rpc).toHaveBeenCalledTimes(1);
    expect(supabase.rpc).toHaveBeenCalledWith('apply_to_placement_drive_secure', {
      p_drive_id: DRIVE_ID,
      p_job_id: JOB_ID,
      p_applicant_id: APPLICANT_ID,
    });
  });

  // -------------------------------------------------------------------------
  // Validation: invalid IDs rejected before RPC call
  // -------------------------------------------------------------------------
  it('rejects invalid drive ID without calling RPC', async () => {
    const result = await applyToPlacementDrive('not-a-uuid', JOB_ID, APPLICANT_ID);

    // validateId returns { error: { message } } with no data key
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid drive id');
    expect(supabase.rpc).not.toHaveBeenCalled();
  });

  it('rejects invalid job ID without calling RPC', async () => {
    const result = await applyToPlacementDrive(DRIVE_ID, 'bad', APPLICANT_ID);

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid job id');
    expect(supabase.rpc).not.toHaveBeenCalled();
  });

  it('rejects invalid applicant ID without calling RPC', async () => {
    const result = await applyToPlacementDrive(DRIVE_ID, JOB_ID, 'bad');

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid applicant id');
    expect(supabase.rpc).not.toHaveBeenCalled();
  });
});
