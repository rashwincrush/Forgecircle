/**
 * @fileoverview Unit tests for TierGate component
 * Covers: allowed access, blocked access, custom fallback
 * Personas: @PricingArchitect + @QAEngineer
 */

import React from 'react';
import { render, screen } from '@testing-library/react';

jest.mock('../../../hooks/useJobTierAccess');
jest.mock('../../../hooks/usePayments', () => ({
  useFeatureFlags: jest.fn(() => ({ data: {} })),
  useEntitledFeatures: jest.fn(() => ({ data: {}, isLoading: false, error: null })),
}));
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: jest.fn(() => ({ user: null, profile: {} })),
}));

const TierGate = require('../TierGate').default;
const { useJobTierAccess } = require('../../../hooks/useJobTierAccess');

describe('TierGate', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders children when access is allowed', () => {
    useJobTierAccess.mockReturnValue({ canUseJobAlerts: true });
    render(
      <TierGate feature="job_alerts">
        <div data-testid="content">Alerts Content</div>
      </TierGate>
    );
    expect(screen.getByTestId('content')).toBeInTheDocument();
  });

  test('renders default upgrade prompt when access is blocked', () => {
    useJobTierAccess.mockReturnValue({ canUseJobAlerts: false });
    render(
      <TierGate feature="job_alerts">
        <div data-testid="content">Alerts Content</div>
      </TierGate>
    );
    expect(screen.getByText(/Upgrade required/i)).toBeInTheDocument();
    expect(screen.queryByTestId('content')).not.toBeInTheDocument();
  });

  test('renders custom fallback when provided', () => {
    useJobTierAccess.mockReturnValue({ canUseAiJobAssistant: false });
    render(
      <TierGate feature="ai_job_assistant" fallback={<div data-testid="fallback">Custom Fallback</div>}>
        <div data-testid="content">AI Content</div>
      </TierGate>
    );
    expect(screen.getByTestId('fallback')).toBeInTheDocument();
    expect(screen.queryByTestId('content')).not.toBeInTheDocument();
  });
});
