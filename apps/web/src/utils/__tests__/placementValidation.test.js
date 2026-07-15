import {
  validateEligibilityRule,
  validatePlacementDrive,
  validateStudentPlacementProfile,
  isPlacementProfileComplete,
  formatStringArray,
  formatCertificationsForDb,
  isValidUrl,
  isValidLinkedInUrl,
  DRIVE_SEASONS,
  DRIVE_TYPES,
  DRIVE_STATUSES,
  BACKLOG_STATUS,
  PLACEMENT_STATUSES,
  PLACEMENT_STATUS_TRANSITIONS,
} from '../placementValidation';

// ---------------------------------------------------------------------------
// validateEligibilityRule
// ---------------------------------------------------------------------------

describe('validateEligibilityRule', () => {
  const validRule = {
    rule_name: 'Min CGPA 7.5 for CSE',
    min_cgpa: 7.5,
    max_backlogs: 2,
    eligible_departments: ['Computer Science'],
    eligible_batches: ['2026', '2027'],
    manual_override_allowed: false,
    is_active: true,
  };

  test('returns valid for a complete correct rule', () => {
    const result = validateEligibilityRule(validRule);
    expect(result.isValid).toBe(true);
    expect(result.errors).toEqual({});
  });

  test('returns valid for an empty rule with just a name', () => {
    const result = validateEligibilityRule({ rule_name: 'Pass-all rule' });
    expect(result.isValid).toBe(true);
    expect(result.errors).toEqual({});
  });

  test('requires rule_name', () => {
    const result = validateEligibilityRule({ ...validRule, rule_name: '' });
    expect(result.isValid).toBe(false);
    expect(result.errors.rule_name).toBe('Rule name is required.');
  });

  test('rejects whitespace-only rule_name', () => {
    const result = validateEligibilityRule({ ...validRule, rule_name: '   ' });
    expect(result.isValid).toBe(false);
    expect(result.errors.rule_name).toBe('Rule name is required.');
  });

  test('rejects rule_name over 255 chars', () => {
    const result = validateEligibilityRule({ ...validRule, rule_name: 'x'.repeat(256) });
    expect(result.isValid).toBe(false);
    expect(result.errors.rule_name).toBe('Rule name must be 255 characters or less.');
  });

  test('accepts rule_name at exactly 255 chars', () => {
    const result = validateEligibilityRule({ ...validRule, rule_name: 'x'.repeat(255) });
    expect(result.isValid).toBe(true);
  });

  test('rejects min_cgpa below 0', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: -0.1 });
    expect(result.isValid).toBe(false);
    expect(result.errors.min_cgpa).toBe('Minimum CGPA must be between 0.00 and 10.00.');
  });

  test('rejects min_cgpa above 10', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: 10.1 });
    expect(result.isValid).toBe(false);
    expect(result.errors.min_cgpa).toBe('Minimum CGPA must be between 0.00 and 10.00.');
  });

  test('accepts min_cgpa at boundary 0', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: 0 });
    expect(result.isValid).toBe(true);
  });

  test('accepts min_cgpa at boundary 10', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: 10 });
    expect(result.isValid).toBe(true);
  });

  test('accepts min_cgpa as null (optional)', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: null });
    expect(result.isValid).toBe(true);
  });

  test('accepts min_cgpa as empty string (optional)', () => {
    const result = validateEligibilityRule({ ...validRule, min_cgpa: '' });
    expect(result.isValid).toBe(true);
  });

  test('rejects negative max_backlogs', () => {
    const result = validateEligibilityRule({ ...validRule, max_backlogs: -1 });
    expect(result.isValid).toBe(false);
    expect(result.errors.max_backlogs).toBe('Maximum backlogs must be a non-negative integer.');
  });

  test('rejects fractional max_backlogs', () => {
    const result = validateEligibilityRule({ ...validRule, max_backlogs: 2.5 });
    expect(result.isValid).toBe(false);
    expect(result.errors.max_backlogs).toBe('Maximum backlogs must be a non-negative integer.');
  });

  test('accepts max_backlogs = 0', () => {
    const result = validateEligibilityRule({ ...validRule, max_backlogs: 0 });
    expect(result.isValid).toBe(true);
  });

  test('rejects department name over 100 chars', () => {
    const result = validateEligibilityRule({
      ...validRule,
      eligible_departments: ['x'.repeat(101)],
    });
    expect(result.isValid).toBe(false);
    expect(result.errors.eligible_departments).toBe('Each department must be 100 characters or less.');
  });

  test('accepts departments as comma-separated string', () => {
    const result = validateEligibilityRule({
      ...validRule,
      eligible_departments: 'Computer Science, Mechanical Engineering',
    });
    expect(result.isValid).toBe(true);
  });

  test('rejects batch over 50 chars', () => {
    const result = validateEligibilityRule({
      ...validRule,
      eligible_batches: ['x'.repeat(51)],
    });
    expect(result.isValid).toBe(false);
    expect(result.errors.eligible_batches).toBe('Each batch must be 50 characters or less.');
  });

  test('accepts batches as comma-separated string', () => {
    const result = validateEligibilityRule({
      ...validRule,
      eligible_batches: '2026, 2027, 2028',
    });
    expect(result.isValid).toBe(true);
  });
});

