/**
 * @fileoverview Unit tests for ViewAsRoleSelector
 * Covers: role dropdown, start preview button, preview active state, access control
 * Personas: @QAEngineer + @SecurityAudit
 */

import React from 'react';
import { render, screen, fireEvent, act } from '@testing-library/react';
import ViewAsRoleSelector from '../ViewAsRoleSelector';

const mockUseViewAsRole = jest.fn();
const mockUseAuth = jest.fn();

jest.mock('../../../contexts/ViewAsRoleContext', () => ({
  useViewAsRole: () => mockUseViewAsRole(),
  PREVIEW_ROLES: [
    { key: 'admin', label: 'Admin', description: 'Admin dashboard' },
    { key: 'alumni', label: 'Alumni', description: 'Alumni view' },
    { key: 'student', label: 'Student', description: 'Student view' },
    { key: 'employer', label: 'Employer', description: 'Employer view' },
    { key: 'placement_officer', label: 'Placement Officer', description: 'Placement view' },
    { key: 'mentor', label: 'Mentor', description: 'Mentor view' },
    { key: 'super_admin', label: 'Super Admin', description: 'Super admin view' },
  ],
}));

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => mockUseAuth(),
}));

describe('ViewAsRoleSelector', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockUseAuth.mockReturnValue({ getUserRole: () => 'super_admin' });
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: false,
      previewRole: null,
      startPreview: jest.fn(),
      exitPreview: jest.fn(),
    });
  });

  test('returns null for non-super_admin users', () => {
    mockUseAuth.mockReturnValue({ getUserRole: () => 'admin' });
    const { container } = render(<ViewAsRoleSelector />);
    expect(container.firstChild).toBeNull();
  });

  test('renders selector with 7 roles for super_admin', () => {
    render(<ViewAsRoleSelector />);
    expect(screen.getByText('View As Role')).toBeInTheDocument();
    const select = screen.getByDisplayValue('Select a role to preview...');
    expect(select).toBeInTheDocument();
    // 7 roles + placeholder = 8 options
    expect(select.children.length).toBe(8);
  });

  test('Preview button is disabled when no role selected', () => {
    render(<ViewAsRoleSelector />);
    const previewBtn = screen.getByText('Preview');
    expect(previewBtn).toBeDisabled();
  });

  test('calls startPreview when role selected and Preview clicked', () => {
    const startMock = jest.fn();
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: false,
      previewRole: null,
      startPreview: startMock,
      exitPreview: jest.fn(),
    });
    render(<ViewAsRoleSelector />);
    const select = screen.getByDisplayValue('Select a role to preview...');
    fireEvent.change(select, { target: { value: 'alumni' } });
    const previewBtn = screen.getByText('Preview');
    expect(previewBtn).not.toBeDisabled();
    fireEvent.click(previewBtn);
    expect(startMock).toHaveBeenCalledWith('alumni');
  });

  test('shows exit preview UI when preview is active', () => {
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: true,
      previewRole: 'student',
      startPreview: jest.fn(),
      exitPreview: jest.fn(),
    });
    render(<ViewAsRoleSelector />);
    expect(screen.getByText(/Preview active/i)).toBeInTheDocument();
    expect(screen.getByText(/viewing as/i)).toBeInTheDocument();
    expect(screen.getByText('Exit Preview')).toBeInTheDocument();
  });

  test('calls exitPreview when Exit Preview clicked', () => {
    const exitMock = jest.fn();
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: true,
      previewRole: 'employer',
      startPreview: jest.fn(),
      exitPreview: exitMock,
    });
    render(<ViewAsRoleSelector />);
    fireEvent.click(screen.getByText('Exit Preview'));
    expect(exitMock).toHaveBeenCalledTimes(1);
  });
});
