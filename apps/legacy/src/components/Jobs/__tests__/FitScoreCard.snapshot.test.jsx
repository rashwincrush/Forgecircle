/**
 * @fileoverview Snapshot tests for FitScoreCard
 * Ensures UI structure remains stable across renders.
 */

import React from 'react';
import renderer from 'react-test-renderer';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import FitScoreCard from '../FitScoreCard';

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'test@test.com' } }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(() => Promise.resolve({ data: { fit_score: 72, matched_skills: ['React', 'Node.js'] }, error: null })),
  },
}));

jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: () => true,
}));

const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });

describe('FitScoreCard snapshots', () => {
  test('renders default state correctly', () => {
    const tree = renderer
      .create(<QueryClientProvider client={queryClient}><FitScoreCard jobId="job-1" /></QueryClientProvider>)
      .toJSON();
    expect(tree).toMatchSnapshot();
  });
});
