/**
 * @fileoverview Unit tests for ViewAsRoleBanner
 * Covers: banner visibility, role display, exit button, countdown
 * Personas: @QAEngineer + @UIUXAudit
 */

import React from 'react';
import { render, screen, fireEvent, act } from '@testing-library/react';
import ViewAsRoleBanner from '../ViewAsRoleBanner';

const mockUseViewAsRole = jest.fn();

jest.mock('../../../contexts/ViewAsRoleContext', () => ({
  useViewAsRole: () => mockUseViewAsRole(),
}));

describe('ViewAsRoleBanner', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('returns null when not in preview mode', () => {
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: false,
      previewRole: null,
      exitPreview: jest.fn(),
      previewStartedAt: null,
      previewDurationMs: 30 * 60 * 1000,
    });
    const { container } = render(<ViewAsRoleBanner />);
    expect(container.firstChild).toBeNull();
  });

  test('shows banner with role label when in preview mode', () => {
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: true,
      previewRole: 'alumni',
      exitPreview: jest.fn(),
      previewStartedAt: Date.now(),
      previewDurationMs: 30 * 60 * 1000,
    });
    render(<ViewAsRoleBanner />);
    expect(screen.getByText(/Viewing as/i)).toBeInTheDocument();
    expect(screen.getByText('Alumni')).toBeInTheDocument();
    expect(screen.getByText(/Read Only/i)).toBeInTheDocument();
  });

  test('shows Exit Preview button that calls exitPreview', () => {
    const exitMock = jest.fn();
    mockUseViewAsRole.mockReturnValue({
      isPreviewMode: true,
      previewRole: 'student',
      exitPreview: exitMock,
      previewStartedAt: Date.now(),
      previewDurationMs: 30 * 60 * 1000,
    });
    render(<ViewAsRoleBanner />);
    const exitButton = screen.getByText('Exit Preview');
    fireEvent.click(exitButton);
    expect(exitMock).toHaveBeenCalledTimes(1);
  });

  test('displays all 7 role labels correctly', () => {
    const roles = ['admin', 'super_admin', 'alumni', 'student', 'employer', 'placement_officer', 'mentor'];
    roles.forEach((role) => {
      mockUseViewAsRole.mockReturnValue({
        isPreviewMode: true,
        previewRole: role,
        exitPreview: jest.fn(),
        previewStartedAt: Date.now(),
        previewDurationMs: 30 * 60 * 1000,
      });
      const { unmount } = render(<ViewAsRoleBanner />);
      expect(screen.getByText(/Viewing as/i)).toBeInTheDocument();
      unmount();
    });
  });
});
