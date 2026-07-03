/**
 * @fileoverview Unit tests for profile field allowlist filtering
 * Covers: filterUserEditableProfileFields, isAdminOnlyProfileField
 * Personas: @SecurityAudit + @QAEngineer
 */

import { filterUserEditableProfileFields, isAdminOnlyProfileField, ADMIN_ONLY_PROFILE_FIELDS } from '../profileFields';

describe('profileFields', () => {
  test('filterUserEditableProfileFields keeps safe user-editable fields', () => {
    const patch = {
      first_name: 'Alice',
      last_name: 'Smith',
      phone: '+1234567890',
      about: 'Hello',
      updated_at: new Date().toISOString(),
    };
    const result = filterUserEditableProfileFields(patch);
    expect(result).toEqual(patch);
  });

  test('filterUserEditableProfileFields strips undefined values', () => {
    const patch = {
      first_name: 'Alice',
      phone: undefined,
    };
    const result = filterUserEditableProfileFields(patch);
    expect(result).toEqual({ first_name: 'Alice' });
  });

  test('filterUserEditableProfileFields strips privileged admin-only fields', () => {
    const patch = {
      first_name: 'Alice',
      role: 'admin',
      is_admin: true,
      plan: 'enterprise',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      is_deleted: false,
      alumni_verification_status: 'approved',
      id: 'some-id',
      created_at: '2026-01-01T00:00:00Z',
    };
    const result = filterUserEditableProfileFields(patch);
    expect(result).toEqual({ first_name: 'Alice' });
  });

  test('filterUserEditableProfileFields preserves updated_at', () => {
    const now = new Date().toISOString();
    const result = filterUserEditableProfileFields({ updated_at: now });
    expect(result).toEqual({ updated_at: now });
  });

  test('isAdminOnlyProfileField returns true for privileged fields', () => {
    expect(isAdminOnlyProfileField('role')).toBe(true);
    expect(isAdminOnlyProfileField('is_admin')).toBe(true);
    expect(isAdminOnlyProfileField('plan')).toBe(true);
    expect(isAdminOnlyProfileField('approval_status')).toBe(true);
    expect(isAdminOnlyProfileField('alumni_verification_status')).toBe(true);
  });

  test('isAdminOnlyProfileField returns false for user-editable fields', () => {
    expect(isAdminOnlyProfileField('first_name')).toBe(false);
    expect(isAdminOnlyProfileField('last_name')).toBe(false);
    expect(isAdminOnlyProfileField('about')).toBe(false);
    expect(isAdminOnlyProfileField('updated_at')).toBe(false);
  });

  test('ADMIN_ONLY_PROFILE_FIELDS is exported and non-empty', () => {
    expect(ADMIN_ONLY_PROFILE_FIELDS).toContain('role');
    expect(ADMIN_ONLY_PROFILE_FIELDS).toContain('is_admin');
    expect(ADMIN_ONLY_PROFILE_FIELDS).toContain('plan');
  });
});
