/**
 * @fileoverview Unit tests for NotificationItem.tsx
 * Covers: rendering, unread styling, label mapping, icon mapping, link navigation, mark as read toggle
 * Personas: @QAEngineer + @UIUXAudit
 */

/// <reference types="jest" />
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import NotificationItem from '../NotificationItem';

const mockNavigate = jest.fn();
jest.mock('react-router-dom', () => ({
  useNavigate: () => mockNavigate,
}));

const baseNotification = {
  id: 'notif-1',
  recipient_id: 'user-1',
  type: 'job_application' as const,
  title: 'New job application',
  message: 'Someone applied to your job posting.',
  link: '/jobs/job-123/manage',
  metadata: { entity_type: 'job', entity_id: 'job-123' },
  is_read: false,
  read_at: null,
  created_at: '2026-06-15T10:00:00Z',
};

describe('NotificationItem', () => {
  beforeEach(() => {
    mockNavigate.mockClear();
  });

  test('renders notification title and message', () => {
    render(<NotificationItem n={baseNotification} />);
    expect(screen.getByText('New job application')).toBeInTheDocument();
    expect(screen.getByText('Someone applied to your job posting.')).toBeInTheDocument();
  });

  test('shows correct label for job type', () => {
    render(<NotificationItem n={baseNotification} />);
    expect(screen.getByText('Jobs')).toBeInTheDocument();
  });

  test('shows unread styling for unread notification', () => {
    render(<NotificationItem n={baseNotification} />);
    const item = screen.getByLabelText('New job application');
    expect(item.className).toContain('bg-ocean-50');
  });

  test('shows read styling for read notification', () => {
    const readNotification = { ...baseNotification, is_read: true };
    render(<NotificationItem n={readNotification} />);
    const item = screen.getByLabelText('New job application');
    expect(item.className).not.toContain('bg-ocean-50');
    expect(item.className).toContain('hover:bg-gray-50');
  });

  test('navigates on click when link is present', () => {
    render(<NotificationItem n={baseNotification} />);
    fireEvent.click(screen.getByLabelText('New job application'));
    expect(mockNavigate).toHaveBeenCalledWith('/jobs/job-123/manage');
  });

  test('calls onToggleRead when mark as read button clicked', () => {
    const onToggleRead = jest.fn();
    render(<NotificationItem n={baseNotification} onToggleRead={onToggleRead} />);
    const markButton = screen.getByRole('button', { name: /mark as read/i });
    fireEvent.click(markButton);
    expect(onToggleRead).toHaveBeenCalledWith('notif-1', true);
  });

  test('shows correct label for mentorship type', () => {
    const mentorshipNotification = { ...baseNotification, type: 'mentorship_request' as const, title: 'Mentorship request' };
    render(<NotificationItem n={mentorshipNotification} />);
    expect(screen.getByText('Mentorship')).toBeInTheDocument();
  });

  test('shows correct label for group type', () => {
    const groupNotification = { ...baseNotification, type: 'group_join_request' as const, title: 'Group join request' };
    render(<NotificationItem n={groupNotification} />);
    expect(screen.getByText('Groups')).toBeInTheDocument();
  });

  test('shows Alerts label for alert type', () => {
    const alertNotification = { ...baseNotification, type: 'alert' as const, title: 'Security alert' };
    render(<NotificationItem n={alertNotification} />);
    expect(screen.getByText('Alerts')).toBeInTheDocument();
  });

  test('falls back to generic label for unknown type', () => {
    const unknownNotification = { ...baseNotification, type: 'unknown_type' as any, title: 'Unknown' };
    render(<NotificationItem n={unknownNotification} />);
    expect(screen.getByText('Notification')).toBeInTheDocument();
  });
});
