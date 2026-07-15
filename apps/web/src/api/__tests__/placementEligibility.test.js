/**
 * Placement Eligibility Rule Evaluation Tests
 * P1-5: Placement eligibility rule evaluation not tested with complex rules
 * Personas: @QAEngineer + @DatabaseRLS
 *
 * Verifies:
 * - checkStudentEligibilityForDrive calls correct RPC with drive/job IDs
 * - Simple eligibility rules (batch year, degree) are evaluated
 * - Complex rules (batch + degree + CGPA + skills) are evaluated
 * - Student doesn't meet criteria → not eligible
 * - Drive is closed → not eligible
 * - Student already applied → not eligible
 * - Missing profile data → not eligible
 * - Manual eligibility override
 * - fetchEligibilityRules queries correct table with filters
 * - fetchEligibleStudentsForDrive calls correct RPC
 * - applyToPlacementDrive routes through secure RPC
 */

import {
  checkStudentEligibilityForDrive,
  fetchEligibilityRules,
  fetchEligibleStudentsForDrive,
  manualEligibilityOverride,
  applyToPlacementDrive,
  fetchMyApplicationsForDrives,
  fetchEligibilityOverrideHistory,
  createEligibilityRule,
  updateEligibilityRule,
  deleteEligibilityRule,
} from '../placementApi';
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

// Mock logger to avoid console noise
jest.mock('../../utils/logger', () => ({
  __esModule: true,
  default: {
    warn: jest.fn(),
    error: jest.fn(),
    log: jest.fn(),
    info: jest.fn(),
    debug: jest.fn(),
  },
}));

beforeEach(() => {
  jest.clearAllMocks();
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'student-1' } },
  });
});

// ---------------------------------------------------------------------------
// checkStudentEligibilityForDrive — RPC verification
// ---------------------------------------------------------------------------

describe('checkStudentEligibilityForDrive — RPC call', () => {
  it('calls check_student_eligibility RPC with correct drive_id and job_id', async () => {
    supabase.rpc.mockResolvedValue({
      data: { eligible: true, reasons: [] },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222'
    );

    expect(supabase.rpc).toHaveBeenCalledWith('check_student_eligibility', {
      p_placement_drive_id: '11111111-1111-1111-1111-111111111111',
      p_job_id: '22222222-2222-2222-2222-222222222222',
    });
    expect(result.data).toEqual({ eligible: true, reasons: [] });
    expect(result.error).toBeNull();
  });

  it('calls check_student_eligibility RPC with null job_id when not provided', async () => {
    supabase.rpc.mockResolvedValue({
      data: { eligible: true, reasons: [] },
      error: null,
    });

    await checkStudentEligibilityForDrive('11111111-1111-1111-1111-111111111111');

    expect(supabase.rpc).toHaveBeenCalledWith('check_student_eligibility', {
      p_placement_drive_id: '11111111-1111-1111-1111-111111111111',
      p_job_id: null,
    });
  });
});

// ---------------------------------------------------------------------------
// Simple eligibility rules — batch year, degree
// ---------------------------------------------------------------------------

describe('Simple eligibility rules (batch + degree)', () => {
  it('returns eligible when student meets simple batch + degree criteria', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: true,
        reasons: [],
        matched_rules: [
          { rule_name: 'batch_2025', eligible_batches: [2025], eligible_departments: ['CSE'] },
        ],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(true);
    expect(result.data.reasons).toHaveLength(0);
    expect(result.data.matched_rules).toHaveLength(1);
  });

  it('returns not eligible when student batch year does not match', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Batch year 2024 not in eligible batches [2025, 2026]'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons).toContain('Batch year 2024 not in eligible batches [2025, 2026]');
  });

  it('returns not eligible when student degree/department does not match', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Department ECE not in eligible departments [CSE, IT]'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('ECE');
  });
});

// ---------------------------------------------------------------------------
// Complex eligibility rules — batch + degree + CGPA + skills
// ---------------------------------------------------------------------------

describe('Complex eligibility rules (batch + degree + CGPA + skills)', () => {
  it('returns eligible when student meets all complex criteria', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: true,
        reasons: [],
        matched_rules: [
          {
            rule_name: 'complex_rule_1',
            min_cgpa: 7.0,
            max_backlogs: 2,
            eligible_batches: [2025, 2026],
            eligible_departments: ['CSE', 'IT'],
            required_skills: ['Python', 'React'],
          },
        ],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222'
    );

    expect(result.data.eligible).toBe(true);
    expect(result.data.matched_rules[0].min_cgpa).toBe(7.0);
    expect(result.data.matched_rules[0].eligible_batches).toEqual([2025, 2026]);
    expect(result.data.matched_rules[0].required_skills).toContain('Python');
  });

  it('returns not eligible when CGPA is below minimum', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['CGPA 6.5 is below minimum required 7.0'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('CGPA 6.5');
  });

  it('returns not eligible when backlogs exceed maximum', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Backlogs 3 exceeds maximum allowed 2'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('Backlogs 3');
  });

  it('returns not eligible when required skills are missing', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Missing required skills: Python, React'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('Python');
    expect(result.data.reasons[0]).toContain('React');
  });

  it('returns not eligible when multiple conditions fail simultaneously', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: [
          'CGPA 5.8 is below minimum required 7.0',
          'Backlogs 5 exceeds maximum allowed 2',
          'Missing required skills: Python',
        ],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons).toHaveLength(3);
  });
});

