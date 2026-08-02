/**
 * ExplorePage — Landing page for the "Explore ForgeCircle" sandbox.
 *
 * This is the entry point for prospective institutional clients to start
 * a 15-minute guided sandbox exploration of the real product.
 *
 * Features:
 *   - Hero section: "Explore ForgeCircle in 15 minutes"
 *   - Subtext explaining the sandbox
 *   - CTA button: "Start Exploring" → opens LeadForm
 *   - Trust badges: "No credit card", "15-minute session", "Real sample data"
 *   - Feature preview cards: 3 cards showing Jobs, Events, Mentorship modules
 *
 * Public page (no auth required).
 *
 * Test IDs: explore-page, explore-hero, explore-cta, explore-trust-badges,
 *           explore-feature-cards
 */

import React, { useState, lazy, Suspense } from 'react';

const LeadForm = lazy(() => import('./LeadForm'));

const TRUST_BADGES = [
  { icon: '🚫', label: 'No credit card' },
  { icon: '⏱️', label: '15-minute session' },
  { icon: '📊', label: 'Real sample data' },
];

const FEATURE_CARDS = [
  {
    icon: '💼',
    title: 'Jobs',
    description: 'Post jobs, track applications, and match alumni with openings.',
  },
  {
    icon: '📅',
    title: 'Events',
    description: 'Create and manage alumni events, reunions, and placement drives.',
  },
  {
    icon: '🤝',
    title: 'Mentorship',
    description: 'Connect alumni mentors with current students and track sessions.',
  },
];

export default function ExplorePage() {
  const [showForm, setShowForm] = useState(false);

  const handleStartExploring = () => {
    setShowForm(true);
    setTimeout(() => {
      document.getElementById('lead-form-section')?.scrollIntoView({
        behavior: 'smooth',
        block: 'start',
      });
    }, 100);
  };

  return (
    <div data-testid="explore-page" className="min-h-screen bg-gradient-to-b from-slate-50 to-white">
      {/* Header */}
      <header className="border-b border-gray-200 bg-white/80 backdrop-blur-sm sticky top-0 z-50">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
              FC
            </div>
            <span className="font-semibold text-gray-900">ForgeCircle</span>
          </div>
          <a
            href="/login"
            className="text-sm font-medium text-gray-600 hover:text-gray-900 transition-colors"
          >
            Sign in →
          </a>
        </div>
      </header>

      {/* Hero Section */}
      <section data-testid="explore-hero" className="max-w-4xl mx-auto px-4 sm:px-6 pt-16 pb-12 text-center">
        <div className="inline-flex items-center gap-2 rounded-full bg-blue-50 border border-blue-200 px-4 py-1.5 mb-6">
          <span className="text-xs font-semibold text-blue-700 uppercase tracking-wide">
            Explore ForgeCircle
          </span>
        </div>
        <h1 className="text-4xl sm:text-5xl font-bold text-gray-900 leading-tight mb-4">
          Explore ForgeCircle in 15 minutes
        </h1>
        <p className="text-lg text-gray-600 max-w-2xl mx-auto mb-8">
          See how alumni networks, placement drives, and mentorship programs work —
          with real sample data. No signup required.
        </p>

        {/* CTA Button */}
        <button
          data-testid="explore-cta"
          onClick={handleStartExploring}
          className="rounded-xl bg-blue-600 px-8 py-3.5 text-base font-semibold text-white hover:bg-blue-700 transition-colors shadow-lg shadow-blue-600/20"
        >
          Start Exploring →
        </button>

        {/* Trust Badges */}
        <div
          data-testid="explore-trust-badges"
          className="flex flex-wrap items-center justify-center gap-3 mt-8"
        >
          {TRUST_BADGES.map((badge) => (
            <div
              key={badge.label}
              className="flex items-center gap-2 rounded-lg border border-gray-200 bg-white px-4 py-2 shadow-sm"
            >
              <span className="text-lg">{badge.icon}</span>
              <span className="text-sm font-medium text-gray-700">{badge.label}</span>
            </div>
          ))}
        </div>
      </section>

      {/* Feature Preview Cards */}
      <section data-testid="explore-feature-cards" className="max-w-5xl mx-auto px-4 sm:px-6 pb-16">
        <h2 className="text-2xl font-bold text-gray-900 text-center mb-2">
          What you'll explore
        </h2>
        <p className="text-gray-600 text-center mb-8">
          A guided tour of the real product — not a curated demo
        </p>
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-6">
          {FEATURE_CARDS.map((card) => (
            <div
              key={card.title}
              className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm hover:shadow-md transition-shadow"
            >
              <span className="text-3xl mb-3 block">{card.icon}</span>
              <h3 className="font-semibold text-gray-900 mb-1">{card.title}</h3>
              <p className="text-sm text-gray-600">{card.description}</p>
            </div>
          ))}
        </div>
      </section>

      {/* Lead Form Section */}
      {showForm && (
        <section id="lead-form-section" className="max-w-2xl mx-auto px-4 sm:px-6 pb-16">
          <Suspense
            fallback={
              <div className="flex items-center justify-center py-20">
                <div className="spinner spinner-lg" aria-hidden="true" />
              </div>
            }
          >
            <LeadForm onBack={() => setShowForm(false)} />
          </Suspense>
        </section>
      )}

      {/* Footer */}
      <footer className="border-t border-gray-200 bg-white py-8">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 text-center">
          <p className="text-sm text-gray-500">
            ForgeCircle — Alumni Engagement Platform for Educational Institutions
          </p>
        </div>
      </footer>
    </div>
  );
}
