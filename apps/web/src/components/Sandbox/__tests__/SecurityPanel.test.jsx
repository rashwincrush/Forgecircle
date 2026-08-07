/**
 * SecurityPanel.test.jsx
 *
 * Tests the security & trust slide-out panel:
 * - Renders header with "Security & Trust" title
 * - Shows 3 tabs (overview, compliance, sub-processors)
 * - Overview tab shows encryption details
 * - Compliance tab shows country-specific law
 * - Sub-processors tab shows 3 sub-processors
 * - Calls onClose when close button or overlay is clicked
 * - RLS proof button queries supabase and shows result
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import SecurityPanel from '../SecurityPanel';

// Mock react-i18next with English labels for sandbox.security keys
jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key) => {
      const map = {
        'sandbox.security.title': 'Security & Trust',
        'sandbox.security.encryption': 'Encryption',
        'sandbox.security.dataRetention': 'Data Retention',
        'sandbox.security.overview': 'overview',
        'sandbox.security.compliance': 'compliance',
        'sandbox.security.subprocessors': 'Sub-processors',
      };
      return map[key] || key;
    },
  }),
}));

// Mock supabase
jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn(() => ({
        eq: jest.fn(() => Promise.resolve({ count: 50, error: null })),
      })),
    })),
  },
}));

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), info: jest.fn(), warn: jest.fn(), log: jest.fn() },
}));

const { supabase } = require('../../../utils/supabase');

const defaultProps = {
  onClose: jest.fn(),
  leadData: { country: 'India', sandboxTenantId: 'test-tenant-123' },
};

describe('SecurityPanel', () => {
  beforeEach(() => {
    supabase.from.mockClear();
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        eq: jest.fn(() => Promise.resolve({ count: 50, error: null })),
      })),
    });
  });

  test('renders "Security & Trust" header', () => {
    render(<SecurityPanel {...defaultProps} />);
    expect(screen.getByText('Security & Trust')).toBeInTheDocument();
  });

  test('shows 3 tabs: overview, compliance, Sub-processors', () => {
    render(<SecurityPanel {...defaultProps} />);
    expect(screen.getByText('overview')).toBeInTheDocument();
    expect(screen.getByText('compliance')).toBeInTheDocument();
    expect(screen.getByText('Sub-processors')).toBeInTheDocument();
  });

  test('overview tab shows encryption section', () => {
    render(<SecurityPanel {...defaultProps} />);
    expect(screen.getByText('Encryption')).toBeInTheDocument();
    expect(screen.getByText(/AES-256/)).toBeInTheDocument();
    expect(screen.getByText(/TLS 1.3/)).toBeInTheDocument();
  });

  test('overview tab shows Data Isolation section', () => {
    render(<SecurityPanel {...defaultProps} />);
    expect(screen.getByText('Data Isolation (RLS)')).toBeInTheDocument();
  });

  test('shows "Prove it" button for RLS demonstration', () => {
    render(<SecurityPanel {...defaultProps} />);
    expect(screen.getByText(/Prove it/)).toBeInTheDocument();
  });

  test('calls supabase when "Prove it" button is clicked', async () => {
    render(<SecurityPanel {...defaultProps} />);
    fireEvent.click(screen.getByText(/Prove it/));

    await waitFor(() => {
      expect(supabase.from).toHaveBeenCalledWith('profiles');
    });
  });

  test('shows RLS proof result after query', async () => {
    render(<SecurityPanel {...defaultProps} />);
    fireEvent.click(screen.getByText(/Prove it/));

    await waitFor(() => {
      expect(screen.getByText(/You can see 50 records/)).toBeInTheDocument();
    });
  });

  test('compliance tab shows India DPDP Act', () => {
    render(<SecurityPanel {...defaultProps} />);
    fireEvent.click(screen.getByText('compliance'));
    expect(screen.getByText(/DPDP Act 2023/)).toBeInTheDocument();
  });

  test('compliance tab shows Singapore PDPA when country is Singapore', () => {
    render(<SecurityPanel {...defaultProps} leadData={{ country: 'Singapore' }} />);
    fireEvent.click(screen.getByText('compliance'));
    expect(screen.getByText(/PDPA/)).toBeInTheDocument();
  });

  test('sub-processors tab shows 3 sub-processors', () => {
    render(<SecurityPanel {...defaultProps} />);
    fireEvent.click(screen.getByText('Sub-processors'));
    expect(screen.getByText('Supabase')).toBeInTheDocument();
    expect(screen.getByText('Vercel')).toBeInTheDocument();
    expect(screen.getByText('Resend')).toBeInTheDocument();
  });

  test('calls onClose when close button is clicked', () => {
    const onClose = jest.fn();
    render(<SecurityPanel {...defaultProps} onClose={onClose} />);
    fireEvent.click(screen.getByLabelText('Close security panel'));
    expect(onClose).toHaveBeenCalledTimes(1);
  });

  test('defaults to India compliance when no country specified', () => {
    render(<SecurityPanel {...defaultProps} leadData={{}} />);
    fireEvent.click(screen.getByText('compliance'));
    expect(screen.getByText(/DPDP Act 2023/)).toBeInTheDocument();
  });
});
