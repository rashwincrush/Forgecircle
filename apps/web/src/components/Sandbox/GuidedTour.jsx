/**
 * GuidedTour — 10-step guided tour overlay for the sandbox.
 *
 * Each step highlights a feature and provides context.
 * Steps navigate the user through the key features:
 *   1. Welcome (dashboard)
 *   2. Alumni Directory
 *   3. Data Isolation proof
 *   4. Events
 *   5. Jobs
 *   6. Mentorship
 *   7. Language Switcher
 *   8. Role Switcher
 *   9. Data Export
 *  10. Security & Trust panel
 */

import React from 'react';

const TOUR_STEPS = [
  {
    title: 'Welcome to your sandbox!',
    body: 'This is the real ForgeCircle product with seeded data. You have 15 minutes to explore freely. I\'ll guide you through the highlights — but feel free to click around.',
    action: 'Start the tour',
    feature: 'dashboard',
  },
  {
    title: 'Alumni Directory',
    body: '50 alumni profiles are pre-loaded. Click any profile to see details. This is exactly what your alumni directory will look like after you import your data.',
    action: 'View directory',
    feature: 'directory',
  },
  {
    title: 'Your data is isolated',
    body: 'See the green box below? That\'s proof that Row-Level Security (RLS) ensures no other institution can see your alumni data. This is built into every plan.',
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
    body: 'Try the platform in Hindi, Tamil, Bengali, or Arabic. Use the language dropdown in the top bar. 22 Indian languages supported — aligned with NEP 2020.',
    action: 'Try a language',
    feature: 'dashboard',
  },
  {
    title: 'Role Switcher',
    body: 'See the platform from different perspectives. Switch between Institute Owner, Alumni Coordinator, Faculty, Alumni, and Student views using the dropdown in the top bar.',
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
    body: 'Click the lock icon in the top bar to see our security details: encryption, compliance, data retention, and sub-processors. Full DPA available on request.',
    action: 'Finish tour',
    feature: 'dashboard',
  },
];

export default function GuidedTour({
  step,
  totalSteps,
  onNext,
  onSkip,
  onComplete,
  onNavigateFeature,
  onOpenSecurity,
  onSwitchLanguage,
  onSwitchRole,
}) {
  const current = TOUR_STEPS[step] || TOUR_STEPS[0];
  const isLastStep = step >= totalSteps - 1;
  const isFirstStep = step === 0;

  const handleNext = () => {
    // Navigate to the feature for this step
    if (current.feature && onNavigateFeature) {
      onNavigateFeature(current.feature);
    }

    // Special actions for specific steps
    if (step === 6 && onSwitchLanguage) onSwitchLanguage();
    if (step === 7 && onSwitchRole) onSwitchRole();
    if (step === 9 && onOpenSecurity) onOpenSecurity();

    if (isLastStep) {
      onComplete();
    } else {
      onNext();
    }
  };

  return (
    <div className="fixed bottom-6 right-6 z-50 max-w-sm">
      <div className="rounded-2xl bg-white shadow-2xl border border-gray-200 overflow-hidden">
        {/* Header */}
        <div className="bg-blue-600 px-5 py-3 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <span className="text-white text-sm font-semibold">
              Tour Step {step + 1} of {totalSteps}
            </span>
          </div>
          <button
            onClick={onSkip}
            className="text-white/80 hover:text-white text-xs font-medium"
          >
            Skip tour ✕
          </button>
        </div>

        {/* Progress bar */}
        <div className="h-1 bg-gray-100">
          <div
            className="h-full bg-blue-600 transition-all duration-300"
            style={{ width: `${((step + 1) / totalSteps) * 100}%` }}
          />
        </div>

        {/* Content */}
        <div className="p-5">
          <h3 className="text-lg font-bold text-gray-900 mb-2">{current.title}</h3>
          <p className="text-sm text-gray-600 mb-4">{current.body}</p>

          {/* Step indicators */}
          <div className="flex gap-1 mb-4">
            {Array.from({ length: totalSteps }).map((_, i) => (
              <div
                key={i}
                className={`h-1.5 rounded-full transition-all ${
                  i === step
                    ? 'w-6 bg-blue-600'
                    : i < step
                      ? 'w-1.5 bg-blue-300'
                      : 'w-1.5 bg-gray-200'
                }`}
              />
            ))}
          </div>

          {/* Actions */}
          <div className="flex items-center justify-between">
            {!isFirstStep ? (
              <button
                onClick={() => onNext(step - 1)}
                className="text-sm text-gray-500 hover:text-gray-700"
              >
                ← Back
              </button>
            ) : (
              <span />
            )}
            <button
              onClick={handleNext}
              className="rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700 transition-colors"
            >
              {isLastStep ? 'Finish & explore →' : `${current.action} →`}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