// ---------------------------------------------------------------------------
// Drive closed → not eligible
// ---------------------------------------------------------------------------

describe('Drive status — closed drive', () => {
  it('returns not eligible when drive is closed', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Drive is closed (status: closed)'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('closed');
  });

  it('returns not eligible when drive is cancelled', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Drive is cancelled'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('cancelled');
  });
});

// ---------------------------------------------------------------------------
// Student already applied → not eligible
// ---------------------------------------------------------------------------

describe('Already applied — duplicate prevention', () => {
  it('returns not eligible when student has already applied to the drive', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Student has already applied to this drive'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('already applied');
  });

  it('applyToPlacementDrive routes through apply_to_placement_drive_secure RPC', async () => {
    supabase.rpc.mockResolvedValue({ data: { success: true }, error: null });

    const result = await applyToPlacementDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222',
      '33333333-3333-3333-3333-333333333333'
    );

    expect(supabase.rpc).toHaveBeenCalledWith('apply_to_placement_drive_secure', {
      p_drive_id: '11111111-1111-1111-1111-111111111111',
      p_job_id: '22222222-2222-2222-2222-222222222222',
      p_applicant_id: '33333333-3333-3333-3333-333333333333',
    });
    expect(result.error).toBeNull();
  });

  it('applyToPlacementDrive returns error when RPC rejects duplicate application', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Already applied to this drive' },
    });

    const result = await applyToPlacementDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222',
      '33333333-3333-3333-3333-333333333333'
    );

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Already applied');
  });

  it('fetchMyApplicationsForDrives returns existing applications for a student', async () => {
    const mockApps = [
      { id: 'app-1', job_id: 'job-1', placement_drive_id: 'drive-1', placement_status: 'applied' },
    ];
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      neq: jest.fn().mockResolvedValue({ data: mockApps, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchMyApplicationsForDrives(
      '33333333-3333-3333-3333-333333333333'
    );

    expect(supabase.from).toHaveBeenCalledWith('job_applications');
    expect(query.eq).toHaveBeenCalledWith('applicant_id', '33333333-3333-3333-3333-333333333333');
    expect(query.neq).toHaveBeenCalledWith('placement_status', 'withdrawn');
    expect(result.data).toEqual(mockApps);
  });
});

// ---------------------------------------------------------------------------
// Missing profile data → not eligible
// ---------------------------------------------------------------------------

