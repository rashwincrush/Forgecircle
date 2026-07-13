/**
 * MentorshipRelationshipCard Batch 3A tests
 * Verifies cancel session UI and RPC integration.
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';
import MentorshipRelationshipCard from '../MentorshipRelationshipCard';

jest.mock(
  'react-router-dom',
  () => ({
    useNavigate: () => jest.fn(),
  }),
  { virtual: true }
);

jest.mock('../../../../hooks/useOpenMentorshipChat', () => ({
  useOpenMentorshipChat: () => ({ openChat: jest.fn(), loadingId: null }),
}));

const mockRpc = jest.fn();
jest.mock('../../../../utils/supabase', () => ({
  supabase: {
    from: () => ({
      select: () => ({
        eq: () => ({
          maybeSingle: () => Promise.resolve({ data: null, error: null }),
          order: () => ({
            limit: () => ({
              maybeSingle: () => Promise.resolve({ data: null, error: null }),
            }),
          }),
        }),
        or: () => ({
          order: () => Promise.resolve({ data: [], error: null }),
        }),
      }),
    }),
    rpc: (...args) => mockRpc(...args),
  },
}));

jest.mock('../../../../constants/mentorshipCopy', () => ({
  MENTORSHIP_COPY: {
    chips: { statuses: { relationship: {} }, roles: {} },
    buttons: { chat: { openChat: 'Chat', opening: 'Opening...', sendFirstMessage: 'Message' } },
    dialogs: { endMentorship: { title: 'End', description: 'desc', confirm: 'End' } },
  },
}));

const mockOtherUser = {
  id: 'user-2',
  full_name: 'Jane Mentor',
  current_job_title: 'Senior Engineer',
  company_name: 'TechCorp',
};

function renderCard(props = {}) {
  return render(
    <MentorshipRelationshipCard
      role="mentee"
      otherUser={mockOtherUser}
      status="active"
      relationshipId="rel-1"
      requestId="req-1"
      onEndMentorship={jest.fn()}
      onScheduleSuccess={jest.fn()}
      {...props}
    />
  );
}

describe('MentorshipRelationshipCard Batch 3A — cancel session', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('shows Cancel Session in menu when session is scheduled', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });

    const menuBtn = screen.getByLabelText('More options');
    fireEvent.click(menuBtn);

    expect(screen.getByText('Cancel Session')).toBeInTheDocument();
  });

  it('does NOT show Cancel Session in menu when no session is scheduled', () => {
    renderCard({
      isVideoSessionScheduled: false,
      scheduledStartTime: null,
      scheduledEndTime: null,
    });

    const menuBtn = screen.getByLabelText('More options');
    fireEvent.click(menuBtn);

    expect(screen.queryByText('Cancel Session')).not.toBeInTheDocument();
  });

  it('opens cancel dialog with reason field when Cancel Session is clicked', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });

    fireEvent.click(screen.getByLabelText('More options'));
    fireEvent.click(screen.getByText('Cancel Session'));

    expect(screen.getByText('Cancel Scheduled Session')).toBeInTheDocument();
    expect(screen.getByLabelText(/Cancellation reason/)).toBeInTheDocument();
  });

  it('calls cancel_mentorship_session RPC with requestId and reason on confirm', async () => {
    mockRpc.mockResolvedValue({ data: { success: true }, error: null });

    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });

    fireEvent.click(screen.getByLabelText('More options'));
    fireEvent.click(screen.getByText('Cancel Session'));

    const reasonInput = screen.getByLabelText(/Cancellation reason/);
    fireEvent.change(reasonInput, { target: { value: 'Family emergency, need to reschedule' } });

    fireEvent.click(screen.getByText('Cancel Session'));

    await waitFor(() => {
      expect(mockRpc).toHaveBeenCalledWith(
        'cancel_mentorship_session',
        expect.objectContaining({
          p_request_id: 'req-1',
          p_reason: 'Family emergency, need to reschedule',
        })
      );
    });
  });

  it('disables confirm button when reason is too short', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });

    fireEvent.click(screen.getByLabelText('More options'));
    fireEvent.click(screen.getByText('Cancel Session'));

    const reasonInput = screen.getByLabelText(/Cancellation reason/);
    fireEvent.change(reasonInput, { target: { value: 'Too short' } });

    const confirmBtn = screen.getByRole('button', { name: /Cancel Session$/ });
    expect(confirmBtn).toBeDisabled();
  });
});
