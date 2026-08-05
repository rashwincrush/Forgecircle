'use client'

import { Check, ArrowRight, Sparkles, Shield } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { pricingPackages } from '@/lib/gtm-landing-data'

export default function Pricing() {
  return (
    <section id="pricing" className="py-20 lg:py-28 bg-gray-50 relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white text-gray-700 text-sm font-medium mb-6 border border-gray-200 shadow-sm">
              Plans
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              A plan for every institution
            </h2>
            <p className="text-lg text-gray-600">
              Custom pricing based on institution size. No hidden fees. No per-alumni charges.
            </p>
          </div>
        </FadeIn>

        {/* Pricing cards */}
        <div className="grid lg:grid-cols-3 gap-8 max-w-6xl mx-auto">
          {pricingPackages.map((pkg, i) => (
            <FadeIn key={pkg.key} animation="fadeUp" delay={i * 100}>
              <div className={`relative rounded-2xl p-8 h-full flex flex-col ${
                pkg.highlighted
                  ? 'bg-gray-900 text-white shadow-lg shadow-gray-900/20 lg:scale-105 sm:scale-[1.02]'
                  : 'bg-white border border-gray-100 shadow-sm hover:shadow-md transition-shadow'
              }`}>
                {pkg.badge && (
                  <div className="absolute -top-4 left-1/2 -translate-x-1/2 px-4 py-1.5 rounded-full bg-gray-900 text-white text-xs font-bold shadow-lg whitespace-nowrap">
                    {pkg.badge}
                  </div>
                )}

                <div className="mb-6">
                  <h3 className={`text-2xl font-bold mb-2 font-serif ${pkg.highlighted ? 'text-white' : 'text-gray-900'}`}>
                    {pkg.name}
                  </h3>
                  <p className={`text-sm ${pkg.highlighted ? 'text-gray-200' : 'text-gray-500'}`}>
                    {pkg.tagline}
                  </p>
                </div>

                {/* Price — contact us */}
                <div className="mb-6">
                  <div className={`text-lg font-semibold ${pkg.highlighted ? 'text-gray-200' : 'text-gray-600'}`}>
                    Contact us for pricing
                  </div>
                  <p className={`text-sm mt-1 ${pkg.highlighted ? 'text-gray-400' : 'text-gray-500'}`}>
                    We&apos;ll respond within 24 hours
                  </p>
                </div>

                {/* Features */}
                <ul className="space-y-3 mb-8 flex-1">
                  {pkg.features.map((feature) => (
                    <li key={feature} className="flex items-start gap-3">
                      <Check className={`w-5 h-5 flex-shrink-0 mt-0.5 ${pkg.highlighted ? 'text-gray-300' : 'text-gray-900'}`} aria-hidden="true" />
                      <span className={`text-sm ${pkg.highlighted ? 'text-gray-100' : 'text-gray-700'}`}>
                        {feature}
                      </span>
                    </li>
                  ))}
                </ul>

                {/* CTA — single, clear action */}
                <a
                  href={pkg.ctaHref}
                  aria-label={`${pkg.ctaLabel} — ${pkg.name} plan`}
                  className={`group inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-xl font-bold transition-all focus:outline-2 focus:outline-offset-2 ${
                    pkg.highlighted
                      ? 'bg-white text-gray-900 hover:bg-gray-50 focus:outline-white'
                      : 'bg-gray-900 text-white hover:bg-gray-800 hover:shadow-lg shadow-gray-900/20 focus:outline-gray-900'
                  }`}
                >
                  {pkg.ctaLabel}
                  <ArrowRight className="w-5 h-5 group-hover:translate-x-1 transition-transform" aria-hidden="true" />
                </a>
              </div>
            </FadeIn>
          ))}
        </div>

        {/* Trust markers */}
        <FadeIn animation="fadeUp" delay={200}>
          <div className="flex flex-wrap items-center justify-center gap-6 mt-12">
            <div className="inline-flex items-center gap-2 text-sm text-gray-600">
              <Shield className="w-4 h-4 text-gray-900" aria-hidden="true" />
              DPDP-compliant
            </div>
            <div className="inline-flex items-center gap-2 text-sm text-gray-600">
              <Check className="w-4 h-4 text-gray-900" aria-hidden="true" />
              Trusted by launch partner institutions
            </div>
            <div className="inline-flex items-center gap-2 text-sm text-gray-600">
              <Check className="w-4 h-4 text-gray-900" aria-hidden="true" />
              5-minute onboarding
            </div>
          </div>
        </FadeIn>

        {/* Add-ons note */}
        <FadeIn animation="fadeUp" delay={300}>
          <div className="text-center mt-8">
            <p className="text-sm text-gray-500">
              <Sparkles className="w-4 h-4 inline mr-1 text-gray-900" aria-hidden="true" />
              All plans include mobile app (iOS + Android), multi-language support, and direct founder support during pilot.
            </p>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
