/**
 * @fileoverview Unit tests for Security.jsx
 * Covers: rendering, password form, security question, data export section
 * Personas: @QAEngineer + @SecurityAudit
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import Security from '../Security';

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: {
      id: 'user-123',
      email: 'test@example.com',
      app_metadata: { providers: ['email'] },
    },
  }),
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: () => ({
      select: () => ({
        eq: () => ({
          gt: () => ({
            order: () => ({
              limit: () => ({
                single: () => Promise.resolve({ data: null, error: null }),
              }),
            }),
          }),
        }),
      }),
      insert: () => Promise.resolve({ error: null }),
    }),
    rpc: () => Promise.resolve({ data: { success: true }, error: null }),
  },
}));

jest.mock('../../../components/Profile/SecurityPasswordForm', () => ({ user, providers }) => (
  <div data-testid="security-password-form">
    <span data-testid="password-user-email">{user?.email}</span>
    <span data-testid="password-providers">{JSON.stringify(providers)}</span>
  </div>
));

jest.mock('../../../components/Profile/SecurityQuestionForm', () => () => (
  <div data-testid="security-question-form">Security Question</div>
));

describe('Security.jsx', () => {
  test('renders security settings page', () => {
    render(<Security />);
    expect(screen.getByText('Security Settings')).toBeInTheDocument();
  });

  test('renders password section with user data', () => {
    render(<Security />);
    expect(screen.getByText('Password')).toBeInTheDocument();
    expect(screen.getByTestId('security-password-form')).toBeInTheDocument();
    expect(screen.getByTestId('password-user-email')).toHaveTextContent('test@example.com');
    expect(screen.getByTestId('password-providers')).toHaveTextContent('"email"');
  });

  test('renders security question section', () => {
    render(<Security />);
    expect(screen.getByText('Security Question')).toBeInTheDocument();
    expect(screen.getByTestId('security-question-form')).toBeInTheDocument();
  });

  test('renders GDPR data export section', () => {
    render(<Security />);
    expect(screen.getByText(/export my data/i)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /request data export/i })).toBeInTheDocument();
  });

});
