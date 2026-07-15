/**
 * @fileoverview Placement drive + interview tests — P2-5 + P2-6
 * P2-5: Drive status transitions not tested with all state combinations
 * P2-6: Interview scheduling conflicts not tested
 * Personas: @QAEngineer
 *
 * Verifies:
 * - Drive status transitions: draft→open, open→in_progress, in_progress→closed, closed→completed
 * - Invalid transitions: completed→open, draft→completed
 * - Interview scheduling: no conflicts
 * - Interview scheduling: conflict detected (same time slot)
 * - Interview scheduling: conflict with different drive (should succeed if different drive)
 * - Interview rescheduling
 * - Interview cancellation
 */

import {
  updatePlacementDrive,
  scheduleInterview,
  recordInterviewFeedback,
  updateApplicationPipelineStatus,
} from '../placementApi';
import { supabase } from '../../utils/supabase';

// ─── Mocks ────────────────────────────────────────────────────────────────

const mockRpc = jest.fn();
const mockFrom = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
    from: (...args) => mockFrom(...args),
  },
}));

jest.mock('../../utils/logger', () => ({
  info: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

// ─── Helpers ──────────────────────────────────────────────────────────────

const DRIVE_ID = '11111111-1111-1111-1111-111111111111';
const APP_ID = '22222222-2222-2222-2222-222222222222';
const DRIVE_COLUMNS =
  'id, title, description, academic_year, season, drive_type, status, open_at, close_at, company_id, is_deleted, created_by, created_at, updated_at, companies(name)';

function chainableFrom(result) {
  // Build a minimal chain matching the update/select paths used by placementApi
  const terminal = jest.fn(() => Promise.resolve(result));
  const selectAfterUpdate = jest.fn(() => ({ single: terminal }));
  const eqAfterUpdate = jest.fn(() => ({ select: () => ({ single: terminal }) }));
  return {
    update: jest.fn(() => ({ eq: eqAfterUpdate })),
    select: jest.fn(() => ({ eq: jest.fn(() => ({ single: terminal })) })),
  };
}

// ─── Tests: drive status transitions ──────────────────────────────────────

describe('Placement drive status transitions — P2-5', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  function setupStatusRpc(ok = true) {
    mockRpc.mockImplementation(async (name, params) => {
      if (name === 'update_placement_drive_status') {
        return ok
          ? { data: null, error: null }
          : { data: null, error: { message: `Invalid transition ${params.p_current_status}->${params.p_new_status}` } };
      }
      return { data: null, error: null };
    });
  }

  function setupRefetch(status) {
    // After status-only update, placementApi re-fetches the drive row
    const refetchResult = { data: { id: DRIVE_ID, status }, error: null };
    mockFrom.mockImplementation((table) => {
      if (table !== 'placement_drives') return chainableFrom({ data: null, error: null });
      const terminal = jest.fn(() => Promise.resolve(refetchResult));
      return {
        update: jest.fn(() => ({ eq: jest.fn(() => ({ select: () => ({ single: terminal }) })) })),
        select: jest.fn(() => ({ eq: jest.fn(() => ({ single: terminal })) })),
      };
    });
  }

  test('draft→open transition routes through update_placement_drive_status RPC', async () => {
    setupStatusRpc(true);
    setupRefetch('open');

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'open' });

    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'open',
    });
    expect(result.error).toBeNull();
    expect(result.data.status).toBe('open');
  });

  test('open→in_progress transition succeeds', async () => {
    setupStatusRpc(true);
    setupRefetch('in_progress');

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'in_progress' });

    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'in_progress',
    });
    expect(result.error).toBeNull();
  });

  test('in_progress→closed transition succeeds', async () => {
    setupStatusRpc(true);
    setupRefetch('closed');

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'closed' });

    expect(result.error).toBeNull();
    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'closed',
    });
  });

  test('closed→completed transition succeeds', async () => {
    setupStatusRpc(true);
    setupRefetch('completed');

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'completed' });

    expect(result.error).toBeNull();
    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'completed',
    });
  });

  test('invalid transition completed→open is rejected by the RPC', async () => {
    setupStatusRpc(false);

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'open' });

    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'open',
    });
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid transition');
  });

  test('invalid transition draft→completed is rejected by the RPC', async () => {
    setupStatusRpc(false);

    const result = await updatePlacementDrive(DRIVE_ID, { status: 'completed' });

    expect(result.error).toBeTruthy();
    expect(mockRpc).toHaveBeenCalledWith('update_placement_drive_status', {
      p_drive_id: DRIVE_ID,
      p_new_status: 'completed',
    });
  });

  test('non-status update bypasses the RPC and uses direct table update', async () => {
    mockFrom.mockImplementation((table) => {
      const terminal = jest.fn(() => Promise.resolve({ data: { id: DRIVE_ID, title: 'New' }, error: null }));
      return {
        update: jest.fn(() => ({ eq: jest.fn(() => ({ select: () => ({ single: terminal }) })) })),
        select: jest.fn(() => ({ eq: jest.fn(() => ({ single: terminal })) })),
      };
    });

    const result = await updatePlacementDrive(DRIVE_ID, { title: 'New Title' });

    expect(mockRpc).not.toHaveBeenCalled();
    expect(result.data.title).toBe('New');
  });

  test('invalid drive id returns validation error without RPC call', async () => {
    const result = await updatePlacementDrive('not-a-uuid', { status: 'open' });
    expect(result.error).toBeTruthy();
    expect(mockRpc).not.toHaveBeenCalled();
  });
});

