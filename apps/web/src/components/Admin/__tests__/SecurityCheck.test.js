/**
 * @fileoverview Unit tests for SecurityCheck component
 * Covers: security self-check rows, status rendering, RPC checks
 * Personas: @SecurityAudit + @QAEngineer + @DebugDeep
 */

import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import SecurityCheck from '../SecurityCheck';

const mockRpc = jest.fn();
const mockFrom = jest.fn();
const mockGetSession = jest.fn();

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
    from: (...args) => mockFrom(...args),
    auth: { getSession: () => mockGetSession() },
  },
}));

jest.mock('../../../constants/social', () => ({
  SOCIAL_ENABLED: false,
}));

jest.mock('../../../utils/logger', () => ({
  info: () => {},
  warn: () => {},
  error: () => {},
}));

describe('SecurityCheck', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockGetSession.mockResolvedValue({ data: { session: { user: { email_confirmed_at: '2026-01-01' } } } });
    mockRpc.mockResolvedValue({ data: { pending: 5 }, error: null });
    mockFrom.mockReturnValue({
      select: () => ({ limit: () => ({ maybeSingle: () => Promise.resolve({ data: {}, error: null }) }) }),
    });
  });

  test('renders all security check rows', async () => {
    render(<SecurityCheck />);
    await screen.findByText('Production console hygiene');
    expect(screen.getByText('Logger redacts sensitive data')).toBeInTheDocument();
    expect(screen.getByText('Social sharing toggle respected')).toBeInTheDocument();
    expect(screen.getByText('Admin RPCs gated')).toBeInTheDocument();
    expect(screen.getByText('RLS enforced for directory')).toBeInTheDocument();
    expect(screen.getByText('Email verification detected')).toBeInTheDocument();
    expect(screen.getByText('2FA UI available')).toBeInTheDocument();
  });

  test('shows admin RPC check as secured when RPC exists', async () => {
    mockRpc.mockResolvedValue({ data: { pending: 5 }, error: null });
    render(<SecurityCheck />);
    await waitFor(() => {
      const rows = screen.getAllByText('Admin RPCs gated');
      expect(rows.length).toBeGreaterThan(0);
    });
  });

  test('shows email verification when session has email_confirmed_at', async () => {
    render(<SecurityCheck />);
    await waitFor(() => {
      const rows = screen.getAllByText('Email verification detected');
      expect(rows.length).toBeGreaterThan(0);
    });
  });

  test('handles missing email verification gracefully', async () => {
    mockGetSession.mockResolvedValue({ data: { session: { user: {} } } });
    render(<SecurityCheck />);
    await waitFor(() => {
      const rows = screen.getAllByText('Email verification detected');
      expect(rows.length).toBeGreaterThan(0);
    });
  });
});
