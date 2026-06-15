/**
 * @fileoverview Snapshot tests for FitScoreCard
 * Ensures UI structure remains stable across renders.
 */

import React from 'react';
import renderer from 'react-test-renderer';
import FitScoreCard from '../FitScoreCard';

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'test@test.com' } }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(() => Promise.resolve({ data: { fit_score: 72, matched_skills: ['React', 'Node.js'] }, error: null })),
  },
}));

describe('FitScoreCard snapshots', () => {
  test('renders default state correctly', () => {
    const tree = renderer
      .create(<FitScoreCard jobId="job-1" />)
      .toJSON();
    expect(tree).toMatchSnapshot();
  });
});