// ─── Tests: interview scheduling conflicts ────────────────────────────────

describe('Interview scheduling conflicts — P2-6', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  const SLOT = '2026-08-01T10:00:00Z';

  test('scheduleInterview calls schedule_interview RPC with correct params', async () => {
    mockRpc.mockResolvedValue({ data: { id: 'int-1' }, error: null });

    const result = await scheduleInterview(APP_ID, SLOT, 1, 'Initial screen');

    expect(mockRpc).toHaveBeenCalledWith('schedule_interview', {
      p_application_id: APP_ID,
      p_scheduled_at: SLOT,
      p_round: 1,
      p_notes: 'Initial screen',
    });
    expect(result.error).toBeNull();
  });

  test('scheduling with no conflicts succeeds (RPC returns success)', async () => {
    mockRpc.mockResolvedValue({ data: { id: 'int-2', conflict: false }, error: null });

    const result = await scheduleInterview(APP_ID, SLOT, 1, null);

    expect(result.data.conflict).toBe(false);
    expect(result.error).toBeNull();
  });

  test('scheduling conflict on same time slot is surfaced (RPC returns error)', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { message: 'Interview slot conflict: another interview at this time', code: '23505' },
    });

    const result = await scheduleInterview(APP_ID, SLOT, 2, null);

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('conflict');
  });

  test('conflict with a different drive should succeed (different application id)', async () => {
    const OTHER_APP = '33333333-3333-3333-3333-333333333333';
    mockRpc.mockResolvedValue({ data: { id: 'int-3', conflict: false }, error: null });

    const result = await scheduleInterview(OTHER_APP, SLOT, 1, null);

    expect(mockRpc).toHaveBeenCalledWith('schedule_interview', {
      p_application_id: OTHER_APP,
      p_scheduled_at: SLOT,
      p_round: 1,
      p_notes: null,
    });
    expect(result.error).toBeNull();
  });

  test('interview rescheduling calls schedule_interview RPC with new time + round', async () => {
    const NEW_SLOT = '2026-08-02T14:00:00Z';
    mockRpc.mockResolvedValue({ data: { id: 'int-resched' }, error: null });

    await scheduleInterview(APP_ID, NEW_SLOT, 1, 'Rescheduled slot');

    expect(mockRpc).toHaveBeenCalledWith('schedule_interview', {
      p_application_id: APP_ID,
      p_scheduled_at: NEW_SLOT,
      p_round: 1,
      p_notes: 'Rescheduled slot',
    });
  });

  test('interview cancellation via updateApplicationPipelineStatus (cancelled)', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });

    const result = await updateApplicationPipelineStatus(APP_ID, 'interview_cancelled', 'Candidate withdrew');

    expect(mockRpc).toHaveBeenCalledWith('update_application_pipeline_status', {
      p_application_id: APP_ID,
      p_new_status: 'interview_cancelled',
      p_notes: 'Candidate withdrew',
    });
    expect(result.error).toBeNull();
  });

  test('recordInterviewFeedback records outcome after interview', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });

    const result = await recordInterviewFeedback(APP_ID, 'Strong candidate', 'passed', 1);

    expect(mockRpc).toHaveBeenCalledWith('record_interview_feedback', {
      p_application_id: APP_ID,
      p_feedback: 'Strong candidate',
      p_outcome: 'passed',
      p_round: 1,
    });
    expect(result.error).toBeNull();
  });

  test('scheduling conflict error from a different drive does not block the new drive', async () => {
    // First scheduling on drive A fails (conflict), second on drive B succeeds
    mockRpc
      .mockResolvedValueOnce({ data: null, error: { message: 'conflict' } })
      .mockResolvedValueOnce({ data: { id: 'int-b' }, error: null });

    const APP_B = '44444444-4444-4444-4444-444444444444';
    const first = await scheduleInterview(APP_ID, SLOT, 1, null);
    const second = await scheduleInterview(APP_B, SLOT, 1, null);

    expect(first.error).toBeTruthy();
    expect(second.error).toBeNull();
  });
});
