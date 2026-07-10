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
import { useAuth } from '../contexts/AuthContext';

const TIER_ORDER = { starter: 0, plus: 1, enterprise: 2 };

function tierValue(tier) {
  return TIER_ORDER[tier?.toLowerCase()] ?? TIER_ORDER.starter;
}

export function useJobTierAccess() {
  const isEnabled = useFeatureFlagChecker();
  const { profile } = useAuth();

  const userTier = profile?.plan || profile?.tier || 'starter';
  const userTierValue = tierValue(userTier);

  return useMemo(() => ({
    // Flags (entitlement-aware via useFeatureFlagChecker)
    jobsEnabled: isEnabled('jobs_enabled'),
    jobApplicationsEnabled: isEnabled('job_applications_enabled'),
    jobAlertsEnabled: isEnabled('job_alerts_enabled'),
    priorityJobAlertsEnabled: isEnabled('priority_job_alerts_enabled'),
    offerLettersEnabled: isEnabled('offer_letters_enabled'),
    alumniJobLeadsEnabled: isEnabled('alumni_job_leads_enabled'),
    employerJobsEnabled: isEnabled('employer_jobs_enabled'),
    aiJobAssistantEnabled: isEnabled('ai_features_enabled'),

    // Tier checks — tier gating removed 2026-07-08. All features available to all users.
    // Feature flags remain the single source of truth for enabling/disabling.
    canBrowseJobs: true,
    canApplyToJobs: true,
    canBookmarkJobs: true,
    canUseJobAlerts: isEnabled('job_alerts_enabled'),
    canUsePriorityAlerts: isEnabled('priority_job_alerts_enabled'),
    canUseOfferLetters: isEnabled('offer_letters_enabled'),
    canPostAlumniJobLead: isEnabled('alumni_job_leads_enabled'),
    canPostEmployerJob: isEnabled('employer_jobs_enabled'),
    canUseAiJobAssistant: isEnabled('ai_features_enabled'),

    // Helpers
    userTier,
    userTierValue,
  }), [isEnabled, userTier, userTierValue]);
}
