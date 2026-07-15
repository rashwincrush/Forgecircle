/**
 * @fileoverview Integration tests for OnboardingWizard component
 *
 * QA-007 (P2) — Over-Mocking Remediation
 *
 * This file complements OnboardingWizard.test.js by using REAL step components
 * instead of mocking them. This verifies that the wizard correctly renders and
 * orchestrates the actual step components, not just mock stubs.
 *
 * Essential mocks only:
 *   - supabase (network calls to backend)
 *   - useNavigate (router)
 *   - toast (side effects)
 *   - AuthContext (heavy cascading dependencies)
 *   - useAcademicsCatalog (data-fetching hook used by Step2; returns empty
 *     catalog to avoid complex supabase query mocking while still exercising
 *     the real Step2 component rendering)
 *
 * NOT mocked (real implementations used):
 *   - All step components (OnboardingStep1Welcome, OnboardingStep2Basics, etc.)
 *   - utils/roles.js (getRoleHomePath — pure function)
 *   - utils/logger.js (pure utility)
 *   - localStorage (real browser API, jsdom-provided)
 *
 * Personas: @QAEngineer + @FrontendEngineer
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';

// ─── Essential mocks only ────────────────────────────────────────────────────

const mockNavigate = jest.fn();
jest.mock('react-router-dom', () => ({
  ...jest.requireActual('react-router-dom'),
  useNavigate: () => mockNavigate,
}));

// Supabase mock — network calls
const mockSupabaseResult = {
  auth: {
    getUser: jest.fn(),
    getSession: jest.fn(() => Promise.resolve({ data: { session: { access_token: 'mock-token' } } })),
  },
  from: jest.fn(),
  rpc: jest.fn(),
};

jest.mock('../../../utils/supabase', () => ({
  supabase: mockSupabaseResult,
}));

// Toast mock — side effects
jest.mock('react-hot-toast', () => ({
  success: jest.fn(),
  error: jest.fn(),
}));

// AuthContext mock — heavy cascading deps justify mocking
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    profile: { role: 'alumni' },
    user: { id: 'test-user-id' },
  }),
}));

// useAcademicsCatalog mock — data-fetching hook used by Step2's DegreeSelect/
// DepartmentSelect. Returns empty catalog so the real Step2 component renders
// without complex supabase query chaining, while still exercising real
// component rendering and form logic.
jest.mock('../../../hooks/useAcademicsCatalog', () => ({
  useAcademicsCatalog: () => ({
    degrees: [],
    groups: [],
    loading: false,
    error: undefined,
    getDepartments: () => [],
  }),
}));

// ─── Supabase mock helper ────────────────────────────────────────────────────

function setupSupabaseMock(role = 'alumni') {
  mockSupabaseResult.auth.getUser.mockResolvedValue({
    data: { user: { id: 'test-user-id' } },
  });

  const chain = {
    select: jest.fn(() => chain),
    eq: jest.fn(() => chain),
    single: jest.fn(() => Promise.resolve({ data: { role }, error: null })),
    update: jest.fn(() => ({
      eq: jest.fn(() => Promise.resolve({ error: null })),
    })),
    upsert: jest.fn(() => Promise.resolve({ error: null })),
  };

  mockSupabaseResult.from.mockReturnValue(chain);
  mockSupabaseResult.rpc.mockReturnValue({
    eq: jest.fn(() => ({
      single: jest.fn(() => Promise.resolve({ data: null, error: null })),
    })),
  });
}

// ─── Lazy import (real step components, NOT mocked) ──────────────────────────

let OnboardingWizard;
beforeAll(async () => {
  const mod = await import('../OnboardingWizard');
  OnboardingWizard = mod.default;
});

const STORAGE_KEY = 'onboarding_state';

const renderWizard = () => {
  return render(
    <MemoryRouter>
      <OnboardingWizard />
    </MemoryRouter>
  );
};

// ─── Tests ────────────────────────────────────────────────────────────────────

describe('OnboardingWizard — Integration (real step components)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    localStorage.removeItem(STORAGE_KEY);
    setupSupabaseMock('alumni');
  });

  afterEach(() => {
    localStorage.removeItem(STORAGE_KEY);
  });

  test('renders real Step1 (Welcome) with role selection buttons on initial load', async () => {
    renderWizard();
    await waitFor(() => {
      // Real Step1 renders "Welcome to ForgeCircle" heading
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });
    // Real Step1 renders role selection buttons for each role
    expect(screen.getByText('Alumni')).toBeInTheDocument();
    expect(screen.getByText('Student')).toBeInTheDocument();
    expect(screen.getByText('Employer')).toBeInTheDocument();
    expect(screen.getByText('Mentor')).toBeInTheDocument();
    expect(screen.getByText('Placement Officer')).toBeInTheDocument();
  });

  test('real Step1 Continue button is disabled until a role is selected', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });

    // Continue button should be disabled initially (no role selected)
    const continueBtn = screen.getByText('Continue');
    expect(continueBtn).toBeDisabled();

    // Select a role
    fireEvent.click(screen.getByText('Alumni'));

    // Continue button should now be enabled
    await waitFor(() => {
      expect(continueBtn).not.toBeDisabled();
    });
  });

  test('real Step1 → Step2 navigation: selecting role and clicking Continue advances', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });

    // Select alumni role and continue
    fireEvent.click(screen.getByText('Alumni'));
    fireEvent.click(screen.getByText('Continue'));

    // Should advance to Step 2 (real OnboardingStep2Basics)
    await waitFor(() => {
      expect(screen.getByText('Step 2 of 5')).toBeInTheDocument();
    });
  });

  test('real progress bar updates correctly across steps', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Step 1 of 5')).toBeInTheDocument();
    });
    expect(screen.getByText('20%')).toBeInTheDocument();

    // Select role and advance
    fireEvent.click(screen.getByText('Alumni'));
    fireEvent.click(screen.getByText('Continue'));

    await waitFor(() => {
      expect(screen.getByText('Step 2 of 5')).toBeInTheDocument();
    });
    expect(screen.getByText('40%')).toBeInTheDocument();
  });

  test('real Back button navigates from Step 2 back to Step 1', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });

    // Advance to step 2
    fireEvent.click(screen.getByText('Alumni'));
    fireEvent.click(screen.getByText('Continue'));
    await waitFor(() => {
      expect(screen.getByText('Step 2 of 5')).toBeInTheDocument();
    });

    // Click Back (wizard-level back button)
    fireEvent.click(screen.getByText('← Back'));

    // Should be back on step 1
    await waitFor(() => {
      expect(screen.getByText('Step 1 of 5')).toBeInTheDocument();
    });
  });

  test('real Complete Later button triggers skip with real getRoleHomePath', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });

    fireEvent.click(screen.getByText('Complete Later'));

    await waitFor(() => {
      // Real getRoleHomePath('alumni') = '/alumni-dashboard'
      expect(mockNavigate).toHaveBeenCalledWith('/alumni-dashboard');
    });
  });

  test('real localStorage persistence: advancing step saves to localStorage', async () => {
    renderWizard();
    await waitFor(() => {
      expect(screen.getByText('Welcome to ForgeCircle')).toBeInTheDocument();
    });

    // Advance to step 2
    fireEvent.click(screen.getByText('Alumni'));
    fireEvent.click(screen.getByText('Continue'));
    await waitFor(() => {
      expect(screen.getByText('Step 2 of 5')).toBeInTheDocument();
    });

    // Verify real localStorage was written with real serialization
    const saved = JSON.parse(localStorage.getItem(STORAGE_KEY));
    expect(saved).toBeDefined();
    expect(saved.currentStep).toBe(2);
    expect(saved.formData.selectedRole).toBe('alumni');
    expect(saved.formData.roleConfirmed).toBe(true);
  });

  test('real localStorage restore: pre-saved state restores step on mount', async () => {
    localStorage.setItem(STORAGE_KEY, JSON.stringify({
      formData: { firstName: 'Restored' },
      currentStep: 2,
    }));

    renderWizard();

    await waitFor(() => {
      expect(screen.getByText('Step 2 of 5')).toBeInTheDocument();
    });
  });

  test('redirects to /login when supabase returns no user (real auth check)', async () => {
    mockSupabaseResult.auth.getUser.mockResolvedValue({
      data: { user: null },
    });

    renderWizard();
    await waitFor(() => {
      expect(mockNavigate).toHaveBeenCalledWith('/login');
    });
  });
});