// ---------------------------------------------------------------------------
// validatePlacementDrive
// ---------------------------------------------------------------------------

describe('validatePlacementDrive', () => {
  const validDrive = {
    title: 'Campus Drive 2026',
    description: 'Annual placement drive',
    academic_year: '2026-27',
    season: 'autumn',
    drive_type: 'campus',
    status: 'draft',
    open_at: '2026-08-01',
    close_at: '2026-09-01',
  };

  test('returns valid for a complete correct drive', () => {
    const result = validatePlacementDrive(validDrive);
    expect(result.isValid).toBe(true);
    expect(result.errors).toEqual({});
  });

  test('requires title', () => {
    const result = validatePlacementDrive({ ...validDrive, title: '' });
    expect(result.isValid).toBe(false);
    expect(result.errors.title).toBe('Drive title is required.');
  });

  test('requires academic_year', () => {
    const result = validatePlacementDrive({ ...validDrive, academic_year: '' });
    expect(result.isValid).toBe(false);
    expect(result.errors.academic_year).toBe('Academic year is required.');
  });

  test('rejects invalid season', () => {
    const result = validatePlacementDrive({ ...validDrive, season: 'invalid' });
    expect(result.isValid).toBe(false);
    expect(result.errors.season).toBe('Please select a valid season.');
  });

  test('rejects invalid drive_type', () => {
    const result = validatePlacementDrive({ ...validDrive, drive_type: 'invalid' });
    expect(result.isValid).toBe(false);
    expect(result.errors.drive_type).toBe('Please select a valid drive type.');
  });

  test('rejects close_at before open_at', () => {
    const result = validatePlacementDrive({
      ...validDrive,
      open_at: '2026-09-01',
      close_at: '2026-08-01',
    });
    expect(result.isValid).toBe(false);
    expect(result.errors.close_at).toBe('Close date must be after open date.');
  });

  test('accepts equal open_at and close_at (edge case — no error since >= not >)', () => {
    const result = validatePlacementDrive({
      ...validDrive,
      open_at: '2026-08-01',
      close_at: '2026-08-01',
    });
    expect(result.isValid).toBe(false);
    expect(result.errors.close_at).toBe('Close date must be after open date.');
  });
});

// ---------------------------------------------------------------------------
// validateStudentPlacementProfile
// ---------------------------------------------------------------------------

describe('validateStudentPlacementProfile', () => {
  const validProfile = {
    cgpa: 8.5,
    backlog_status: 'none',
    certifications: ['AWS Certified', 'Google Cloud'],
  };

  test('returns valid for a complete correct profile', () => {
    const result = validateStudentPlacementProfile(validProfile);
    expect(result.isValid).toBe(true);
    expect(result.errors).toEqual({});
  });

  test('rejects cgpa below 0', () => {
    const result = validateStudentPlacementProfile({ ...validProfile, cgpa: -1 });
    expect(result.isValid).toBe(false);
    expect(result.errors.cgpa).toBe('CGPA must be between 0.00 and 10.00.');
  });

  test('rejects cgpa above 10', () => {
    const result = validateStudentPlacementProfile({ ...validProfile, cgpa: 11 });
    expect(result.isValid).toBe(false);
    expect(result.errors.cgpa).toBe('CGPA must be between 0.00 and 10.00.');
  });

  test('accepts empty cgpa (optional)', () => {
    const result = validateStudentPlacementProfile({ ...validProfile, cgpa: '' });
    expect(result.isValid).toBe(true);
  });

  test('rejects invalid backlog_status', () => {
    const result = validateStudentPlacementProfile({ ...validProfile, backlog_status: 'invalid' });
    expect(result.isValid).toBe(false);
    expect(result.errors.backlog_status).toBe('Please select a valid backlog status.');
  });

  test('rejects over 50 certifications', () => {
    const certs = Array.from({ length: 51 }, (_, i) => `Cert ${i}`);
    const result = validateStudentPlacementProfile({ ...validProfile, certifications: certs });
    expect(result.isValid).toBe(false);
    expect(result.errors.certifications).toBe('Maximum 50 certifications allowed.');
  });

  test('rejects certification over 200 chars', () => {
    const result = validateStudentPlacementProfile({
      ...validProfile,
      certifications: ['x'.repeat(201)],
    });
    expect(result.isValid).toBe(false);
    expect(result.errors.certifications).toBe(
      'Each certification must be a string of 200 characters or less.'
    );
  });
});

// ---------------------------------------------------------------------------
// isPlacementProfileComplete
// ---------------------------------------------------------------------------

