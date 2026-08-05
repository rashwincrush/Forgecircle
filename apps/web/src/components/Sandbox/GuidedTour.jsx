/**
 * GuidedTour — V3-styled floating tour overlay.
 * Uses sandbox-tour classes from sandbox-v3.css.
 * Monochrome design matching the real V3 dashboard.
 */

import React from 'react';
import './sandbox-v3.css';

const TOUR_STEPS = [
  {
    title: 'Welcome to your sandbox!',
    body: 'This is a fully interactive ForgeCircle sandbox with realistic sample data for your discipline. You have 15 minutes to explore freely. I\'ll guide you through the highlights — but feel free to click around.',
    action: 'Start the tour',
    feature: 'dashboard',
  },
  {
    title: 'Alumni Directory',
    body: 'Alumni profiles are pre-loaded with realistic sample data for your discipline. Click any profile to see details. This is exactly what your alumni directory will look like after you import your data.',
    action: 'View directory',
    feature: 'directory',
  },
  {
    title: 'Your data is isolated',
    body: 'See the callout below? That\'s proof that Row-Level Security (RLS) ensures no other institution can see your alumni data. This is built into every plan.',
    action: 'Got it',
    feature: 'directory',
  },
  {
    title: 'Events & Reunions',
    body: 'Create and manage alumni events. Track RSVPs, send reminders, and measure attendance. All included in the base plan.',
    action: 'View events',
    feature: 'events',
  },
  {
    title: 'Job Board',
    body: 'Alumni can post jobs, students can apply. Track applications and match alumni to openings. Great for placement cells.',
    action: 'View jobs',
    feature: 'jobs',
  },
  {
    title: 'Mentorship Program',
    body: 'Connect alumni mentors with current students. Track sessions, gather feedback, and build a mentorship culture.',
    action: 'View mentorship',
    feature: 'mentorship',
  },
  {
    title: 'Language Switcher',
    body: 'Try the platform in Hindi, Tamil, Bengali, or Arabic. Use the language dropdown in the top bar. 22 Indian languages supported on paid plans — aligned with NEP 2020.',
    action: 'Try a language',
    feature: 'dashboard',
  },
  {
    title: 'Role Switcher',
    body: 'See the platform from different perspectives. Switch between Institute Owner, Program Admin, Placement Officer, Alumni, Student, and Employer views using the dropdown in the top bar.',
    action: 'Try a role',
    feature: 'dashboard',
  },
  {
    title: 'Data Export — Proof, not claims',
    body: 'Your data is YOUR data. Export alumni, events, and jobs to CSV right now — no fee, no ticket, no waiting. Full API access included in every plan.',
    action: 'Try export',
    feature: 'export',
  },
  {
    title: 'Security & Trust',
    body: 'Click the shield icon in the top bar to see our security details: encryption, compliance, data retention, and sub-processors. Full DPA available on request.',
    action: 'Finish tour',
    feature: 'dashboard',
  },
];

export default function GuidedTour({
  step,
  totalSteps,
  onNext,
  onBack,
  onSkip,
  onComplete,
  onNavigateFeature,
  onOpenSecurity,
  onSwitchLanguage,
  onSwitchRole,
}) {
  const total = totalSteps || TOUR_STEPS.length;
  const current = TOUR_STEPS[step] || TOUR_STEPS[0];
  const isLastStep = step >= total - 1;
  const isFirstStep = step === 0;

  const handleNext = () => {
    if (current.feature && onNavigateFeature) {
      onNavigateFeature(current.feature);
    }
    if (step === 6 && onSwitchLanguage) onSwitchLanguage();
    if (step === 7 && onSwitchRole) onSwitchRole();
    if (step === 9 && onOpenSecurity) onOpenSecurity();

    if (isLastStep) {
      onComplete();
    } else {
      onNext();
    }
  };

  const handleBack = () => {
    if (onBack) {
      onBack();
    } else if (step > 0) {
      onNext(step - 1);
    }
  };

  return (
    <div className="sandbox-tour">
      {/* Header */}
      <div className="sandbox-tour-header">
        <span className="sandbox-tour-title">Tour Step {step + 1} of {total}</span>
        <button onClick={onSkip} className="sandbox-tour-skip">Skip tour ✕</button>
      </div>

      {/* Progress bar */}
      <div className="sandbox-tour-progress">
        <div
          className="sandbox-tour-progress-bar"
          style={{ width: `${((step + 1) / total) * 100}%` }}
        />
      </div>

      {/* Content */}
      <div className="sandbox-tour-body">
        <h3>{current.title}</h3>
        <p>{current.body}</p>

        {/* Step indicators */}
        <div className="sandbox-tour-dots">
          {Array.from({ length: total }).map((_, i) => (
            <div
              key={i}
              className={`sandbox-tour-dot ${i === step ? 'active' : i < step ? 'done' : ''}`}
              style={i !== step ? { width: '6px' } : {}}
            />
          ))}
        </div>

        {/* Actions */}
        <div className="sandbox-tour-actions">
          {!isFirstStep ? (
            <button onClick={handleBack} className="sandbox-tour-back">
              ← Back
            </button>
          ) : (
            <span />
          )}
          <button onClick={handleNext} className="sandbox-btn sandbox-btn-primary">
            {isLastStep ? 'Finish & explore →' : `${current.action} →`}
          </button>
        </div>
      </div>
    </div>
  );
}
