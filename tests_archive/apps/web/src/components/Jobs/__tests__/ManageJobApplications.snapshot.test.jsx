/**
 * @fileoverview Snapshot tests for ManageJobApplications component
 * Ensures UI structure remains stable across renders.
 */

import React from 'react';
import renderer from 'react-test-renderer';
import ManageJobApplications from '../ManageJobApplications';

jest.mock('react-router-dom', () => ({
  useParams: () => ({ jobId: 'job-1' }),
  Link: ({ children, to }) => <a href={to}>{children}</a>,
  useNavigate: () => jest.fn(),
}));

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'test@test.com', role: 'employer' } }),
}));

jest.mock('../../../hooks/usePayments', () => ({
  useFeatureFlags: () => ({ isEnabled: () => true }),
  useEntitledFeatures: () => ({ data: {}, isLoading: false, error: null }),
}));

// Component imports useFeatureFlag from this module (not usePayments directly).
// Mock it to avoid the real hook chain requiring providers/context.
jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: () => false,
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          single: jest.fn(() => Promise.resolve({ data: { title: 'Test Job', company_name: 'Acme' }, error: null })),
        })),
        order: jest.fn(() => ({
          data: [],
          error: null,
        })),
      })),
    })),
    rpc: jest.fn(() => Promise.resolve({ data: [], error: null })),
    storage: {
      from: jest.fn(() => ({
        createSignedUrl: jest.fn(() => Promise.resolve({ data: { signedUrl: 'https://example.com/resume.pdf' }, error: null })),
      })),
    },
  },
}));

describe('ManageJobApplications snapshots', () => {
  test('renders default state correctly', () => {
    const tree = renderer.create(<ManageJobApplications />).toJSON();
    expect(tree).toMatchSnapshot();
  });
});
