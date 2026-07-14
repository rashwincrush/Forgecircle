/**
 * @fileoverview Unit tests for Security.jsx
 * Covers: rendering, password form, security question, data export section
 * Personas: @QAEngineer + @SecurityAudit
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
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
    render(<MemoryRouter><Security /></MemoryRouter>);
    expect(screen.getByText('Security & Privacy')).toBeInTheDocument();
  });

  test('renders password section with user data', () => {
    render(<MemoryRouter><Security /></MemoryRouter>);
    expect(screen.getByText('Password')).toBeInTheDocument();
    expect(screen.getByTestId('security-password-form')).toBeInTheDocument();
    expect(screen.getByTestId('password-user-email')).toHaveTextContent('test@example.com');
    expect(screen.getByTestId('password-providers')).toHaveTextContent('"email"');
  });

  test('renders security question section', () => {
    render(<MemoryRouter><Security /></MemoryRouter>);
    expect(screen.getByRole('heading', { name: 'Security Question' })).toBeInTheDocument();
    expect(screen.getByTestId('security-question-form')).toBeInTheDocument();
  });

  test('renders GDPR data export section', () => {
    render(<MemoryRouter><Security /></MemoryRouter>);
    expect(screen.getByText(/export my data/i)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /request data export/i })).toBeInTheDocument();
  });

});
