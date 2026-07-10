/**
 * MentorshipSettingsPanel Batch 2B tests
 * Verifies mentee settings panel renders real content, not placeholder.
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import '@testing-library/jest-dom';
import MentorshipSettingsPanel from '../MentorshipSettingsPanel';

jest.mock(
  'react-router-dom',
  () => ({
    useNavigate: () => jest.fn(),
    Link: ({ children }) => children,
  }),
  { virtual: true }
);

jest.mock('../../../../hooks/usePayments', () => ({
  useFeatureFlags: () => ({ data: { mentorship_enabled: true }, isLoading: false }),
  useEntitledFeatures: () => ({ data: {}, isLoading: false, error: null }),
}));

jest.mock('../../../../utils/supabase', () => ({
  supabase: {
    from: (table) => ({
      select: () => ({
        eq: () => ({
          maybeSingle: () => {
            if (table === 'profiles') {
              return Promise.resolve({ data: { is_available_for_mentorship: false }, error: null });
            }
            return Promise.resolve({
              data: {
                goals: 'Learn system design and career growth strategies',
                message: 'Looking for guidance on transitioning to senior roles',
                status: 'pending',
                created_at: '2026-06-01T00:00:00Z',
              },
              error: null,
            });
          },
          order: () => ({
            limit: () => ({
              maybeSingle: () => Promise.resolve({
                data: {
                  goals: 'Learn system design and career growth strategies',
                  message: 'Looking for guidance on transitioning to senior roles',
                  status: 'pending',
                  created_at: '2026-06-01T00:00:00Z',
                },
                error: null,
              }),
            }),
          }),
        }),
      }),
    }),
  },
}));

jest.mock('../../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: { id: 'user-1' },
    profile: { role: 'alumni', is_available_for_mentorship: false },
    fetchUserProfile: jest.fn(),
  }),
}));

jest.mock('../../../../hooks/useMentorshipMutations', () => ({
  useToggleMentorAvailability: () => ({
    mutateAsync: jest.fn(),
    isLoading: false,
  }),
}));

describe('MentorshipSettingsPanel Batch 2B — mentee mode', () => {
  it('renders real mentee settings content instead of coming soon placeholder', async () => {
    render(<MentorshipSettingsPanel mode="mentee" />);

    // Should NOT show the old placeholder
    expect(screen.queryByText(/coming soon/i)).not.toBeInTheDocument();

    // Should show the goals section (findByText auto-wraps in act and waits)
    const goalsHeading = await screen.findByText('Your Mentorship Goals', {}, { timeout: 3000 });
    expect(goalsHeading).toBeInTheDocument();

    // Should display the fetched goals
    expect(await screen.findByText('Learn system design and career growth strategies')).toBeInTheDocument();
    expect(await screen.findByText('Looking for guidance on transitioning to senior roles')).toBeInTheDocument();
  });

  it('shows notification settings link', () => {
    render(<MentorshipSettingsPanel mode="mentee" />);
    expect(screen.getByText('Open Notification Settings')).toBeInTheDocument();
  });
});
