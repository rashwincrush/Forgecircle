import React from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRightIcon,
  SparklesIcon,
  BriefcaseIcon,
  UserGroupIcon,
  CalendarIcon,
  ChatBubbleLeftRightIcon,
  AcademicCapIcon,
  ChartBarIcon,
} from '@heroicons/react/24/outline';
import { PRODUCT_NAME, PRODUCT_TAGLINE } from '../../constants/branding';
import Logo from '../common/Logo';

// ─────────────────────────────────────────────────────────────────────────────
// Compact in-app landing — public marketing lives at the Next.js landing site.
// This page is a clean entry point with login/signup + sandbox CTA.
// ─────────────────────────────────────────────────────────────────────────────

const QUICK_FEATURES = [
  { icon: UserGroupIcon, label: 'Alumni Directory' },
  { icon: BriefcaseIcon, label: 'Jobs & Placements' },
  { icon: AcademicCapIcon, label: 'Mentorship' },
  { icon: CalendarIcon, label: 'Events & Chapters' },
  { icon: ChatBubbleLeftRightIcon, label: 'Messaging' },
  { icon: ChartBarIcon, label: 'Analytics' },
];

const LANDING_SITE_URL = 'https://forgecircle.in';

export default function LandingPage() {
  return (
    <div className="min-h-screen bg-gradient-to-b from-ocean-50 via-white to-white">
      {/* ─── Header ─── */}
      <header className="relative z-10">
        <nav className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8" aria-label="Top">
          <div className="flex items-center justify-between h-16 lg:h-20">
            <Link to="/" className="flex items-center" aria-label={`${PRODUCT_NAME} home`}>
              <Logo />
            </Link>
            <div className="flex items-center gap-3">
              <a
                href={`${LANDING_SITE_URL}/pricing`}
                target="_blank"
                rel="noopener noreferrer"
                className="hidden sm:inline-flex text-sm font-semibold text-gray-600 hover:text-ocean-700"
              >
                Pricing
              </a>
              <Link
                to="/login"
                className="text-sm font-semibold text-gray-700 hover:text-ocean-700 px-4 py-2 rounded-lg hover:bg-ocean-50 transition-colors"
              >
                Sign In
              </Link>
              <Link
                to="/register"
                className="inline-flex items-center gap-1 text-sm font-semibold text-white bg-ocean-600 px-5 py-2.5 rounded-lg hover:bg-ocean-700 shadow-sm transition-all"
              >
                Get Started
                <ArrowRightIcon className="w-4 h-4" />
              </Link>
            </div>
          </div>
        </nav>
      </header>

      {/* ─── Hero ─── */}
      <main id="main-content" className="relative">
        <section className="relative overflow-hidden pt-12 pb-20 lg:pt-20 lg:pb-32">
          {/* Decorative background */}
          <div className="absolute inset-0 pointer-events-none">
            <div className="absolute top-0 right-0 -translate-y-1/4 translate-x-1/4 w-[600px] h-[600px] bg-ocean-200/30 rounded-full blur-3xl" />
            <div className="absolute bottom-0 left-0 translate-y-1/4 -translate-x-1/4 w-[500px] h-[500px] bg-ocean-200/20 rounded-full blur-3xl" />
          </div>

          <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid lg:grid-cols-2 gap-12 lg:gap-16 items-center">
              {/* Left — headline + CTAs */}
              <div className="text-center lg:text-left">
                <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-ocean-100 shadow-sm text-ocean-700 text-sm font-medium mb-6">
                  <SparklesIcon className="w-4 h-4" />
                  <span>Explore the platform in 15 minutes — no signup required</span>
                </div>

                <h1 className="text-4xl md:text-5xl lg:text-6xl font-bold text-gray-900 tracking-tight leading-[1.1]">
                  The network that{' '}
                  <span className="text-ocean-600">never graduates</span>.
                </h1>
                <p className="mt-6 text-lg md:text-xl text-gray-600 leading-relaxed max-w-2xl mx-auto lg:mx-0">
                  {PRODUCT_TAGLINE} {PRODUCT_NAME} connects students, alumni, and institutions with
                  jobs, mentorship, events, groups, and giving — all in one verified community.
                </p>

                <div className="mt-8 flex flex-col sm:flex-row items-center justify-center lg:justify-start gap-4">
                  <Link
                    to="/explore"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-gradient-to-r from-purple-600 to-blue-600 rounded-xl hover:from-purple-700 hover:to-blue-700 shadow-lg shadow-purple-600/20 transition-all"
                  >
                    <SparklesIcon className="w-5 h-5" />
                    Explore ForgeCircle
                    <span className="text-xs bg-white/20 rounded-full px-2 py-0.5">15 min</span>
                  </Link>
                  <Link
                    to="/register"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-ocean-600 rounded-xl hover:bg-ocean-700 shadow-lg shadow-ocean-600/20 transition-all"
                  >
                    Join Free
                    <ArrowRightIcon className="w-5 h-5" />
                  </Link>
                </div>

                <p className="mt-4 text-sm text-gray-500">
                  Already have an account?{' '}
                  <Link to="/login" className="font-semibold text-ocean-700 hover:text-ocean-800">
                    Sign in
                  </Link>
                </p>
              </div>

              {/* Right — feature grid */}
              <div className="grid grid-cols-2 sm:grid-cols-3 gap-4">
                {QUICK_FEATURES.map((feature) => {
                  const Icon = feature.icon;
                  return (
                    <div
                      key={feature.label}
                      className="flex flex-col items-center gap-3 p-5 bg-white rounded-2xl border border-gray-100 shadow-sm hover:shadow-md hover:border-ocean-200 transition-all"
                    >
                      <div className="w-12 h-12 rounded-xl bg-ocean-50 flex items-center justify-center">
                        <Icon className="w-6 h-6 text-ocean-700" />
                      </div>
                      <span className="text-sm font-semibold text-gray-700 text-center">
                        {feature.label}
                      </span>
                    </div>
                  );
                })}
              </div>
            </div>
          </div>
        </section>

        {/* ─── Packages strip ─── */}
        <section className="py-12 bg-ocean-50/50 border-y border-ocean-100">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid sm:grid-cols-3 gap-6 text-center">
              <div>
                <div className="text-2xl font-bold text-gray-900">Alumni Connect</div>
                <div className="text-sm text-gray-500 mt-1">Free — up to 500 alumni</div>
              </div>
              <div className="sm:border-x sm:border-ocean-200">
                <div className="text-2xl font-bold text-gray-900">Placements</div>
                <div className="text-sm text-gray-500 mt-1">₹4,900/mo — up to 2,000 students</div>
              </div>
              <div>
                <div className="text-2xl font-bold text-gray-900">Complete Campus</div>
                <div className="text-sm text-gray-500 mt-1">Custom — everything included</div>
              </div>
            </div>
            <div className="text-center mt-6">
              <a
                href={`${LANDING_SITE_URL}/pricing`}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-sm font-semibold text-ocean-700 hover:text-ocean-800"
              >
                See full pricing details
                <ArrowRightIcon className="w-4 h-4" />
              </a>
            </div>
          </div>
        </section>

        {/* ─── Footer ─── */}
        <footer className="py-8 bg-white border-t border-gray-100">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
              <div className="flex items-center gap-2">
                <Logo />
              </div>
              <div className="flex items-center gap-6 text-sm text-gray-500">
                <a
                  href={LANDING_SITE_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="hover:text-ocean-700"
                >
                  Marketing Site
                </a>
                <Link to="/login" className="hover:text-ocean-700">
                  Sign In
                </Link>
                <Link to="/explore" className="hover:text-ocean-700">
                  Explore
                </Link>
                <a
                  href="mailto:connect@forgecircle.in"
                  className="hover:text-ocean-700"
                >
                  Contact
                </a>
              </div>
            </div>
            <p className="mt-4 text-center text-xs text-gray-400">
              © {new Date().getFullYear()} {PRODUCT_NAME}. All rights reserved.
            </p>
          </div>
        </footer>
      </main>
    </div>
  );
}
