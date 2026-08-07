/**
 * SessionEndScreen.test.jsx
 *
 * Tests the session end screen:
 * - Renders session summary with roles/languages tried counts
 * - Shows 3 pricing plans (Starter, Professional, Enterprise)
 * - Shows crown jewels section
 * - Request demo button calls RPC and shows success state
 */
import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import SessionEndScreen from '../SessionEndScreen';

jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key, options) => {
      const map = {
        'sandbox.sessionEnd.sessionComplete': 'Session Complete',
        'sandbox.sessionEnd.youExplored': 'You explored for {{minutes}} minutes',
        'sandbox.sessionEnd.dataDeleted': 'Your sandbox data has been deleted.',
        'sandbox.sessionEnd.whatYouExplored': 'What you explored',
        'sandbox.sessionEnd.rolesTried': 'Roles tried',
        'sandbox.sessionEnd.languagesTried': 'Languages tried',
        'sandbox.sessionEnd.minutesExplored': 'Minutes explored',
        'sandbox.sessionEnd.realProduct': 'Real product',
        'sandbox.sessionEnd.crownJewelsTitle': 'Crown Jewels',
        'sandbox.sessionEnd.crownJewelsDesc': 'Premium features available in paid plans',
      };
      let result = map[key] || key;
      if (options) {
        Object.keys(options).forEach((opt) => {
          if (opt !== 'defaultValue') {
            result = result.replace(new RegExp(`{{${opt}}}`, 'g'), options[opt]);
          }
        });
      }
      return result;
    },
  }),
}));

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

const defaultProps = {
  sessionData: { session_token: 'test-token-123' },
  leadData: { first_name: 'Test', institution_name: 'Test Institute' },
  rolesTried: ['alumni', 'student'],
  languagesTried: ['en', 'hi'],
  onExit: jest.fn(),
};

describe('SessionEndScreen', () => {
  beforeEach(() => {
    supabase.rpc.mockClear();
    supabase.rpc.mockResolvedValue({ error: null });
  });

  test('renders session complete header', () => {
    render(<SessionEndScreen {...defaultProps} />);
    expect(screen.getByText('Session Complete')).toBeInTheDocument();
  });

  test('shows count of roles tried', () => {
    render(<SessionEndScreen {...defaultProps} />);
    // Both roles and languages are 2, so check the label is present
    expect(screen.getByText('Roles tried')).toBeInTheDocument();
    // The number "2" appears for both roles and languages
    const twos = screen.getAllByText('2');
    expect(twos.length).toBeGreaterThanOrEqual(1);
  });

  test('shows count of languages tried', () => {
    render(<SessionEndScreen {...defaultProps} />);
    expect(screen.getByText('Languages tried')).toBeInTheDocument();
  });

  test('renders 3 pricing plans', () => {
    render(<SessionEndScreen {...defaultProps} />);
    expect(screen.getByText('Starter')).toBeInTheDocument();
    expect(screen.getByText('Professional')).toBeInTheDocument();
    expect(screen.getByText('Enterprise')).toBeInTheDocument();
  });

  test('shows "Most popular" badge on Professional plan', () => {
    render(<SessionEndScreen {...defaultProps} />);
    expect(screen.getByText('Most popular')).toBeInTheDocument();
  });

  test('renders crown jewels section', () => {
    render(<SessionEndScreen {...defaultProps} />);
    expect(screen.getByText(/Crown Jewels/)).toBeInTheDocument();
    expect(screen.getByText('Advanced Analytics')).toBeInTheDocument();
    expect(screen.getByText('Custom Branding')).toBeInTheDocument();
  });

  test('renders request demo button', () => {
    render(<SessionEndScreen {...defaultProps} />);
    // The button has the demo request text
    const demoButtons = screen.getAllByRole('button', { name: /demo/i });
    expect(demoButtons.length).toBeGreaterThan(0);
  });

  test('calls request_sandbox_demo RPC on demo button click', async () => {
    render(<SessionEndScreen {...defaultProps} />);
    // Find the button that says "Request a demo" (not the paragraph)
    const demoButton = screen.getByRole('button', { name: /Request a demo/i });
    fireEvent.click(demoButton);

    await waitFor(() => {
      expect(supabase.rpc).toHaveBeenCalledWith('request_sandbox_demo', {
        p_session_token: 'test-token-123',
      });
    });
  });

  test('shows success state after demo request', async () => {
    render(<SessionEndScreen {...defaultProps} />);
    fireEvent.click(screen.getByRole('button', { name: /Request a demo/i }));

    await waitFor(() => {
      expect(screen.getByText(/Demo requested/i)).toBeInTheDocument();
    });
  });

  test('shows success state even if RPC fails (graceful degradation)', async () => {
    supabase.rpc.mockResolvedValue({ error: new Error('Network error') });
    render(<SessionEndScreen {...defaultProps} />);
    fireEvent.click(screen.getByRole('button', { name: /Request a demo/i }));

    await waitFor(() => {
      expect(screen.getByText(/Demo requested/i)).toBeInTheDocument();
    });
  });
});
