/**
 * MentorshipRequestCard unit tests
 * Verifies:
 * 1. message and goals are displayed for sent and received requests
 * 2. reject reason textarea appears and is passed to onReject callback
 * 3. request details are expandable/collapsible
 */

import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import MentorshipRequestCard from '../MentorshipRequestCard';

// Mock hooks before importing component (4 levels up from __tests__ to src/)
jest.mock('../../../../hooks/useOpenMentorshipChat', () => ({
  useOpenMentorshipChat: () => ({ openChat: jest.fn(), loadingId: null }),
}));

jest.mock('../../../../constants/mentorshipCopy', () => ({
  MENTORSHIP_COPY: {
    chips: { statuses: { request: {} } },
    buttons: {
      mentorship: {
        cancelRequest: 'Cancel',
        acceptRequest: 'Accept',
        rejectRequest: 'Decline',
      },
      chat: { openChat: 'Chat', opening: 'Opening...' },
    },
    dialogs: {
      rejectRequest: {
        title: 'Decline this request?',
        confirmLabel: 'Decline',
        cancelLabel: 'Keep',
      },
    },
  },
}));

const mockOtherUser = {
  full_name: 'Jane Mentor',
  current_job_title: 'Engineering Lead',
  company_name: 'Acme Corp',
};

describe('MentorshipRequestCard', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('message and goals display', () => {
    it('renders "View request details" toggle when message or goals are present', () => {
      render(
        <MentorshipRequestCard
          direction="sent"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-1"
          createdAt={new Date().toISOString()}
          message="I want to learn about cloud architecture"
          goals="Get AWS certified within 6 months"
        />
      );

      expect(screen.getByText('View request details')).toBeInTheDocument();
    });

    it('shows message and goals after clicking toggle', () => {
      render(
        <MentorshipRequestCard
          direction="received"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-2"
          createdAt={new Date().toISOString()}
          message="Looking for career guidance"
          goals="Transition into product management"
          onAccept={jest.fn()}
          onReject={jest.fn()}
        />
      );

      fireEvent.click(screen.getByText('View request details'));

      expect(screen.getByText('Message:')).toBeInTheDocument();
      expect(screen.getByText('Looking for career guidance')).toBeInTheDocument();
      expect(screen.getByText('Goals:')).toBeInTheDocument();
      expect(screen.getByText('Transition into product management')).toBeInTheDocument();
    });

    it('does not show details toggle when message and goals are both absent', () => {
      render(
        <MentorshipRequestCard
          direction="sent"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-3"
          createdAt={new Date().toISOString()}
        />
      );

      expect(screen.queryByText('View request details')).not.toBeInTheDocument();
    });
  });

  describe('reject reason UI', () => {
    it('shows reject reason textarea when reject is clicked', () => {
      const onReject = jest.fn();
      render(
        <MentorshipRequestCard
          direction="received"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-4"
          createdAt={new Date().toISOString()}
          onAccept={jest.fn()}
          onReject={onReject}
        />
      );

      // Click Decline
      fireEvent.click(screen.getByText('Decline'));

      expect(screen.getByPlaceholderText(/briefly explain why/i)).toBeInTheDocument();
    });

    it('passes reject reason to onReject callback', () => {
      const onReject = jest.fn();
      render(
        <MentorshipRequestCard
          direction="received"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-5"
          createdAt={new Date().toISOString()}
          onAccept={jest.fn()}
          onReject={onReject}
        />
      );

      // Click Decline
      fireEvent.click(screen.getByText('Decline'));

      // Type a reason
      const textarea = screen.getByPlaceholderText(/briefly explain why/i);
      fireEvent.change(textarea, { target: { value: 'Fully booked this quarter' } });

      // Confirm decline
      fireEvent.click(screen.getByText('Decline'));

      expect(onReject).toHaveBeenCalledWith('Fully booked this quarter');
    });

    it('passes undefined reason when no text is entered', () => {
      const onReject = jest.fn();
      render(
        <MentorshipRequestCard
          direction="received"
          otherUser={mockOtherUser}
          status="pending"
          requestId="req-6"
          createdAt={new Date().toISOString()}
          onAccept={jest.fn()}
          onReject={onReject}
        />
      );

      fireEvent.click(screen.getByText('Decline'));
      fireEvent.click(screen.getByText('Decline'));

      expect(onReject).toHaveBeenCalledWith(undefined);
    });
  });
});
