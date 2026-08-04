/**
 * RequestMentorshipButton.test.jsx
 *
 * Tests the mentorship request button + modal:
 * - Renders trigger button
 * - Opens modal on click
 * - Modal has role="dialog" and aria-modal="true"
 * - Close button has aria-label="Close"
 * - Focuses first interactive element on open (P1 focus management verification)
 * - Closes on Escape key
 * - Submit button has aria-label
 * - Validates message min length (P1 form validation verification)
 * - Validates message max length
 * - Shows character count
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

// Mock react-hot-toast
jest.mock('react-hot-toast', () => ({
  success: jest.fn(),
  error: jest.fn(),
}));

// Mock AuthContext — implementation set in beforeEach (resetMocks: true)
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: jest.fn(),
}));

// Mock useApproval — implementation set in beforeEach (resetMocks: true)
jest.mock('../../../hooks/useApproval', () => ({
  useApproval: jest.fn(),
}));

// Mock useFeatureFlag — implementation set in beforeEach (resetMocks: true)
jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: jest.fn(),
}));

// Mock useMentorshipMutations — implementation set in beforeEach (resetMocks: true)
jest.mock('../../../hooks/useMentorshipMutations', () => ({
  useCreateMentorshipRequest: jest.fn(),
}));

// Mock emailService
jest.mock('../../../utils/emailService', () => ({
  sendMentorshipNotification: jest.fn(),
}));

// Mock mentorshipApi
jest.mock('../../../api/mentorshipApi', () => ({
  notifyMentorshipRequestCreated: jest.fn(),
}));

// Mock heroicons
jest.mock('@heroicons/react/24/outline', () => ({
  CheckCircleIcon: () => <svg data-testid="check-icon" aria-hidden="true" />,
  ClockIcon: () => <svg data-testid="clock-icon" aria-hidden="true" />,
  UserPlusIcon: () => <svg data-testid="user-plus-icon" aria-hidden="true" />,
  XMarkIcon: () => <svg data-testid="xmark-icon" aria-hidden="true" />,
}));

// Mock lucide-react
jest.mock('lucide-react', () => ({
  Loader2: () => <svg data-testid="loader-icon" aria-hidden="true" />,
}));

// Require mocked modules to set implementations in beforeEach
const { useAuth } = require('../../../contexts/AuthContext');
const { useApproval } = require('../../../hooks/useApproval');
const { useFeatureFlag } = require('../../../hooks/useFeatureFlag');
const { useCreateMentorshipRequest } = require('../../../hooks/useMentorshipMutations');

const mockMutateAsync = jest.fn();

import RequestMentorshipButton from '../RequestMentorshipButton';

describe('RequestMentorshipButton', () => {
  beforeEach(() => {
    // Re-setup mock implementations (resetMocks: true in jest config clears them)
    useAuth.mockReturnValue({
      user: { id: 'mentee-123', email: 'mentee@test.com' },
    });
    useApproval.mockReturnValue({
      loading: false,
      isApprovedMentee: true,
    });
    useFeatureFlag.mockReturnValue(true);
    useCreateMentorshipRequest.mockReturnValue({
      mutateAsync: mockMutateAsync,
      mutate: jest.fn(),
      isLoading: false,
      isError: false,
    });
    mockMutateAsync.mockResolvedValue({ id: 'req-1' });
  });

  test('renders trigger button', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    const button = screen.getByRole('button', { name: /Request mentorship from this mentor/i });
    expect(button).toBeInTheDocument();
    expect(button).not.toBeDisabled();
  });

  test('opens modal on click', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    const trigger = screen.getByRole('button', { name: /Request mentorship from this mentor/i });
    fireEvent.click(trigger);

    expect(screen.getByRole('dialog')).toBeInTheDocument();
    expect(screen.getByText('Request Mentorship')).toBeInTheDocument();
  });

  test('modal has role="dialog" and aria-modal="true"', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    const dialog = screen.getByRole('dialog');
    expect(dialog).toHaveAttribute('aria-modal', 'true');
  });

  test('close button has aria-label="Close"', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    const closeBtn = screen.getByLabelText('Close');
    expect(closeBtn).toBeInTheDocument();
  });

  test('focuses first interactive element on open (P1 focus management verification)', async () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    // The message textarea should be the first interactive element focused on open
    // The component uses setTimeout(0) to focus messageRef
    await waitFor(() => {
      const messageTextarea = screen.getByTestId('mentorship-request-message');
      expect(document.activeElement).toBe(messageTextarea);
    });
  });

  test('closes on Escape key', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    // Open modal
    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));
    expect(screen.getByRole('dialog')).toBeInTheDocument();

    // Press Escape
    const dialog = screen.getByRole('dialog');
    fireEvent.keyDown(dialog, { key: 'Escape' });

    // Modal should be closed — dialog no longer in document
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  test('submit button has aria-label', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    const submitBtn = screen.getByTestId('mentorship-request-submit');
    expect(submitBtn).toHaveAttribute('aria-label', 'Send mentorship request');
  });

  test('validates message min length (P1 form validation verification)', async () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    // Leave message empty and try to submit
    const submitBtn = screen.getByTestId('mentorship-request-submit');
    // Submit button should be disabled when message is empty
    expect(submitBtn).toBeDisabled();

    // Enter only whitespace — should still be disabled
    const messageTextarea = screen.getByTestId('mentorship-request-message');
    fireEvent.change(messageTextarea, { target: { value: '   ' } });
    expect(submitBtn).toBeDisabled();

    // Enter a valid message — button should be enabled
    fireEvent.change(messageTextarea, { target: { value: 'I would like mentorship guidance.' } });
    expect(submitBtn).not.toBeDisabled();
  });

  test('validates message max length', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    const messageTextarea = screen.getByTestId('mentorship-request-message');
    expect(messageTextarea).toHaveAttribute('maxLength', '1000');

    // The maxLength attribute enforces the cap at the DOM level in real browsers.
    // jsdom does not enforce maxLength on fireEvent.change, so we verify the
    // attribute is set correctly (the browser will enforce it for user input).
    expect(messageTextarea.getAttribute('maxLength')).toBe('1000');
  });

  test('shows character count', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    // Initial character count should be 0/1000
    // The count text is split across multiple text nodes, so use textContent
    const countEl = document.getElementById('mentorship-message-count');
    expect(countEl).not.toBeNull();
    expect(countEl.textContent.replace(/\s+/g, '')).toBe('0/1000');

    // Type some text and verify count updates
    const messageTextarea = screen.getByTestId('mentorship-request-message');
    fireEvent.change(messageTextarea, { target: { value: 'Hello mentor!' } });

    // "Hello mentor!" is 13 characters
    expect(countEl.textContent.replace(/\s+/g, '')).toBe('13/1000');
  });

  test('closes modal when Cancel button is clicked', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));
    expect(screen.getByRole('dialog')).toBeInTheDocument();

    fireEvent.click(screen.getByText('Cancel'));

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  test('closes modal when close (X) button is clicked', () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));
    expect(screen.getByRole('dialog')).toBeInTheDocument();

    fireEvent.click(screen.getByLabelText('Close'));

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  test('submits mentorship request with message and goals', async () => {
    render(<RequestMentorshipButton mentorId="mentor-456" />);

    fireEvent.click(screen.getByRole('button', { name: /Request mentorship from this mentor/i }));

    const messageTextarea = screen.getByTestId('mentorship-request-message');
    const goalsTextarea = screen.getByTestId('mentorship-request-goals');
    fireEvent.change(messageTextarea, { target: { value: 'I need career guidance.' } });
    fireEvent.change(goalsTextarea, { target: { value: 'Interview prep' } });

    const submitBtn = screen.getByTestId('mentorship-request-submit');
    fireEvent.click(submitBtn);

    await waitFor(() => {
      expect(mockMutateAsync).toHaveBeenCalledWith({
        mentorId: 'mentor-456',
        message: 'I need career guidance.',
        goals: 'Interview prep',
      });
    });
  });
});
