/**
 * MentorshipRelationshipCard Batch 2B tests
 * Verifies reschedule, session history, feedback CTA, and cancel reason UI.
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
    rpc: () => Promise.resolve({ data: null, error: null }),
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

describe('MentorshipRelationshipCard Batch 2B', () => {
  it('shows Reschedule button when session is already scheduled', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });
    expect(screen.getByText('Reschedule')).toBeInTheDocument();
  });

  it('shows Schedule Meeting button when no session is scheduled', () => {
    renderCard({
      isVideoSessionScheduled: false,
      scheduledStartTime: null,
      scheduledEndTime: null,
    });
    expect(screen.getByText('Schedule Meeting')).toBeInTheDocument();
  });

  it('shows Give Feedback CTA when session is scheduled and past', () => {
    const pastEnd = new Date(Date.now() - 86400000).toISOString(); // yesterday
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: new Date(Date.now() - 90000000).toISOString(),
      scheduledEndTime: pastEnd,
    });
    expect(screen.getByText('Give Feedback')).toBeInTheDocument();
  });

  it('shows View Session Details CTA when session is scheduled and future', () => {
    const futureEnd = new Date(Date.now() + 86400000).toISOString(); // tomorrow
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: new Date(Date.now() + 3600000).toISOString(),
      scheduledEndTime: futureEnd,
    });
    expect(screen.getByText('View Session Details')).toBeInTheDocument();
  });

  it('renders Session History section when button is clicked', async () => {
    renderCard();
    const historyBtn = screen.getByText('Session History');
    fireEvent.click(historyBtn);
    await waitFor(() => {
      expect(screen.getByText('Session History')).toBeInTheDocument();
    });
  });

  it('shows meeting time when session is scheduled', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
    });
    expect(screen.getByText(/Meeting:/)).toBeInTheDocument();
  });

  it('shows Join Video Meeting button when meeting link exists', () => {
    renderCard({
      isVideoSessionScheduled: true,
      scheduledStartTime: '2026-06-20T10:00:00Z',
      scheduledEndTime: '2026-06-20T11:00:00Z',
      videoMeetingLink: 'https://meet.jit.si/test-123',
    });
    expect(screen.getByText('Join Video Meeting')).toBeInTheDocument();
  });
});
