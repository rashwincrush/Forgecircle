/**
 * GuidedTour — 10-step guided tour overlay for the sandbox.
 *
 * Each step highlights a key UI element and shows a tooltip with a description.
 * Next/Previous buttons navigate between steps.
 * Progress indicator shows "Step X of 10".
 *
 * Steps:
 *   1. Welcome
 *   2. Dashboard
 *   3. Directory
 *   4. Jobs
 *   5. Events
 *   6. Mentorship
 *   7. Groups
 *   8. Analytics
 *   9. Settings
 *  10. End
 *
 * On complete: calls onComplete (which shows SessionEndScreen).
 *
 * Test IDs: guided-tour, tour-step-N (1-10), tour-next, tour-prev, tour-skip
 */

import React from 'react';

const TOUR_STEPS = [
  {
    title: 'Welcome to your sandbox!',
    body: 'This is the real ForgeCircle product with seeded data. You have 15 minutes to explore freely. I\'ll guide you through the highlights — but feel free to click around.',
    feature: 'dashboard',
  },
  {
    title: 'Dashboard',
    body: 'Your dashboard gives you an overview of alumni engagement, upcoming events, job postings, and mentorship activity — all in one place.',
    feature: 'dashboard',
  },
  {
    title: 'Alumni Directory',
    body: 'Browse 50 pre-loaded alumni profiles. Search, filter, and view detailed profiles. This is exactly what your directory will look like after you import your data.',
    feature: 'directory',
  },
  {
    title: 'Jobs',
    body: 'Alumni can post jobs, students can apply. Track applications and match alumni to openings. Great for placement cells and career services.',
    feature: 'jobs',
  },
  {
    title: 'Events',
    body: 'Create and manage alumni events, reunions, and placement drives. Track RSVPs, send reminders, and measure attendance.',
    feature: 'events',
  },
  {
    title: 'Mentorship',
    body: 'Connect alumni mentors with current students. Track sessions, gather feedback, and build a mentorship culture at your institution.',
    feature: 'mentorship',
  },
  {
    title: 'Groups',
    body: 'Create alumni groups based on graduation year, department, or interests. Foster community and targeted engagement.',
    feature: 'groups',
  },
  {
    title: 'Analytics',
    body: 'Track engagement metrics, alumni ROI, placement outcomes, and more. Data-driven decisions for your institution.',
    feature: 'analytics',
  },
  {
    title: 'Settings',
    body: 'Configure your institution profile, branding, languages, and integrations. Full control over your alumni platform.',
    feature: 'settings',
  },
  {
    title: 'Tour Complete!',
    body: 'You\'ve seen the key features of ForgeCircle. Your sandbox data will be deleted when the session ends. Ready to get started with full access?',
    feature: 'end',
  },
];

export default function GuidedTour({
  step,
  totalSteps = 10,
  onNext,
  onPrev,
  onSkip,
  onComplete,
  onNavigateFeature,
}) {
  const current = TOUR_STEPS[step] || TOUR_STEPS[0];
  const isLastStep = step >= totalSteps - 1;
  const isFirstStep = step === 0;
  const stepNumber = step + 1;

  const handleNext = () => {
    if (current.feature && onNavigateFeature && current.feature !== 'end') {
      onNavigateFeature(current.feature);
    }

    if (isLastStep) {
      onComplete?.();
    } else {
      onNext?.();
    }
  };

  const handlePrev = () => {
    if (!isFirstStep) {
      onPrev?.();
    }
  };

  return (
    <div data-testid="guided-tour" className="fixed bottom-6 right-6 z-50 max-w-sm">
      {/* Hidden step indicators for test IDs */}
      {TOUR_STEPS.map((_, i) => (
        <span
          key={i}
          data-testid={`tour-step-${i + 1}`}
          className="sr-only"
          aria-hidden={i !== step}
        >
          {i === step ? 'active' : 'inactive'}
        </span>
      ))}

      <div className="rounded-2xl bg-white shadow-2xl border border-gray-200 overflow-hidden">
        {/* Header */}
        <div className="bg-blue-600 px-5 py-3 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <span className="text-white text-sm font-semibold">
              Step {stepNumber} of {totalSteps}
            </span>
          </div>
          <button
            data-testid="tour-skip"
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
            style={{ width: `${(stepNumber / totalSteps) * 100}%` }}
          />
        </div>

        {/* Content */}
        <div className="p-5">
          <h3 className="text-lg font-bold text-gray-900 mb-2">{current.title}</h3>
          <p className="text-sm text-gray-600 mb-4">{current.body}</p>

          {/* Step indicators (dots) */}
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
                data-testid="tour-prev"
                onClick={handlePrev}
                className="text-sm text-gray-500 hover:text-gray-700"
              >
                ← Previous
              </button>
            ) : (
              <span />
            )}
            <button
              data-testid="tour-next"
              onClick={handleNext}
              className="rounded-lg bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700 transition-colors"
            >
              {isLastStep ? 'Finish →' : 'Next →'}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
