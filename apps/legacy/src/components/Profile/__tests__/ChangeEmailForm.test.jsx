/**
 * @fileoverview Unit tests for ChangeEmailForm
 * Covers: email validation, same email rejection, success/error states
 * Personas: @SecurityAudit + @QAEngineer
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import ChangeEmailForm from '../ChangeEmailForm';

const mockUpdateUser = jest.fn();

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    auth: {
      updateUser: (...args) => mockUpdateUser(...args),
    },
  },
}));

describe('ChangeEmailForm', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders email input and change button', () => {
    render(<ChangeEmailForm currentEmail="old@example.com" />);

    expect(screen.getByLabelText(/new email address/i)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /change email/i })).toBeInTheDocument();
  });

  test('shows placeholder with current email', () => {
    render(<ChangeEmailForm currentEmail="old@example.com" />);

    expect(screen.getByPlaceholderText('old@example.com')).toBeInTheDocument();
  });

  test('shows error when entering same email', async () => {
    render(<ChangeEmailForm currentEmail="old@example.com" />);

    fireEvent.change(screen.getByLabelText(/new email address/i), { target: { value: 'old@example.com' } });
    fireEvent.click(screen.getByRole('button', { name: /change email/i }));

    await waitFor(() => {
      expect(screen.getByText(/please enter a different email address/i)).toBeInTheDocument();
    });

    expect(mockUpdateUser).not.toHaveBeenCalled();
  });

  test('shows error when email is empty', async () => {
    render(<ChangeEmailForm currentEmail="old@example.com" />);

    fireEvent.click(screen.getByRole('button', { name: /change email/i }));

    await waitFor(() => {
      expect(screen.getByText(/please enter a different email address/i)).toBeInTheDocument();
    });
  });

  test('successfully initiates email change', async () => {
    mockUpdateUser.mockResolvedValue({ error: null });

    render(<ChangeEmailForm currentEmail="old@example.com" />);

    fireEvent.change(screen.getByLabelText(/new email address/i), { target: { value: 'new@example.com' } });
    fireEvent.click(screen.getByRole('button', { name: /change email/i }));

    await waitFor(() => {
      expect(screen.getByText(/confirmation emails sent/i)).toBeInTheDocument();
    });

    expect(mockUpdateUser).toHaveBeenCalledWith({ email: 'new@example.com' });
  });

  test('shows error when updateUser fails', async () => {
    mockUpdateUser.mockResolvedValue({ error: { message: 'Email already in use' } });

    render(<ChangeEmailForm currentEmail="old@example.com" />);

    fireEvent.change(screen.getByLabelText(/new email address/i), { target: { value: 'new@example.com' } });
    fireEvent.click(screen.getByRole('button', { name: /change email/i }));

    await waitFor(() => {
      expect(screen.getByText(/email already in use/i)).toBeInTheDocument();
    });
  });

  test('disables button while loading', async () => {
    mockUpdateUser.mockImplementation(() => new Promise((resolve) => setTimeout(() => resolve({ error: null }), 100)));

    render(<ChangeEmailForm currentEmail="old@example.com" />);

    fireEvent.change(screen.getByLabelText(/new email address/i), { target: { value: 'new@example.com' } });
    fireEvent.click(screen.getByRole('button', { name: /change email/i }));

    await waitFor(() => {
      expect(screen.getByRole('button', { name: /sending/i })).toBeDisabled();
    });
  });
});
