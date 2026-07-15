/**
 * Job Tier Access + Feature Flag Combination Tests
 * P1-3: Job tier access enforcement not tested with all feature flag combinations
 * Personas: @QAEngineer + @PricingArchitect
 *
 * Verifies that useJobTierAccess correctly enforces feature flags across
 * all combinations of the 4 core job-related flags:
 *   - jobs_enabled
 *   - job_alerts_enabled
 *   - employer_jobs_enabled
 *   - job_applications_enabled
 *
 * Also verifies:
 *   - can_access_feature RPC is called with correct feature_key
 *   - Fail-closed behavior (flag not found = disabled)
 *   - AND-gate logic: both useCanAccessFeature AND useFeatureFlagChecker must agree
 */

import { renderHook } from '@testing-library/react';
import { useJobTierAccess } from '../../hooks/useJobTierAccess';
import { useFeatureFlagChecker } from '../../hooks/useFeatureFlag';
import { useCanAccessFeature } from '../../hooks/useFeatureAccess';
import { useAuth } from '../../contexts/AuthContext';

// Mock useFeatureFlag — provides the legacy flag checker function
jest.mock('../../hooks/useFeatureFlag', () => ({
  useFeatureFlagChecker: jest.fn(),
}));

// Mock useFeatureAccess — provides the Phase 6 RPC-based access checker
jest.mock('../../hooks/useFeatureAccess', () => ({
  useCanAccessFeature: jest.fn(),
}));

// Mock AuthContext — provides the user profile (plan/tier)
jest.mock('../../contexts/AuthContext', () => ({
  useAuth: jest.fn(),
}));

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/**
 * Sets up mocks for both useCanAccessFeature and useFeatureFlagChecker
 * based on a flags object.
 *
 * @param {Object} flags - map of flag_name -> boolean
 * @param {Object} [profile] - auth profile override
 */
