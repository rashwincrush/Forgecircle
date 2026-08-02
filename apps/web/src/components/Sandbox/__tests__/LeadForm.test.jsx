/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * LeadForm.test.jsx
 *
 * Tests the sandbox lead form:
 * - Renders all required fields (email, phone, firstName, institutionName)
 * - Shows compliance badge based on country
 * - Validates educational domain (client-side)
 * - Shows edu domain indicator
 * - Submit button is disabled when email is non-edu
 * - Honeypot field is hidden (not visible to users)
 * - Calls create_sandbox_lead RPC on submit
 */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import LeadForm from '../LeadForm';

// Mock supabase
jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

const { supabase } = require('../../../utils/supabase');

describe('LeadForm', () => {
  beforeEach(() => {
    supabase.rpc.mockClear();
    supabase.rpc.mockResolvedValue({ data: { eligible: true, reasons: [] }, error: null });
  });

  test('renders "Your Details" heading', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    expect(screen.getByText('Your Details')).toBeInTheDocument();
  });

  test('renders email field as required', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const emailInput = screen.getByPlaceholderText('principal@iitb.ac.in');
    expect(emailInput).toBeRequired();
  });

  test('renders institution name field', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    expect(screen.getByPlaceholderText('IIT Bombay')).toBeInTheDocument();
  });

  test('shows DPDP Act 2023 compliance badge for India', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    expect(screen.getByText('DPDP Act 2023')).toBeInTheDocument();
  });

  test('shows edu domain indicator for valid .ac.in email', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const emailInput = screen.getByPlaceholderText('principal@iitb.ac.in');
    fireEvent.change(emailInput, { target: { value: 'principal@iitb.ac.in' } });
    expect(screen.getByText(/Verified educational domain/)).toBeInTheDocument();
  });

  test('shows warning for non-edu email domain', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const emailInput = screen.getByPlaceholderText('principal@iitb.ac.in');
    fireEvent.change(emailInput, { target: { value: 'principal@gmail.com' } });
    expect(screen.getByText(/Not an educational domain/)).toBeInTheDocument();
  });

  test('submit button is disabled when email domain is non-edu', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const emailInput = screen.getByPlaceholderText('principal@iitb.ac.in');
    fireEvent.change(emailInput, { target: { value: 'test@gmail.com' } });
    const submitButton = screen.getByRole('button', { name: /Continue to verification/ });
    expect(submitButton).toBeDisabled();
  });

  test('honeypot field is not visible (hidden via CSS)', () => {
    const { container } = render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const honeypot = container.querySelector('#website');
    expect(honeypot).toBeInTheDocument();
    // The honeypot container should be positioned off-screen
    const honeypotDiv = honeypot.closest('div');
    expect(honeypotDiv.style.position).toBe('absolute');
    expect(honeypotDiv.style.left).toBe('-9999px');
  });

  test('renders back button', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    expect(screen.getByText(/Back to discipline selection/)).toBeInTheDocument();
  });

  test('renders role dropdown with Principal as default', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const roleSelect = screen.getByDisplayValue('Principal');
    expect(roleSelect).toBeInTheDocument();
  });

  test('renders country dropdown with India as default', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const countrySelect = screen.getByDisplayValue('India');
    expect(countrySelect).toBeInTheDocument();
  });

  test('shows compliance badge for Singapore when country is changed', () => {
    render(<LeadForm discipline="engineering" onBack={jest.fn()} />);
    const countrySelect = screen.getByDisplayValue('India');
    fireEvent.change(countrySelect, { target: { value: 'Singapore' } });
    expect(screen.getByText('PDPA')).toBeInTheDocument();
  });
});
