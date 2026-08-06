/**
 * @fileoverview Job Portal tier access enforcement hook
 * Enforces pricing-tier gates for job portal features.
 * Reads from useFeatureFlags and useAuth profile plan/tier.
 *
 * Tiers:
 * - Starter (free): browse jobs, apply, bookmarks, my applications
 * - Plus ($9/mo): job alerts, priority alerts, offer letters, alumni job leads
 * - Enterprise (custom): AI job assistant, employer posting (if approved)
 * - Add-Ons: AI Pack (AI assistant), Employer Pro (employer features)
 *
 * NOTE: This is FRONTEND-ONLY enforcement. Backend RPCs must ALSO enforce tier
 * via RLS / RPC ownership checks to prevent bypass.
 */

import { useMemo } from 'react';
import { useFeatureFlagChecker } from './useFeatureFlag';
import { useCanAccessFeature } from './useFeatureAccess';
import { useAuth } from '../contexts/AuthContext';

const TIER_ORDER = { starter: 0, alumni_connect: 0, plus: 1, placements: 1, enterprise: 2, complete_campus: 2 };

function tierValue(tier) {
  return TIER_ORDER[tier?.toLowerCase()] ?? TIER_ORDER.starter;
}

export function useJobTierAccess() {
  const isEnabled = useFeatureFlagChecker();
  const { profile } = useAuth();

  // Phase 6: per-feature unified access checks (fallback to legacy if RPC errors)
  const { isEnabled: jobsEnabled, isLoading: jobsLoading } = useCanAccessFeature('jobs_enabled');
  const { isEnabled: jobReferralsEnabled, isLoading: jobReferralsLoading } = useCanAccessFeature('job_referrals_enabled');
  const { isEnabled: jobAtsEnabled, isLoading: jobAtsLoading } = useCanAccessFeature('job_ats_enabled');
  const { isEnabled: applicationsEnabled, isLoading: applicationsLoading } = useCanAccessFeature('job_applications_enabled');
  const { isEnabled: alertsEnabled, isLoading: alertsLoading } = useCanAccessFeature('job_alerts_enabled');
  const { isEnabled: priorityAlertsEnabled, isLoading: priorityAlertsLoading } = useCanAccessFeature('priority_job_alerts_enabled');
  const { isEnabled: offerLettersEnabled, isLoading: offerLettersLoading } = useCanAccessFeature('offer_letters_enabled');
  const { isEnabled: alumniLeadsEnabled, isLoading: alumniLeadsLoading } = useCanAccessFeature('alumni_job_leads_enabled');
  const { isEnabled: employerJobsEnabled, isLoading: employerJobsLoading } = useCanAccessFeature('employer_jobs_enabled');
  const { isEnabled: aiAssistantEnabled, isLoading: aiAssistantLoading } = useCanAccessFeature('ai_features_enabled');

  const userTier = profile?.plan || profile?.tier || 'starter';
  const userTierValue = tierValue(userTier);

  const isLoading = useMemo(() => (
    jobsLoading
    || jobReferralsLoading
    || jobAtsLoading
    || applicationsLoading
    || alertsLoading
    || priorityAlertsLoading
    || offerLettersLoading
    || alumniLeadsLoading
    || employerJobsLoading
    || aiAssistantLoading
  ), [
    jobsLoading,
    jobReferralsLoading,
    jobAtsLoading,
    applicationsLoading,
    alertsLoading,
    priorityAlertsLoading,
    offerLettersLoading,
    alumniLeadsLoading,
    employerJobsLoading,
    aiAssistantLoading,
  ]);

  return useMemo(() => ({
    // Phase 6: flags gated by unified can_access_feature() (legacy fallback preserved)
    isLoading,
    jobsEnabled: jobsEnabled && isEnabled('jobs_enabled'),
    jobReferralsEnabled: jobReferralsEnabled && isEnabled('job_referrals_enabled'),
    jobAtsEnabled: jobAtsEnabled && isEnabled('job_ats_enabled'),
    jobApplicationsEnabled: applicationsEnabled && isEnabled('job_applications_enabled'),
    jobAlertsEnabled: alertsEnabled && isEnabled('job_alerts_enabled'),
    priorityJobAlertsEnabled: priorityAlertsEnabled && isEnabled('priority_job_alerts_enabled'),
    offerLettersEnabled: offerLettersEnabled && isEnabled('offer_letters_enabled'),
    alumniJobLeadsEnabled: alumniLeadsEnabled && isEnabled('alumni_job_leads_enabled'),
    employerJobsEnabled: employerJobsEnabled && isEnabled('employer_jobs_enabled'),
    aiJobAssistantEnabled: aiAssistantEnabled && isEnabled('ai_features_enabled'),

    // Tier checks — tier gating removed 2026-07-08. Feature flags are the single source of truth.
    // canApplyToJobs now checks job_applications_enabled (Employer Portal add-on or higher packages)
    canBrowseJobs: true,
    canApplyToJobs: applicationsEnabled && isEnabled('job_applications_enabled'),
    canBookmarkJobs: true,
    canUseJobAlerts: alertsEnabled && isEnabled('job_alerts_enabled'),
    canUsePriorityAlerts: priorityAlertsEnabled && isEnabled('priority_job_alerts_enabled'),
    canUseOfferLetters: offerLettersEnabled && isEnabled('offer_letters_enabled'),
    canPostAlumniJobLead: alumniLeadsEnabled && isEnabled('alumni_job_leads_enabled'),
    canPostEmployerJob: employerJobsEnabled && isEnabled('employer_jobs_enabled'),
    canUseAiJobAssistant: aiAssistantEnabled && isEnabled('ai_features_enabled'),

    // Phase 6 dual-mode helpers (job portal referral vs ATS) — used by dual-mode UI gates.
    canAccessAlumniJobReferrals: jobReferralsEnabled && isEnabled('job_referrals_enabled'),
    canAccessEmployerAtsJobs: jobAtsEnabled && isEnabled('job_ats_enabled'),

    // Helpers
    userTier,
    userTierValue,
  }), [
    isEnabled,
    isLoading,
    jobsEnabled,
    jobReferralsEnabled,
    jobAtsEnabled,
    applicationsEnabled,
    alertsEnabled,
    priorityAlertsEnabled,
    offerLettersEnabled,
    alumniLeadsEnabled,
    employerJobsEnabled,
    aiAssistantEnabled,
    userTier,
    userTierValue,
  ]);
}
