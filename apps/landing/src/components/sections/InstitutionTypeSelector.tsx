'use client'

import { useState } from 'react'
import { Check, ArrowRight, Cog, Stethoscope, TrendingUp, Scale, BookOpen, Anchor, AlertCircle, Sparkles } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { institutions } from '@/lib/gtm-landing-data'

const iconMap: Record<string, React.ElementType> = {
  Cog: Cog,
  Stethoscope: Stethoscope,
  TrendingUp: TrendingUp,
  Scale: Scale,
  BookOpen: BookOpen,
  Anchor: Anchor,
}

export default function InstitutionTypeSelector() {
  const [active, setActive] = useState(0)
  const current = institutions[active]

  return (
    <section className="py-20 lg:py-28 bg-gray-50 relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Heading */}
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white text-gray-700 text-sm font-medium mb-6 border border-gray-200 shadow-sm">
              For every discipline
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              Built for your type of institution
            </h2>
            <p className="text-lg text-gray-600">
              Engineering, medical, management, law, arts, or maritime — ForgeCircle adapts to your discipline.
              Select your institution type to see relevant stats and features.
            </p>
          </div>
        </FadeIn>

        {/* Institution type tabs */}
        <FadeIn animation="fadeUp" delay={100}>
          <div className="flex flex-wrap justify-center gap-2 mb-12">
            {institutions.map((inst, i) => (
              <button
                key={inst.key}
                onClick={() => setActive(i)}
                className={`inline-flex items-center gap-2 px-5 py-3 rounded-xl text-sm font-semibold transition-all ${
                  active === i
                    ? 'bg-gray-900 text-white shadow-md shadow-gray-900/20'
                    : 'bg-white text-gray-600 hover:bg-gray-50 border border-gray-200 shadow-sm'
                }`}
              >
                <span className="text-lg">{(() => { const Icon = iconMap[inst.icon]; return <Icon className="w-5 h-5" /> })()}</span>
                {inst.label}
              </button>
            ))}
          </div>
        </FadeIn>

        {/* Active institution content */}
        <div key={current.key} className="space-y-8 animate-[fadeIn_0.3s_ease-out]">
            {/* Tagline */}
            <p className="text-center text-xl font-semibold text-gray-900">
              {current.tagline}
            </p>

            {/* Stats grid */}
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
              {current.stats.map((stat, i) => (
                <div key={i} className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm text-center">
                  <div className="text-3xl font-bold text-gray-900">{stat.value}</div>
                  <div className="text-sm text-gray-500 mt-1">{stat.label}</div>
                </div>
              ))}
            </div>

            {/* Two-column: pain points + features */}
            <div className="grid lg:grid-cols-2 gap-6">
              {/* Pain points */}
              <div className="bg-white rounded-2xl p-8 border border-gray-100 shadow-sm">
                <h3 className="font-bold text-gray-900 mb-4 flex items-center gap-2">
                  <AlertCircle className="w-5 h-5 text-gray-500" />
                  Challenges we solve
                </h3>
                <ul className="space-y-3">
                  {current.painPoints.map((pain, i) => (
                    <li key={i} className="flex items-start gap-3 text-sm text-gray-600">
                      <span className="flex-shrink-0 w-1.5 h-1.5 rounded-full bg-gray-900 mt-2" />
                      {pain}
                    </li>
                  ))}
                </ul>
              </div>

              {/* Features */}
              <div className="bg-white rounded-2xl p-8 border border-gray-100 shadow-sm">
                <h3 className="font-bold text-gray-900 mb-4 flex items-center gap-2">
                  <Sparkles className="w-5 h-5 text-gray-700" />
                  Features for {current.label.toLowerCase()}
                </h3>
                <ul className="space-y-3">
                  {current.features.map((feature) => (
                    <li key={feature} className="flex items-start gap-3 text-sm text-gray-700">
                      <span className="flex-shrink-0 w-5 h-5 rounded-full bg-gray-200 flex items-center justify-center mt-0.5">
                        <Check className="w-3.5 h-3.5 text-gray-900" />
                      </span>
                      {feature}
                    </li>
                  ))}
                </ul>
              </div>
            </div>

            {/* Testimonials */}
            <div className="grid gap-4">
              {current.testimonials.map((t, i) => (
                <div key={i} className="bg-white rounded-2xl p-6 border border-gray-100 shadow-sm">
                  <blockquote className="text-lg text-gray-700 leading-relaxed mb-4">
                    &ldquo;{t.quote}&rdquo;
                  </blockquote>
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-full bg-gray-900 flex items-center justify-center text-white font-bold text-sm">
                      {t.initials}
                    </div>
                    <div>
                      <div className="font-semibold text-gray-900 text-sm">{t.name}</div>
                      <div className="text-xs text-gray-500">{t.role}</div>
                    </div>
                  </div>
                </div>
              ))}
            </div>

            {/* Accreditation badges */}
            <div className="flex flex-wrap items-center justify-center gap-3">
              <span className="text-sm text-gray-400">Accreditation-ready:</span>
              {current.accreditationBadges.map((badge) => (
                <div
                  key={badge}
                  className="px-4 py-2 rounded-lg bg-gray-50 border border-gray-200 text-sm font-semibold text-gray-700"
                >
                  {badge}
                </div>
              ))}
            </div>
          </div>
      </div>
    </section>
  )
}