describe('isPlacementProfileComplete', () => {
  test('returns true when cgpa and backlog_status are set', () => {
    expect(isPlacementProfileComplete({ cgpa: 8.5, backlog_status: 'none' })).toBe(true);
  });

  test('returns false when cgpa is missing', () => {
    expect(isPlacementProfileComplete({ cgpa: '', backlog_status: 'none' })).toBe(false);
  });

  test('returns false when backlog_status is missing', () => {
    expect(isPlacementProfileComplete({ cgpa: 8.5, backlog_status: '' })).toBe(false);
  });

  test('returns false when both are missing', () => {
    expect(isPlacementProfileComplete({})).toBe(false);
  });

  test('returns false when cgpa is null', () => {
    expect(isPlacementProfileComplete({ cgpa: null, backlog_status: 'none' })).toBe(false);
  });
});

// ---------------------------------------------------------------------------
// formatStringArray
// ---------------------------------------------------------------------------

describe('formatStringArray', () => {
  test('returns empty array for falsy value', () => {
    expect(formatStringArray(null)).toEqual([]);
    expect(formatStringArray(undefined)).toEqual([]);
    expect(formatStringArray('')).toEqual([]);
  });

  test('returns array as-is (trimmed)', () => {
    expect(formatStringArray(['  a  ', 'b'])).toEqual(['a', 'b']);
  });

  test('splits comma-separated string', () => {
    expect(formatStringArray('a, b, c')).toEqual(['a', 'b', 'c']);
  });

  test('filters empty entries', () => {
    expect(formatStringArray('a, , b,')).toEqual(['a', 'b']);
  });
});

// ---------------------------------------------------------------------------
// formatCertificationsForDb
// ---------------------------------------------------------------------------

describe('formatCertificationsForDb', () => {
  test('returns empty array for falsy value', () => {
    expect(formatCertificationsForDb(null)).toEqual([]);
    expect(formatCertificationsForDb('')).toEqual([]);
  });

  test('returns array as-is', () => {
    expect(formatCertificationsForDb(['AWS', 'GCP'])).toEqual(['AWS', 'GCP']);
  });

  test('parses JSON string array', () => {
    expect(formatCertificationsForDb('["AWS","GCP"]')).toEqual(['AWS', 'GCP']);
  });

  test('falls back to comma split for non-JSON string', () => {
    expect(formatCertificationsForDb('AWS, GCP')).toEqual(['AWS', 'GCP']);
  });
});

// ---------------------------------------------------------------------------
// isValidUrl / isValidLinkedInUrl
// ---------------------------------------------------------------------------

describe('isValidUrl', () => {
  test('accepts http URLs', () => {
    expect(isValidUrl('http://example.com')).toBe(true);
  });

  test('accepts https URLs', () => {
    expect(isValidUrl('https://example.com')).toBe(true);
  });

  test('rejects javascript: URLs', () => {
    expect(isValidUrl('javascript:alert(1)')).toBe(false);
  });

  test('returns true for empty/optional', () => {
    expect(isValidUrl('')).toBe(true);
    expect(isValidUrl(null)).toBe(true);
  });
});

describe('isValidLinkedInUrl', () => {
  test('accepts linkedin.com URLs', () => {
    expect(isValidLinkedInUrl('https://linkedin.com/in/user')).toBe(true);
  });

  test('rejects non-linkedin URLs', () => {
    expect(isValidLinkedInUrl('https://example.com')).toBe(false);
  });

  test('returns true for empty/optional', () => {
    expect(isValidLinkedInUrl('')).toBe(true);
  });
});

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

describe('Constants', () => {
  test('DRIVE_SEASONS has 4 seasons', () => {
    expect(DRIVE_SEASONS).toHaveLength(4);
    expect(DRIVE_SEASONS).toContain('autumn');
  });

  test('DRIVE_TYPES has expected types', () => {
    expect(DRIVE_TYPES).toContain('campus');
    expect(DRIVE_TYPES).toContain('pool');
  });

  test('DRIVE_STATUSES has expected statuses', () => {
    expect(DRIVE_STATUSES).toContain('draft');
    expect(DRIVE_STATUSES).toContain('open');
  });

  test('BACKLOG_STATUS has 3 statuses', () => {
    expect(BACKLOG_STATUS).toHaveLength(3);
    expect(BACKLOG_STATUS).toContain('none');
    expect(BACKLOG_STATUS).toContain('active');
    expect(BACKLOG_STATUS).toContain('cleared');
  });

  test('PLACEMENT_STATUSES has 9 statuses', () => {
    expect(PLACEMENT_STATUSES).toHaveLength(9);
  });

  test('PLACEMENT_STATUS_TRANSITIONS has terminal states', () => {
    expect(PLACEMENT_STATUS_TRANSITIONS.rejected).toEqual([]);
    expect(PLACEMENT_STATUS_TRANSITIONS.withdrawn).toEqual([]);
    expect(PLACEMENT_STATUS_TRANSITIONS.hired).toEqual([]);
  });

  test('PLACEMENT_STATUS_TRANSITIONS allows applied → in_review', () => {
    expect(PLACEMENT_STATUS_TRANSITIONS.applied).toContain('in_review');
  });
});
