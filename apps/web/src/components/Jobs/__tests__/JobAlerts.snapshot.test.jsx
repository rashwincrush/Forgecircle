/**
 * @fileoverview Snapshot tests for JobAlerts component
 * Ensures UI structure remains stable across renders.
 */

import React from 'react';
import renderer from 'react-test-renderer';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import JobAlerts from '../JobAlerts';

jest.mock('react-router-dom', () => ({
  useNavigate: () => jest.fn(),
}));

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'test@test.com' } }),
}));

jest.mock('../../common/NotificationCenter', () => ({
  useNotification: () => ({ show: jest.fn() }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(() => Promise.resolve({ data: [], error: null })),
    from: jest.fn(() => ({
      select: jest.fn(() => ({ eq: jest.fn(() => ({ data: [], error: null })) })),
    })),
  },
}));

jest.mock('../../../services/jobService', () => ({
  createJobAlert: jest.fn(() => Promise.resolve({ success: true })),
  updateJobAlert: jest.fn(() => Promise.resolve({ success: true })),
  deleteJobAlert: jest.fn(() => Promise.resolve({ success: true })),
  fetchJobAlerts: jest.fn(() => Promise.resolve([])),
}));

jest.mock('../../../services/groqService', () => ({
  generateJobAlertSuggestions: jest.fn(() => Promise.resolve([])),
}));

jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: () => true,
}));

const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });

describe('JobAlerts snapshots', () => {
  test('renders default state correctly', () => {
    const tree = renderer.create(<QueryClientProvider client={queryClient}><JobAlerts /></QueryClientProvider>).toJSON();
    expect(tree).toMatchSnapshot();
  });
});
