/**
 * @fileoverview Unit tests for SecurityPasswordForm
 * Covers: password change, OAuth-only set password, validation, error states
 * Personas: @SecurityAudit + @QAEngineer
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import SecurityPasswordForm from '../SecurityPasswordForm';

const mockSignInWithPassword = jest.fn();
const mockUpdateUser = jest.fn();
const mockSignOut = jest.fn();

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    auth: {
      signInWithPassword: (...args) => mockSignInWithPassword(...args),
      updateUser: (...args) => mockUpdateUser(...args),
      signOut: (...args) => mockSignOut(...args),
    },
  },
}));

jest.mock('../../../utils/passwordPolicy', () => ({
  validatePassword: (pw) => {
    if (pw.length < 8) return { ok: false, message: 'Password must be at least 8 characters' };
    return { ok: true };
  },
}));

jest.mock('../../../utils/log', () => ({
  log: () => {},
}));

jest.mock('../../../utils/profileAnalytics', () => ({
  profileAnalytics: {
    passwordChanged: jest.fn(),
    passwordChangeFailed: jest.fn(),
  },
}));

describe('SecurityPasswordForm', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders current password, new password, and confirm fields for email users', () => {
    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['email'] } }} providers={['email']} />);

    expect(screen.getByTestId('security-current-password')).toBeInTheDocument();
    expect(screen.getByTestId('security-new-password')).toBeInTheDocument();
    expect(screen.getByTestId('security-confirm-password')).toBeInTheDocument();
    expect(screen.getByTestId('security-password-submit')).toBeInTheDocument();
  });

  test('renders "Set Password" for OAuth-only users', () => {
    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['google'] } }} providers={['google']} />);

    expect(screen.queryByTestId('security-current-password')).not.toBeInTheDocument();
    expect(screen.getByTestId('security-new-password')).toBeInTheDocument();
    expect(screen.getByTestId('security-password-submit')).toHaveTextContent('Set Password');
  });

  test('shows error when passwords do not match', async () => {
    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['google'] } }} providers={['google']} />);

    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'newpass123' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'different' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByText(/new passwords do not match/i)).toBeInTheDocument();
    });
  });

  test('shows error when password policy fails', async () => {
    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['google'] } }} providers={['google']} />);

    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'short' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'short' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByText(/password must be at least 8 characters/i)).toBeInTheDocument();
    });
  });

  test('successfully changes password for email user', async () => {
    mockSignInWithPassword.mockResolvedValue({ error: null });
    mockUpdateUser.mockResolvedValue({ error: null });
    mockSignOut.mockResolvedValue({ error: null });

    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['email'] } }} providers={['email']} />);

    fireEvent.change(screen.getByTestId('security-current-password'), { target: { value: 'oldpass123' } });
    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'newpass123' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'newpass123' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByText(/password changed successfully/i)).toBeInTheDocument();
    });

    expect(mockSignInWithPassword).toHaveBeenCalledWith({ email: 'test@example.com', password: 'oldpass123' });
    expect(mockUpdateUser).toHaveBeenCalledWith({ password: 'newpass123' });
    expect(mockSignOut).toHaveBeenCalled();
  });

  test('shows error when current password is incorrect', async () => {
    mockSignInWithPassword.mockResolvedValue({ error: { message: 'Invalid login credentials' } });

    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['email'] } }} providers={['email']} />);

    fireEvent.change(screen.getByTestId('security-current-password'), { target: { value: 'wrongpass' } });
    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'newpass123' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'newpass123' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByText(/current password is incorrect/i)).toBeInTheDocument();
    });
  });

  test('successfully sets password for OAuth-only user', async () => {
    mockUpdateUser.mockResolvedValue({ error: null });

    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['google'] } }} providers={['google']} />);

    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'newpass123' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'newpass123' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByText(/password has been set/i)).toBeInTheDocument();
    });

    expect(mockUpdateUser).toHaveBeenCalledWith({ password: 'newpass123' });
    expect(mockSignOut).not.toHaveBeenCalled();
  });

  test('disables submit button while loading', async () => {
    mockUpdateUser.mockImplementation(() => new Promise((resolve) => setTimeout(() => resolve({ error: null }), 100)));

    render(<SecurityPasswordForm user={{ email: 'test@example.com', app_metadata: { providers: ['google'] } }} providers={['google']} />);

    fireEvent.change(screen.getByTestId('security-new-password'), { target: { value: 'newpass123' } });
    fireEvent.change(screen.getByTestId('security-confirm-password'), { target: { value: 'newpass123' } });
    fireEvent.click(screen.getByTestId('security-password-submit'));

    await waitFor(() => {
      expect(screen.getByTestId('security-password-submit')).toBeDisabled();
    });
  });
});
