/**
 * @fileoverview Unit tests for ViewAsRoleContext
 * Covers: preview start/exit, role override, auto-expiry, sessionStorage persistence
 * Personas: @SecurityAudit + @QAEngineer
 */

import React from 'react';
import { render, screen, act, waitFor } from '@testing-library/react';
import { ViewAsRoleProvider, useViewAsRole } from '../ViewAsRoleContext';

const mockUseAuth = jest.fn();

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
  BASE_PERMISSIONS: {
    admin: ['access:all'],
    super_admin: ['access:all', 'manage_settings'],
    alumni: ['access:dashboard', 'view:jobs', 'access:profile_settings'],
    student: ['access:dashboard', 'view:jobs', 'access:profile_settings'],
    employer: ['access:dashboard', 'view:jobs', 'post:jobs'],
    placement_officer: ['access:dashboard', 'manage:placement_drives'],
  },
}));

jest.mock('../../utils/supabase', () => ({
  supabase: { from: jest.fn(() => ({ insert: jest.fn(() => Promise.resolve({ error: null })) })) },
}));

jest.mock('../../utils/logger', () => ({
  log: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

// Test consumer component
const TestConsumer = () => {
  const { previewRole, isPreviewMode, effectiveRole, realRole, startPreview, exitPreview } = useViewAsRole();
  return (
    <div>
      <span data-testid="preview-role">{previewRole || 'none'}</span>
      <span data-testid="is-preview">{String(isPreviewMode)}</span>
      <span data-testid="effective-role">{effectiveRole}</span>
      <span data-testid="real-role">{realRole}</span>
      <button data-testid="start-alumni" onClick={() => startPreview('alumni')}>Start Alumni</button>
      <button data-testid="start-student" onClick={() => startPreview('student')}>Start Student</button>
      <button data-testid="exit" onClick={exitPreview}>Exit</button>
    </div>
  );
};

describe('ViewAsRoleContext', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    sessionStorage.clear();
    mockUseAuth.mockReturnValue({
      getUserRole: () => 'super_admin',
      user: { id: 'test-admin-id' },
    });
  });

  test('defaults to no preview mode', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    expect(screen.getByTestId('preview-role').textContent).toBe('none');
    expect(screen.getByTestId('is-preview').textContent).toBe('false');
    expect(screen.getByTestId('effective-role').textContent).toBe('super_admin');
  });

  test('starts preview with selected role', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-alumni').click();
    });
    expect(screen.getByTestId('preview-role').textContent).toBe('alumni');
    expect(screen.getByTestId('is-preview').textContent).toBe('true');
    expect(screen.getByTestId('effective-role').textContent).toBe('alumni');
    expect(screen.getByTestId('real-role').textContent).toBe('super_admin');
  });

  test('exits preview and restores real role', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-alumni').click();
    });
    expect(screen.getByTestId('is-preview').textContent).toBe('true');
    act(() => {
      screen.getByTestId('exit').click();
    });
    expect(screen.getByTestId('preview-role').textContent).toBe('none');
    expect(screen.getByTestId('is-preview').textContent).toBe('false');
    expect(screen.getByTestId('effective-role').textContent).toBe('super_admin');
  });

  test('persists preview to sessionStorage', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-student').click();
    });
    const saved = sessionStorage.getItem('FC_VIEW_AS_ROLE');
    expect(saved).toBeTruthy();
    const parsed = JSON.parse(saved);
    expect(parsed.role).toBe('student');
    expect(parsed.expiresAt).toBeGreaterThan(Date.now());
  });

  test('clears sessionStorage on exit', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-student').click();
    });
    expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeTruthy();
    act(() => {
      screen.getByTestId('exit').click();
    });
    expect(sessionStorage.getItem('FC_VIEW_AS_ROLE')).toBeNull();
  });

  test('does not start preview for non-super_admin', () => {
    mockUseAuth.mockReturnValue({
      getUserRole: () => 'admin',
      user: { id: 'test-admin-id' },
    });
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-alumni').click();
    });
    expect(screen.getByTestId('is-preview').textContent).toBe('false');
  });

  test('can switch between roles', () => {
    render(<ViewAsRoleProvider><TestConsumer /></ViewAsRoleProvider>);
    act(() => {
      screen.getByTestId('start-alumni').click();
    });
    expect(screen.getByTestId('effective-role').textContent).toBe('alumni');
    act(() => {
      screen.getByTestId('start-student').click();
    });
    expect(screen.getByTestId('effective-role').textContent).toBe('student');
  });
});
