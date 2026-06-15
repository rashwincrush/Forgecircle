/**
 * @fileoverview TierGate - soft enforcement component for Job Portal features
 * Shows children if the user has access; otherwise shows an upgrade prompt.
 * Does NOT block functionality — this is a frontend nudge only.
 * Backend RPCs/RLS are the real enforcement layer.
 */

import React from 'react';
import PropTypes from 'prop-types';
import { useJobTierAccess } from '../../hooks/useJobTierAccess';

export default function TierGate({ feature, children, fallback }) {
  const access = useJobTierAccess();

  const hasAccess = (() => {
    switch (feature) {
      case 'job_alerts':
        return access.canUseJobAlerts;
      case 'priority_alerts':
        return access.canUsePriorityAlerts;
      case 'offer_letters':
        return access.canUseOfferLetters;
      case 'alumni_job_leads':
        return access.canPostAlumniJobLead;
      case 'employer_jobs':
        return access.canPostEmployerJob;
      case 'ai_job_assistant':
        return access.canUseAiJobAssistant;
      default:
        return true;
    }
  })();

  if (hasAccess) {
    return <>{children}</>;
  }

  if (fallback) {
    return <>{fallback}</>;
  }

  return (
    <div className="rounded-lg border border-amber-200 bg-amber-50 p-4 text-sm text-amber-800">
      <p className="font-medium">Upgrade required</p>
      <p>This feature is available on a higher plan. Upgrade to unlock it.</p>
    </div>
  );
}

TierGate.propTypes = {
  feature: PropTypes.oneOf([
    'job_alerts',
    'priority_alerts',
    'offer_letters',
    'alumni_job_leads',
    'employer_jobs',
    'ai_job_assistant',
  ]).isRequired,
  children: PropTypes.node.isRequired,
  fallback: PropTypes.node,
};
