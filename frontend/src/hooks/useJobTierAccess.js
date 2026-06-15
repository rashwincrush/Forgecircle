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
import { useFeatureFlags } from './usePayments';
import { useAuth } from '../contexts/AuthContext';

const TIER_ORDER = { starter: 0, plus: 1, enterprise: 2 };

function tierValue(tier) {
  return TIER_ORDER[tier?.toLowerCase()] ?? TIER_ORDER.starter;
}

export function useJobTierAccess() {
  const { data: flags } = useFeatureFlags();
  const { profile } = useAuth();

  const userTier = profile?.plan || profile?.tier || 'starter';
  const userTierValue = tierValue(userTier);

  const hasFlag = (key) => !!flags?.[key];

  return useMemo(() => ({
    // Flags
    jobsEnabled: hasFlag('jobs_enabled'),
    jobApplicationsEnabled: hasFlag('job_applications_enabled'),
    jobAlertsEnabled: hasFlag('job_alerts_enabled'),
    priorityJobAlertsEnabled: hasFlag('priority_job_alerts_enabled'),
    offerLettersEnabled: hasFlag('offer_letters_enabled'),
    alumniJobLeadsEnabled: hasFlag('alumni_job_leads_enabled'),
    employerJobsEnabled: hasFlag('employer_jobs_enabled'),
    aiJobAssistantEnabled: hasFlag('ai_features_enabled'),

    // Tier checks (frontend gate)
    canBrowseJobs: true, // Starter+
    canApplyToJobs: true, // Starter+
    canBookmarkJobs: true, // Starter+
    canUseJobAlerts: userTierValue >= TIER_ORDER.plus && hasFlag('job_alerts_enabled'),
    canUsePriorityAlerts: userTierValue >= TIER_ORDER.plus && hasFlag('priority_job_alerts_enabled'),
    canUseOfferLetters: userTierValue >= TIER_ORDER.plus && hasFlag('offer_letters_enabled'),
    canPostAlumniJobLead: userTierValue >= TIER_ORDER.plus && hasFlag('alumni_job_leads_enabled'),
    canPostEmployerJob: hasFlag('employer_jobs_enabled'), // Employer role gate (separate from alumni tiers)
    canUseAiJobAssistant: userTierValue >= TIER_ORDER.enterprise && hasFlag('ai_features_enabled'),

    // Helpers
    userTier,
    userTierValue,
    flags: flags || {},
  }), [flags, userTier, userTierValue]);
}