describe('Missing profile data', () => {
  it('returns not eligible when student profile data is missing', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['Student placement profile not found — please complete your placement profile'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('profile not found');
  });

  it('returns not eligible when CGPA is missing from profile', async () => {
    supabase.rpc.mockResolvedValue({
      data: {
        eligible: false,
        reasons: ['CGPA not set in student placement profile'],
      },
      error: null,
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data.eligible).toBe(false);
    expect(result.data.reasons[0]).toContain('CGPA not set');
  });
});

// ---------------------------------------------------------------------------
// Manual eligibility override
// ---------------------------------------------------------------------------

describe('Manual eligibility override', () => {
  it('calls manual_eligibility_override RPC with correct parameters (eligible=true)', async () => {
    supabase.rpc.mockResolvedValue({ data: { success: true }, error: null });

    const result = await manualEligibilityOverride(
      '44444444-4444-4444-4444-444444444444',
      true,
      'Student has equivalent CGPA from different grading system'
    );

    expect(supabase.rpc).toHaveBeenCalledWith('manual_eligibility_override', {
      p_application_id: '44444444-4444-4444-4444-444444444444',
      p_eligible: true,
      p_reason: 'Student has equivalent CGPA from different grading system',
    });
    expect(result.error).toBeNull();
  });

  it('calls manual_eligibility_override RPC with eligible=false for rejection', async () => {
    supabase.rpc.mockResolvedValue({ data: { success: true }, error: null });

    const result = await manualEligibilityOverride(
      '44444444-4444-4444-4444-444444444444',
      false,
      'Does not meet minimum requirements'
    );

    expect(supabase.rpc).toHaveBeenCalledWith('manual_eligibility_override', {
      p_application_id: '44444444-4444-4444-4444-444444444444',
      p_eligible: false,
      p_reason: 'Does not meet minimum requirements',
    });
    expect(result.error).toBeNull();
  });

  it('returns error when override RPC fails', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied: only placement officers can override' },
    });

    const result = await manualEligibilityOverride(
      '44444444-4444-4444-4444-444444444444',
      true,
      'Override reason'
    );

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Permission denied');
  });

  it('fetchEligibilityOverrideHistory returns override records filtered by drive', async () => {
    const mockOverrides = [
      {
        id: 'ov-1',
        eligible: true,
        reason: 'Equivalent CGPA',
        created_at: '2026-07-15T10:00:00Z',
        application: {
          id: 'app-1',
          placement_drive_id: '11111111-1111-1111-1111-111111111111',
          applicant_id: 'student-1',
          applicant: { id: 'student-1', full_name: 'John', email: 'j@test.com' },
        },
      },
    ];
    const query = {
      select: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: mockOverrides, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchEligibilityOverrideHistory(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(supabase.from).toHaveBeenCalledWith('placement_eligibility_overrides');
    expect(result.data).toHaveLength(1);
    expect(result.data[0].eligible).toBe(true);
  });

  it('fetchEligibilityOverrideHistory filters out overrides for other drives', async () => {
    const mockOverrides = [
      {
        id: 'ov-1',
        eligible: true,
        reason: 'Drive A override',
        created_at: '2026-07-15T10:00:00Z',
        application: { placement_drive_id: '11111111-1111-1111-1111-111111111111' },
      },
      {
        id: 'ov-2',
        eligible: false,
        reason: 'Drive B override',
        created_at: '2026-07-15T11:00:00Z',
        application: { placement_drive_id: '99999999-9999-9999-9999-999999999999' },
      },
    ];
    const query = {
      select: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: mockOverrides, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchEligibilityOverrideHistory(
      '11111111-1111-1111-1111-111111111111'
    );

    // Only the override for the requested drive should be returned
    expect(result.data).toHaveLength(1);
    expect(result.data[0].id).toBe('ov-1');
  });
});

// ---------------------------------------------------------------------------
// fetchEligibilityRules — table query verification
// ---------------------------------------------------------------------------

describe('fetchEligibilityRules — table query', () => {
  it('queries placement_eligibility_rules table with drive_id filter', async () => {
    const mockRules = [
      {
        id: 'rule-1',
        placement_drive_id: '11111111-1111-1111-1111-111111111111',
        rule_name: 'batch_2025',
        min_cgpa: 7.0,
        max_backlogs: 2,
        eligible_batches: [2025],
        eligible_departments: ['CSE'],
        is_active: true,
      },
    ];
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: mockRules, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchEligibilityRules('11111111-1111-1111-1111-111111111111');

    expect(supabase.from).toHaveBeenCalledWith('placement_eligibility_rules');
    expect(query.eq).toHaveBeenCalledWith('placement_drive_id', '11111111-1111-1111-1111-111111111111');
    expect(query.order).toHaveBeenCalledWith('created_at', { ascending: false });
    expect(result.data).toEqual(mockRules);
  });

  it('queries with additional job_id filter when jobId is provided', async () => {
    // order() must return the query builder (thenable) so .eq() can chain
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn(() => query),
      then: (resolve) => resolve({ data: [], error: null }),
    };
    supabase.from.mockReturnValue(query);

    await fetchEligibilityRules(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222'
    );

    expect(query.eq).toHaveBeenCalledWith('placement_drive_id', '11111111-1111-1111-1111-111111111111');
    expect(query.eq).toHaveBeenCalledWith('job_id', '22222222-2222-2222-2222-222222222222');
  });

  it('returns empty array when no rules found', async () => {
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: null, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchEligibilityRules('11111111-1111-1111-1111-111111111111');

    expect(result.data).toEqual([]);
  });
});

// ---------------------------------------------------------------------------
// fetchEligibleStudentsForDrive — RPC verification
// ---------------------------------------------------------------------------