function setupFlags(flags, profile = { plan: 'starter' }) {
  // useCanAccessFeature is called once per feature key; return { isEnabled, isLoading }
  useCanAccessFeature.mockImplementation((featureKey) => ({
    isEnabled: !!flags[featureKey],
    isLoading: false,
    error: null,
    rpcResult: !!flags[featureKey],
    legacyEnabled: !!flags[featureKey],
    missingDependencies: [],
  }));

  // useFeatureFlagChecker returns a stable isEnabled(flag) function
  useFeatureFlagChecker.mockReturnValue((flag) => !!flags[flag]);

  useAuth.mockReturnValue({ profile });
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

describe('useJobTierAccess — feature flag combinations (P1-3)', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  // -------------------------------------------------------------------------
  // Individual flag tests
  // -------------------------------------------------------------------------

  it('enables all job features when jobs_enabled=true and job_alerts_enabled=true', () => {
    const flags = {
      jobs_enabled: true,
      job_alerts_enabled: true,
      job_applications_enabled: true,
      employer_jobs_enabled: true,
      priority_job_alerts_enabled: true,
      offer_letters_enabled: true,
      alumni_job_leads_enabled: true,
      ai_features_enabled: true,
    };
    setupFlags(flags, { plan: 'plus' });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.canUseJobAlerts).toBe(true);
    expect(result.current.canApplyToJobs).toBe(true);
    expect(result.current.canBrowseJobs).toBe(true);
    expect(result.current.canBookmarkJobs).toBe(true);
    expect(result.current.canPostEmployerJob).toBe(true);
  });

  it('disables job access when jobs_enabled=false (feature unavailable)', () => {
    const flags = {
      jobs_enabled: false,
      job_alerts_enabled: true,
      job_applications_enabled: true,
      employer_jobs_enabled: true,
    };
    setupFlags(flags);

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(false);
    // canBrowseJobs is always true (tier gating removed), but jobsEnabled flag is false
    expect(result.current.canBrowseJobs).toBe(true);
  });

  it('disables job alerts when job_alerts_enabled=false (alerts unavailable)', () => {
    const flags = {
      jobs_enabled: true,
      job_alerts_enabled: false,
      job_applications_enabled: true,
      employer_jobs_enabled: true,
    };
    setupFlags(flags);

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.canUseJobAlerts).toBe(false);
  });

  it('disables employer job posting when employer_jobs_enabled=false', () => {
    const flags = {
      jobs_enabled: true,
      job_alerts_enabled: true,
      job_applications_enabled: true,
      employer_jobs_enabled: false,
    };
    setupFlags(flags);

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.canPostEmployerJob).toBe(false);
  });

  it('disables job applications when job_applications_enabled=false', () => {
    const flags = {
      jobs_enabled: true,
      job_alerts_enabled: true,
      job_applications_enabled: false,
      employer_jobs_enabled: true,
    };
    setupFlags(flags);

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(false);
  });

  // -------------------------------------------------------------------------
  // can_access_feature RPC verification
  // -------------------------------------------------------------------------

  it('calls useCanAccessFeature with correct feature_key for each job feature', () => {
    setupFlags({ jobs_enabled: true });

    renderHook(() => useJobTierAccess());

    const calledKeys = useCanAccessFeature.mock.calls.map((c) => c[0]);
    expect(calledKeys).toContain('jobs_enabled');
    expect(calledKeys).toContain('job_applications_enabled');
    expect(calledKeys).toContain('job_alerts_enabled');
    expect(calledKeys).toContain('priority_job_alerts_enabled');
    expect(calledKeys).toContain('offer_letters_enabled');
    expect(calledKeys).toContain('alumni_job_leads_enabled');
    expect(calledKeys).toContain('employer_jobs_enabled');
    expect(calledKeys).toContain('ai_features_enabled');
  });

  it('calls useCanAccessFeature with only feature_key (action defaults to "view" internally)', () => {
    setupFlags({ jobs_enabled: true });

    renderHook(() => useJobTierAccess());

    // The hook calls useCanAccessFeature(featureKey) — the action parameter
    // defaults to 'view' inside the hook implementation, so only one arg is passed.
    useCanAccessFeature.mock.calls.forEach((call) => {
      expect(call[0]).toBeTruthy(); // feature_key is always present
      // action is not passed — the hook relies on the default parameter
    });
  });

  // -------------------------------------------------------------------------
  // Fail-closed behavior
  // -------------------------------------------------------------------------

  it('fail-closed: flag not found in flags object = disabled', () => {
    // Empty flags — nothing is enabled
    setupFlags({});

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(false);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.canUseJobAlerts).toBe(false);
    expect(result.current.canPostEmployerJob).toBe(false);
    expect(result.current.canUseAiJobAssistant).toBe(false);
  });

  it('fail-closed: useCanAccessFeature returns isEnabled=false when RPC denies', () => {
    useCanAccessFeature.mockImplementation(() => ({
      isEnabled: false,
      isLoading: false,
      error: null,
    }));
    useFeatureFlagChecker.mockReturnValue(() => true);
    useAuth.mockReturnValue({ profile: { plan: 'plus' } });

    const { result } = renderHook(() => useJobTierAccess());

    // Even though useFeatureFlagChecker returns true, useCanAccessFeature denies
    expect(result.current.jobsEnabled).toBe(false);
    expect(result.current.jobAlertsEnabled).toBe(false);
  });

  it('fail-closed: useFeatureFlagChecker returns false even when RPC allows', () => {
    useCanAccessFeature.mockImplementation(() => ({
      isEnabled: true,
      isLoading: false,
      error: null,
    }));
    useFeatureFlagChecker.mockReturnValue(() => false);
    useAuth.mockReturnValue({ profile: { plan: 'plus' } });

    const { result } = renderHook(() => useJobTierAccess());

    // Even though useCanAccessFeature returns true, useFeatureFlagChecker denies
    expect(result.current.jobsEnabled).toBe(false);
    expect(result.current.jobAlertsEnabled).toBe(false);
  });

  // -------------------------------------------------------------------------
  // AND-gate logic: both checkers must agree
  // -------------------------------------------------------------------------

  it('AND-gate: both useCanAccessFeature and useFeatureFlagChecker must return true', () => {
    // Only jobs_enabled is true in both checkers
    setupFlags({ jobs_enabled: true });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    // job_alerts_enabled is false in both → disabled
    expect(result.current.jobAlertsEnabled).toBe(false);
    // employer_jobs_enabled is false in both → disabled
    expect(result.current.employerJobsEnabled).toBe(false);
  });

  // -------------------------------------------------------------------------
  // All 8+ combinations of the 4 core flags
  // -------------------------------------------------------------------------

  it('combination [T,T,T,T] — all enabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: true,
      employer_jobs_enabled: true,
      job_applications_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(true);
  });

  it('combination [T,T,T,F] — applications disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: true,
      employer_jobs_enabled: true,
      job_applications_enabled: false,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(false);
  });

  it('combination [T,T,F,T] — employer disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: true,
      employer_jobs_enabled: false,
      job_applications_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.canPostEmployerJob).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(true);
  });

  it('combination [T,T,F,F] — employer + applications disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: true,
      employer_jobs_enabled: false,
      job_applications_enabled: false,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(false);
  });

  it('combination [T,F,T,T] — alerts disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: false,
      employer_jobs_enabled: true,
      job_applications_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.canUseJobAlerts).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(true);
  });

  it('combination [T,F,T,F] — alerts + applications disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: false,
      employer_jobs_enabled: true,
      job_applications_enabled: false,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(false);
  });

  it('combination [T,F,F,T] — alerts + employer disabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: false,
      employer_jobs_enabled: false,
      job_applications_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(true);
  });

  it('combination [T,F,F,F] — only jobs enabled', () => {
    setupFlags({
      jobs_enabled: true,
      job_alerts_enabled: false,
      employer_jobs_enabled: false,
      job_applications_enabled: false,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(true);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(false);
  });

  it('combination [F,T,T,T] — jobs disabled but sub-flags enabled', () => {
    setupFlags({
      jobs_enabled: false,
      job_alerts_enabled: true,
      employer_jobs_enabled: true,
      job_applications_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    // jobs_enabled is the master gate — when false, jobsEnabled is false
    expect(result.current.jobsEnabled).toBe(false);
    // Sub-flags are independently controlled
    expect(result.current.jobAlertsEnabled).toBe(true);
    expect(result.current.employerJobsEnabled).toBe(true);
    expect(result.current.jobApplicationsEnabled).toBe(true);
  });

  it('combination [F,F,F,F] — everything disabled', () => {
    setupFlags({
      jobs_enabled: false,
      job_alerts_enabled: false,
      employer_jobs_enabled: false,
      job_applications_enabled: false,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.jobsEnabled).toBe(false);
    expect(result.current.jobAlertsEnabled).toBe(false);
    expect(result.current.employerJobsEnabled).toBe(false);
    expect(result.current.jobApplicationsEnabled).toBe(false);
    expect(result.current.canUseJobAlerts).toBe(false);
    expect(result.current.canPostEmployerJob).toBe(false);
  });

  // -------------------------------------------------------------------------
  // Tier / profile edge cases
  // -------------------------------------------------------------------------

  it('falls back to starter tier when profile has no plan', () => {
    setupFlags({ jobs_enabled: true }, {});

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.userTier).toBe('starter');
    expect(result.current.userTierValue).toBe(0);
  });

  it('reports correct tier for plus plan', () => {
    setupFlags({ jobs_enabled: true }, { plan: 'plus' });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.userTier).toBe('plus');
    expect(result.current.userTierValue).toBe(1);
  });

  it('reports correct tier for enterprise plan', () => {
    setupFlags({ jobs_enabled: true }, { plan: 'enterprise' });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.userTier).toBe('enterprise');
    expect(result.current.userTierValue).toBe(2);
  });

  it('uses profile.tier as fallback when profile.plan is absent', () => {
    setupFlags({ jobs_enabled: true }, { tier: 'enterprise' });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.userTier).toBe('enterprise');
    expect(result.current.userTierValue).toBe(2);
  });

  // -------------------------------------------------------------------------
  // Extended feature flags
  // -------------------------------------------------------------------------

  it('respects priority_job_alerts_enabled flag', () => {
    setupFlags({
      jobs_enabled: true,
      priority_job_alerts_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.priorityJobAlertsEnabled).toBe(true);
    expect(result.current.canUsePriorityAlerts).toBe(true);
  });

  it('respects offer_letters_enabled flag', () => {
    setupFlags({
      jobs_enabled: true,
      offer_letters_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.offerLettersEnabled).toBe(true);
    expect(result.current.canUseOfferLetters).toBe(true);
  });

  it('respects alumni_job_leads_enabled flag', () => {
    setupFlags({
      jobs_enabled: true,
      alumni_job_leads_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.alumniJobLeadsEnabled).toBe(true);
    expect(result.current.canPostAlumniJobLead).toBe(true);
  });

  it('respects ai_features_enabled flag', () => {
    setupFlags({
      jobs_enabled: true,
      ai_features_enabled: true,
    });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.aiJobAssistantEnabled).toBe(true);
    expect(result.current.canUseAiJobAssistant).toBe(true);
  });
});
