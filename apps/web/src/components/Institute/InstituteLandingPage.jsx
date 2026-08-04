/**
 * InstituteLandingPage — public-facing landing page for each institute.
 *
 * Renders dynamically based on:
 *   1. Template pack (discipline) → discipline-specific content, stats, testimonials
 *   2. Package (alumni_connect, placements, complete_campus) → which feature sections show
 *   3. Institute branding (logo, colors, name) from tenants table
 *
 * Route: /institute/:slug  OR  resolved via subdomain (iitd.forgecircle.in)
 */

import React, { useState, useEffect, useCallback } from 'react';
import { Link, useParams } from 'react-router-dom';
import {
  ArrowRightIcon,
  SparklesIcon,
  CheckCircleIcon,
  ChevronDownIcon,
  EnvelopeIcon,
  PhoneIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { resolveInstituteSlug } from '../../utils/instituteSubdomain';
import {
  FEATURE_SECTIONS,
  getFeatureSections,
  getDisciplineContent,
  getPackageConfig,
} from '../../data/instituteLandingData';
import Logo from '../common/Logo';
import { PRODUCT_NAME } from '../../constants/branding';

export default function InstituteLandingPage() {
  const params = useParams();
  const slug = params.slug || resolveInstituteSlug();

  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [institute, setInstitute] = useState(null);
  const [discipline, setDiscipline] = useState('generic');
  const [featureKeys, setFeatureKeys] = useState([]);
  const [openFaq, setOpenFaq] = useState(0);

  const fetchInstituteData = useCallback(async () => {
    if (!slug) {
      setError('No institute specified');
      setLoading(false);
      return;
    }

    try {
      // Fetch tenant by slug
      const { data: tenant, error: tenantError } = await supabase
        .from('tenants')
        .select('id, slug, name, domain, logo_url, primary_color, plan, status, settings')
        .eq('slug', slug)
        .eq('is_active', true)
        .single();

      if (tenantError || !tenant) {
        setError('Institute not found');
        setLoading(false);
        return;
      }

      // Try to get discipline from tenant settings first (works without auth)
      if (tenant.settings?.discipline) {
        setDiscipline(tenant.settings.discipline);
      }

      // Try to fetch template pack for this tenant (may fail with RLS on public pages)
      try {
        const { data: packData } = await supabase
          .from('tenant_template_packs')
          .select('discipline')
          .eq('tenant_id', tenant.id)
          .order('applied_at', { ascending: false })
          .limit(1)
          .single();

        if (packData?.discipline) {
          setDiscipline(packData.discipline);
        }
      } catch {
        // RLS may block this for anon users — fall back to settings.discipline
      }

      // Try to fetch feature keys via tenant_entitlements (most accurate, may fail with RLS)
      let resolvedFeatureKeys = [];
      try {
        const { data: entitlements } = await supabase
          .from('tenant_entitlements')
          .select('feature_key')
          .eq('tenant_id', tenant.id)
          .eq('is_enabled', true);

        if (entitlements && entitlements.length > 0) {
          resolvedFeatureKeys = entitlements.map((e) => e.feature_key);
        }
      } catch {
        // RLS may block this for anon users
      }

      // Fallback: try package_features table
      if (resolvedFeatureKeys.length === 0) {
        try {
          const { data: pkgFeatures } = await supabase
            .from('package_features')
            .select('feature_key')
            .eq('package_id', tenant.plan);

          if (pkgFeatures && pkgFeatures.length > 0) {
            resolvedFeatureKeys = pkgFeatures.map((f) => f.feature_key);
          }
        } catch {
          // Table may not exist or RLS may block — use default features
        }
      }

      // If we still have no feature keys, show all features (better UX than blank page)
      if (resolvedFeatureKeys.length === 0) {
        resolvedFeatureKeys = FEATURE_SECTIONS.map((s) => s.featureKey);
      }

      setFeatureKeys(resolvedFeatureKeys);
      setInstitute(tenant);
      setLoading(false);
    } catch (err) {
      logger.error('InstituteLandingPage fetch failed', err);
      setError('Failed to load institute data');
      setLoading(false);
    }
  }, [slug]);

  useEffect(() => {
    fetchInstituteData();
  }, [fetchInstituteData]);

  // ─── Loading state ───
  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="text-center">
          <div className="w-12 h-12 mx-auto mb-4 rounded-full border-4 border-gray-200 border-t-teal-500 animate-spin" />
          <p className="text-gray-500">Loading institute page…</p>
        </div>
      </div>
    );
  }

  // ─── Error state ───
  if (error) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="text-center max-w-md">
          <h1 className="text-2xl font-bold text-gray-900 mb-2">Institute Not Found</h1>
          <p className="text-gray-500 mb-6">{error}</p>
          <Link to="/" className="inline-flex items-center gap-2 text-teal-600 font-semibold">
            <ArrowRightIcon className="w-4 h-4 rotate-180" />
            Back to {PRODUCT_NAME}
          </Link>
        </div>
      </div>
    );
  }

  // ─── Render ───
  const pkgConfig = getPackageConfig(institute?.plan);
  const disciplineContent = getDisciplineContent(discipline);
  const sections = getFeatureSections(featureKeys);
  const primaryColor = institute?.primary_color || pkgConfig.accentColor;

  const faqs = [
    {
      q: `How do I join the ${institute?.name} alumni network?`,
      a: 'Click "Join the Community" above, create your profile with your graduation year and department, and verify your email. You\'ll be connected to your batchmates and the broader alumni community within minutes.',
    },
    {
      q: 'Is there a mobile app?',
      a: 'Yes! ForgeCircle is available on both iOS and Android. Once you create an account, you can download the app and log in with the same credentials.',
    },
    {
      q: 'Can I control my privacy?',
      a: 'Absolutely. You have granular privacy controls — choose what information is public, what is visible to your institution, and what is private. You can change these settings at any time.',
    },
    {
      q: 'How is this different from LinkedIn?',
      a: `${PRODUCT_NAME} is built specifically for ${institute?.name} — your community lives under your institution's brand, with education-matched job recommendations, structured mentorship, and admin-verified profiles. LinkedIn is generic and individual-focused.`,
    },
  ];

  const heroBg = `linear-gradient(135deg, ${primaryColor} 0%, ${primaryColor}dd 50%, ${primaryColor}aa 100%)`;
  const ctaBg = `linear-gradient(135deg, ${primaryColor} 0%, ${primaryColor}dd 100%)`;

  return (
    <div className="min-h-screen bg-white" style={{ '--institute-primary': primaryColor }}>
      {/* ─── Header ─── */}
      <header className="sticky top-0 z-50 bg-white/80 backdrop-blur-lg border-b border-gray-100">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-16">
            <div className="flex items-center gap-3">
              {institute?.logo_url ? (
                <img src={institute.logo_url} alt={institute.name} className="h-8 w-auto" />
              ) : (
                <div
                  className="h-10 w-10 rounded-lg flex items-center justify-center text-white font-bold text-lg"
                  style={{ backgroundColor: primaryColor }}
                >
                  {institute?.name?.charAt(0) || 'I'}
                </div>
              )}
              <div>
                <div className="font-bold text-gray-900 text-sm">{institute?.name}</div>
                <div className="text-xs text-gray-500">{pkgConfig.tagline}</div>
              </div>
            </div>
            <div className="flex items-center gap-3">
              <Link
                to="/login"
                className="text-sm font-semibold text-gray-700 hover:text-gray-900 px-4 py-2 rounded-lg hover:bg-gray-50"
              >
                Sign In
              </Link>
              <Link
                to="/register"
                className="inline-flex items-center gap-1 text-sm font-semibold text-white px-5 py-2.5 rounded-lg shadow-sm transition-all"
                style={{ backgroundColor: primaryColor }}
              >
                Join Now
                <ArrowRightIcon className="w-4 h-4" />
              </Link>
            </div>
          </div>
        </div>
      </header>

      <main id="main-content">
        {/* ─── Hero ─── */}
        <section
          className="relative overflow-hidden py-20 lg:py-32"
          style={{ background: heroBg }}
        >
          {/* Decorative orbs */}
          <div className="absolute top-0 right-0 w-96 h-96 bg-white/5 rounded-full blur-3xl -translate-y-1/2 translate-x-1/2" />
          <div className="absolute bottom-0 left-0 w-72 h-72 bg-white/5 rounded-full blur-3xl translate-y-1/2 -translate-x-1/2" />

          <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white/10 text-white text-sm font-medium mb-6 backdrop-blur-sm">
              <SparklesIcon className="w-4 h-4" />
              {disciplineContent.heroBadge}
            </div>

            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6 leading-tight">
              {pkgConfig.heroHeadline}
            </h1>
            <p className="text-xl text-white/90 max-w-2xl mx-auto mb-10">
              {pkgConfig.heroSub}
            </p>

            <div className="flex flex-col sm:flex-row gap-4 justify-center">
              <Link
                to="/register"
                className="inline-flex items-center justify-center gap-2 px-8 py-4 bg-white font-bold rounded-xl shadow-xl transition-all hover:scale-105"
                style={{ color: primaryColor }}
              >
                Join the Community
                <ArrowRightIcon className="w-5 h-5" />
              </Link>
              <Link
                to="/login"
                className="inline-flex items-center justify-center gap-2 px-8 py-4 bg-white/10 text-white font-semibold rounded-xl border border-white/20 backdrop-blur-sm hover:bg-white/20 transition-all"
              >
                Sign In
              </Link>
            </div>
          </div>
        </section>

        {/* ─── Stats ─── */}
        <section className="py-16 bg-gray-50 border-y border-gray-100">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-8">
              {disciplineContent.stats.map((stat, i) => (
                <div key={i} className="text-center">
                  <div className="text-4xl font-bold" style={{ color: primaryColor }}>
                    {stat.value}
                  </div>
                  <div className="text-sm text-gray-500 mt-1">{stat.label}</div>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Features ─── */}
        <section className="py-20 lg:py-28">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="text-center max-w-3xl mx-auto mb-16">
              <h2 className="text-4xl font-bold text-gray-900 mb-4">
                Everything your community needs
              </h2>
              <p className="text-lg text-gray-600">
                {institute?.name} uses {PRODUCT_NAME} to connect students, alumni, and recruiters
                with {pkgConfig.name}.
              </p>
            </div>

            <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-6">
              {sections.map((section) => {
                const Icon = section.icon;
                return (
                  <div
                    key={section.featureKey}
                    className="group p-6 bg-white rounded-2xl border border-gray-100 shadow-sm hover:shadow-lg hover:border-gray-200 transition-all"
                  >
                    <div
                      className={`w-12 h-12 rounded-xl bg-gradient-to-br ${section.gradient} flex items-center justify-center mb-4`}
                    >
                      <Icon className="w-6 h-6 text-white" />
                    </div>
                    <h3 className="text-lg font-bold text-gray-900 mb-2">{section.title}</h3>
                    <p className="text-sm text-gray-600 leading-relaxed">{section.description}</p>
                  </div>
                );
              })}
            </div>
          </div>
        </section>

        {/* ─── Testimonials ─── */}
        {disciplineContent.testimonials.length > 0 && (
          <section className="py-20 lg:py-28 bg-gray-50">
            <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
              <h2 className="text-3xl font-bold text-gray-900 text-center mb-12">
                What institutions say
              </h2>
              <div className="grid gap-6">
                {disciplineContent.testimonials.map((t, i) => (
                  <div key={i} className="bg-white rounded-2xl p-8 shadow-sm border border-gray-100">
                    <blockquote className="text-lg text-gray-700 leading-relaxed mb-6">
                      "{t.quote}"
                    </blockquote>
                    <div className="flex items-center gap-3">
                      <div
                        className="w-12 h-12 rounded-full flex items-center justify-center text-white font-bold"
                        style={{ backgroundColor: primaryColor }}
                      >
                        {t.initials}
                      </div>
                      <div>
                        <div className="font-semibold text-gray-900">{t.name}</div>
                        <div className="text-sm text-gray-500">{t.role}</div>
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </section>
        )}

        {/* ─── Accreditation badges ─── */}
        {disciplineContent.accreditationBadges.length > 0 && (
          <section className="py-12 bg-white border-y border-gray-100">
            <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
              <div className="flex flex-wrap items-center justify-center gap-6">
                <span className="text-sm text-gray-400">Accreditation-ready:</span>
                {disciplineContent.accreditationBadges.map((badge) => (
                  <div
                    key={badge}
                    className="px-4 py-2 rounded-lg bg-gray-50 border border-gray-200 text-sm font-semibold text-gray-700"
                  >
                    {badge}
                  </div>
                ))}
              </div>
            </div>
          </section>
        )}

        {/* ─── FAQ ─── */}
        <section className="py-20 lg:py-28">
          <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
            <h2 className="text-3xl font-bold text-gray-900 text-center mb-12">
              Frequently asked questions
            </h2>
            <div className="space-y-4">
              {faqs.map((faq, i) => (
                <div key={i} className="border border-gray-200 rounded-xl overflow-hidden">
                  <button
                    onClick={() => setOpenFaq(openFaq === i ? -1 : i)}
                    className="w-full flex items-center justify-between p-5 text-left hover:bg-gray-50 transition-colors"
                    aria-expanded={openFaq === i}
                  >
                    <span className="font-semibold text-gray-900">{faq.q}</span>
                    <ChevronDownIcon
                      className={`w-5 h-5 text-gray-400 transition-transform ${
                        openFaq === i ? 'rotate-180' : ''
                      }`}
                    />
                  </button>
                  {openFaq === i && (
                    <div className="px-5 pb-5 text-gray-600 leading-relaxed">{faq.a}</div>
                  )}
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Final CTA ─── */}
        <section
          className="py-20"
          style={{ background: ctaBg }}
        >
          <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
            <h2 className="text-4xl font-bold text-white mb-4">
              Ready to join {institute?.name}?
            </h2>
            <p className="text-xl text-white/90 mb-8">
              Create your profile in 5 minutes. Connect with your batchmates, mentors, and opportunities.
            </p>
            <Link
              to="/register"
              className="inline-flex items-center justify-center gap-2 px-8 py-4 bg-white font-bold rounded-xl shadow-xl transition-all hover:scale-105"
              style={{ color: primaryColor }}
            >
              Create Your Profile
              <ArrowRightIcon className="w-5 h-5" />
            </Link>
          </div>
        </section>
      </main>

      {/* ─── Footer ─── */}
      <footer className="py-8 bg-gray-900 text-gray-400">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              {institute?.logo_url ? (
                <img src={institute.logo_url} alt={institute.name} className="h-6 w-auto brightness-0 invert opacity-80" />
              ) : (
                <span className="text-sm font-semibold text-gray-300">{institute?.name}</span>
              )}
              <span className="text-xs">powered by {PRODUCT_NAME}</span>
            </div>
            <div className="flex items-center gap-6 text-sm">
              <Link to="/login" className="hover:text-white">Sign In</Link>
              <Link to="/register" className="hover:text-white">Register</Link>
              <a href="https://forgecircle.in" className="hover:text-white">forgecircle.in</a>
            </div>
          </div>
          <p className="mt-4 text-center text-xs text-gray-600">
            © {new Date().getFullYear()} {institute?.name}. All rights reserved.
          </p>
        </div>
      </footer>
    </div>
  );
}