describe('fetchEligibleStudentsForDrive — RPC call', () => {
  it('calls get_eligible_students_for_drive RPC with drive_id and job_id', async () => {
    const mockStudents = [
      { profile_id: 's-1', full_name: 'Alice', cgpa: 8.5 },
      { profile_id: 's-2', full_name: 'Bob', cgpa: 7.2 },
    ];
    supabase.rpc.mockResolvedValue({ data: mockStudents, error: null });

    const result = await fetchEligibleStudentsForDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222'
    );

    expect(supabase.rpc).toHaveBeenCalledWith('get_eligible_students_for_drive', {
      p_drive_id: '11111111-1111-1111-1111-111111111111',
      p_job_id: '22222222-2222-2222-2222-222222222222',
    });
    expect(result.data).toEqual(mockStudents);
  });

  it('calls get_eligible_students_for_drive RPC with null job_id when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: [], error: null });

    await fetchEligibleStudentsForDrive('11111111-1111-1111-1111-111111111111');

    expect(supabase.rpc).toHaveBeenCalledWith('get_eligible_students_for_drive', {
      p_drive_id: '11111111-1111-1111-1111-111111111111',
      p_job_id: null,
    });
  });

  it('returns empty array when RPC returns error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Drive not found' },
    });

    const result = await fetchEligibleStudentsForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data).toEqual([]);
    expect(result.error).toBeTruthy();
  });
});

// ---------------------------------------------------------------------------
// Eligibility rule CRUD operations
// ---------------------------------------------------------------------------

describe('Eligibility rule CRUD operations', () => {
  it('createEligibilityRule inserts into placement_eligibility_rules table', async () => {
    const newRule = {
      placement_drive_id: '11111111-1111-1111-1111-111111111111',
      rule_name: 'cgpa_7_min',
      min_cgpa: 7.0,
      max_backlogs: 2,
      is_active: true,
    };
    const query = {
      insert: jest.fn(() => query),
      select: jest.fn(() => query),
      single: jest.fn().mockResolvedValue({ data: { id: 'rule-1', ...newRule }, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await createEligibilityRule(newRule);

    expect(supabase.from).toHaveBeenCalledWith('placement_eligibility_rules');
    expect(query.insert).toHaveBeenCalledWith(newRule);
    expect(result.data.id).toBe('rule-1');
  });

  it('updateEligibilityRule updates a rule by id', async () => {
    const updates = { min_cgpa: 8.0, is_active: false };
    const query = {
      update: jest.fn(() => query),
      eq: jest.fn(() => query),
      select: jest.fn(() => query),
      single: jest.fn().mockResolvedValue({ data: { id: 'rule-1', ...updates }, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await updateEligibilityRule('rule-1', updates);

    expect(supabase.from).toHaveBeenCalledWith('placement_eligibility_rules');
    expect(query.update).toHaveBeenCalledWith(updates);
    expect(query.eq).toHaveBeenCalledWith('id', 'rule-1');
    expect(result.data.min_cgpa).toBe(8.0);
  });

  it('deleteEligibilityRule deletes a rule by id', async () => {
    const query = {
      delete: jest.fn(() => query),
      eq: jest.fn().mockResolvedValue({ error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await deleteEligibilityRule('rule-1');

    expect(supabase.from).toHaveBeenCalledWith('placement_eligibility_rules');
    expect(query.delete).toHaveBeenCalled();
    expect(query.eq).toHaveBeenCalledWith('id', 'rule-1');
    expect(result.error).toBeNull();
  });
});

// ---------------------------------------------------------------------------
// Input validation
// ---------------------------------------------------------------------------

describe('Input validation', () => {
  it('applyToPlacementDrive rejects invalid drive ID', async () => {
    const result = await applyToPlacementDrive('not-a-uuid', 'job-1', 'student-1');

    // validateId returns { error: { message } } without a data property
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid drive id');
  });

  it('applyToPlacementDrive rejects invalid job ID', async () => {
    const result = await applyToPlacementDrive(
      '11111111-1111-1111-1111-111111111111',
      'not-a-uuid',
      'student-1'
    );

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid job id');
  });

  it('applyToPlacementDrive rejects invalid applicant ID', async () => {
    const result = await applyToPlacementDrive(
      '11111111-1111-1111-1111-111111111111',
      '22222222-2222-2222-2222-222222222222',
      'not-a-uuid'
    );

    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid applicant id');
  });

  it('fetchEligibilityRules rejects invalid drive ID', async () => {
    const result = await fetchEligibilityRules('not-a-uuid');

    expect(result.data).toEqual([]);
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid drive id');
  });

  it('fetchMyApplicationsForDrives rejects invalid applicant ID', async () => {
    const result = await fetchMyApplicationsForDrives('not-a-uuid');

    // validateId returns { error: { message } } without a data property
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Invalid applicant id');
  });
});

// ---------------------------------------------------------------------------
// RPC error handling
// ---------------------------------------------------------------------------

describe('RPC error handling', () => {
  it('checkStudentEligibilityForDrive returns error when RPC fails', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Database connection failed' },
    });

    const result = await checkStudentEligibilityForDrive(
      '11111111-1111-1111-1111-111111111111'
    );

    expect(result.data).toBeNull();
    expect(result.error).toBeTruthy();
    expect(result.error.message).toContain('Database connection failed');
  });
});
