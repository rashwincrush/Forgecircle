/**
 * @fileoverview Unit tests for HealthDashboard component
 * Covers: status display, latency rendering, color coding
 * Personas: @QAEngineer + @DebugDeep
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import HealthDashboard from '../HealthDashboard';

const mockUseHealthCheck = jest.fn();

jest.mock('../../../hooks/useHealthCheck', () => ({
  useHealthCheck: (...args) => mockUseHealthCheck(...args),
}));

describe('HealthDashboard', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders OK status with green badge', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'ok', latencyMs: 45, lastChecked: '2026-06-16T10:00:00Z' });
    render(<HealthDashboard />);
    expect(screen.getByText('OK')).toBeInTheDocument();
    expect(screen.getByText('DB: 45ms')).toBeInTheDocument();
    const badge = screen.getByText('OK');
    expect(badge).toHaveClass('bg-green-100', 'text-green-800');
  });

  test('renders degraded status with yellow badge', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'degraded', latencyMs: 1200, lastChecked: '2026-06-16T10:00:00Z' });
    render(<HealthDashboard />);
    expect(screen.getByText('DEGRADED')).toBeInTheDocument();
    const badge = screen.getByText('DEGRADED');
    expect(badge).toHaveClass('bg-yellow-100', 'text-yellow-800');
  });

  test('renders error status with red badge', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'error', latencyMs: null, lastChecked: '2026-06-16T10:00:00Z' });
    render(<HealthDashboard />);
    expect(screen.getByText('ERROR')).toBeInTheDocument();
    const badge = screen.getByText('ERROR');
    expect(badge).toHaveClass('bg-red-100', 'text-red-800');
  });

  test('renders unknown status with gray badge', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'unknown', latencyMs: null, lastChecked: null });
    render(<HealthDashboard />);
    expect(screen.getByText('UNKNOWN')).toBeInTheDocument();
    const badge = screen.getByText('UNKNOWN');
    expect(badge).toHaveClass('bg-gray-100', 'text-gray-800');
  });

  test('does not render latency when null', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'ok', latencyMs: null, lastChecked: '2026-06-16T10:00:00Z' });
    render(<HealthDashboard />);
    expect(screen.queryByText(/DB:/)).not.toBeInTheDocument();
  });

  test('does not render checked time when null', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'ok', latencyMs: 45, lastChecked: null });
    render(<HealthDashboard />);
    expect(screen.queryByText(/Checked:/)).not.toBeInTheDocument();
  });

  test('passes correct interval to useHealthCheck', () => {
    mockUseHealthCheck.mockReturnValue({ status: 'ok', latencyMs: 45, lastChecked: '2026-06-16T10:00:00Z' });
    render(<HealthDashboard />);
    expect(mockUseHealthCheck).toHaveBeenCalledWith(60000);
  });
});
