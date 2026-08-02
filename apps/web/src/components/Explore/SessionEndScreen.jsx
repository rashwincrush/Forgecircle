/**
 * SessionEndScreen — Shown when the sandbox session ends.
 *
 * Shown when:
 *   - Tour completes
 *   - Timer expires
 *   - User clicks Exit
 *
 * Sections:
 *   1. "What you explored" summary
 *   2. Crown jewels — 3 key features highlighted
 *   3. Pricing card — "Starts at ₹15,000/month"
 *   4. CTA: "Sign up for full access"
 *
 * Crown jewels:
 *   1. Alumni Directory with 10K+ profiles
 *   2. Placement Drive Management
 *   3. Mentorship Programs
 *
 * Test IDs: session-end, crown-jewels, pricing-card, signup-cta
 */

import React from 'react';
import { Link } from 'react-router-dom';

const CROWN_JEWELS = [
  {
    icon: '🎓',
    title: 'Alumni Directory',
    description: '10K+ profiles with advanced search, filtering, and segmentation.',
  },
  {
    icon: '💼',
    title: 'Placement Drive Management',
    description: 'Organize campus drives, track applications, and measure outcomes.',
  },
  {
    icon: '🤝',
    title: 'Mentorship Programs',
    description: 'Match alumni mentors with students, track sessions, and gather feedback.',
  },
];

export default function SessionEndScreen({ sessionData, leadData, onExit }) {
  return (
    <div data-testid="session-end" className="min-h-screen bg-gradient-to-b from-slate-50 to-white flex flex-col">
      {/* Header */}
      <header className="border-b border-gray-200 bg-white">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
              FC
            </div>
            <span className="font-semibold text-gray-900">ForgeCircle</span>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <div className="flex-1 max-w-5xl mx-auto px-4 sm:px-6 py-12 w-full">
        {/* Session Summary */}
        <div className="text-center mb-12">
          <div className="inline-flex items-center gap-2 rounded-full bg-green-50 border border-green-200 px-4 py-1.5 mb-4">
            <span className="text-xs font-semibold text-green-700 uppercase tracking-wide">
              Session Complete
            </span>
          </div>
          <h1 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-3">
            Thanks for exploring ForgeCircle!
          </h1>
          <p className="text-lg text-gray-600 max-w-2xl mx-auto">
            Your sandbox data has been deleted. Here's what you saw — and what's next.
          </p>
        </div>

        {/* What You Explored */}
        <div className="rounded-2xl border border-gray-200 bg-white p-6 mb-8">
          <h2 className="text-xl font-bold text-gray-900 mb-4">What you explored</h2>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">15</p>
              <p className="text-sm text-gray-500">Minutes explored</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">7</p>
              <p className="text-sm text-gray-500">Modules visited</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">100%</p>
              <p className="text-sm text-gray-500">Real product</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">0</p>
              <p className="text-sm text-gray-500">Sales calls</p>
            </div>
          </div>
        </div>

        {/* Crown Jewels */}
        <div data-testid="crown-jewels" className="rounded-2xl border border-gray-200 bg-white p-6 mb-8">
          <h2 className="text-xl font-bold text-gray-900 mb-2">Crown Jewels</h2>
          <p className="text-gray-600 mb-4">
            Key features you'll get with full access — designed for scale.
          </p>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            {CROWN_JEWELS.map((jewel) => (
              <div
                key={jewel.title}
                className="flex flex-col items-start gap-2 rounded-xl border border-gray-100 p-5 hover:border-blue-200 hover:shadow-sm transition-all"
              >
                <span className="text-3xl">{jewel.icon}</span>
                <h3 className="font-semibold text-gray-900">{jewel.title}</h3>
                <p className="text-sm text-gray-500">{jewel.description}</p>
              </div>
            ))}
          </div>
        </div>

        {/* Pricing Card */}
        <div data-testid="pricing-card" className="rounded-2xl border-2 border-blue-500 bg-white p-8 shadow-lg mb-8 max-w-2xl mx-auto">
          <div className="text-center">
            <h2 className="text-2xl font-bold text-gray-900 mb-2">Simple, Transparent Pricing</h2>
            <p className="text-gray-600 mb-6">No hidden fees. No per-seat charges. Cancel anytime.</p>
            <div className="mb-6">
              <span className="text-4xl font-bold text-gray-900">Starts at ₹15,000</span>
              <span className="text-gray-500 text-lg">/month</span>
            </div>
            <ul className="text-left max-w-md mx-auto space-y-2 mb-8">
              <li className="flex items-start gap-2 text-sm text-gray-600">
                <span className="text-green-500 flex-shrink-0">✓</span>
                <span>Unlimited alumni profiles</span>
              </li>
              <li className="flex items-start gap-2 text-sm text-gray-600">
                <span className="text-green-500 flex-shrink-0">✓</span>
                <span>All modules: Directory, Jobs, Events, Mentorship, Groups, Analytics</span>
              </li>
              <li className="flex items-start gap-2 text-sm text-gray-600">
                <span className="text-green-500 flex-shrink-0">✓</span>
                <span>22 Indian languages + international support</span>
              </li>
              <li className="flex items-start gap-2 text-sm text-gray-600">
                <span className="text-green-500 flex-shrink-0">✓</span>
                <span>CSV export & API access</span>
              </li>
              <li className="flex items-start gap-2 text-sm text-gray-600">
                <span className="text-green-500 flex-shrink-0">✓</span>
                <span>Priority support</span>
              </li>
            </ul>
            <a
              href="mailto:sales@forgecircle.com"
              className="inline-block rounded-xl border-2 border-blue-600 px-6 py-2.5 text-sm font-semibold text-blue-600 hover:bg-blue-50 transition-colors"
            >
              Talk to sales
            </a>
          </div>
        </div>

        {/* CTA: Sign up */}
        <div className="text-center">
          <Link
            data-testid="signup-cta"
            to="/register"
            className="inline-block rounded-xl bg-blue-600 px-8 py-3.5 text-base font-semibold text-white hover:bg-blue-700 transition-colors shadow-lg shadow-blue-600/20"
          >
            Start your free trial →
          </Link>
          <p className="text-sm text-gray-500 mt-4">
            Full access to all features. No credit card required to start.
          </p>
        </div>

        {/* Exit button */}
        {onExit && (
          <div className="text-center mt-8">
            <button
              onClick={onExit}
              className="text-sm text-gray-500 hover:text-gray-700 transition-colors"
            >
              Return to Explore page
            </button>
          </div>
        )}
      </div>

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
