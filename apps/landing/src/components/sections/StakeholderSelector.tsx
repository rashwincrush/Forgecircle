'use client'

import { useState } from 'react'
import { ArrowRight, Check, Building2, Users, Briefcase, GraduationCap, Heart, AlertCircle, Sparkles } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { stakeholders } from '@/lib/gtm-landing-data'

const iconMap: Record<string, React.ElementType> = {
  Building: Building2,
  Users: Users,
  Briefcase: Briefcase,
  GraduationCap: GraduationCap,
  Heart: Heart,
}

export default function StakeholderSelector() {
  const [active, setActive] = useState(0)
  const current = stakeholders[active]

  return (
    <section className="py-20 lg:py-28 bg-white relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        {/* Section heading */}
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-medium mb-6 border border-gray-200">
              For everyone
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              Who are you?
            </h2>
            <p className="text-lg text-gray-600">
              ForgeCircle speaks to everyone in your institution — from the principal to the first-year student.
              Select your role to see what ForgeCircle does for you.
            </p>
          </div>
        </FadeIn>

        {/* Stakeholder tabs */}
        <FadeIn animation="fadeUp" delay={100}>
          <div className="flex flex-wrap justify-center gap-2 mb-12">
            {stakeholders.map((s, i) => (
              <button
                key={s.key}
                onClick={() => setActive(i)}
                className={`inline-flex items-center gap-2 px-5 py-3 rounded-xl text-sm font-semibold transition-all ${
                  active === i
                    ? 'bg-gray-900 text-white shadow-md shadow-gray-900/20'
                    : 'bg-white text-gray-600 hover:bg-gray-50 border border-gray-200 shadow-sm'
                }`}
              >
                <span className="text-lg">{(() => { const Icon = iconMap[s.icon]; return <Icon className="w-5 h-5" /> })()}</span>
                {s.label}
              </button>
            ))}
          </div>
        </FadeIn>

        {/* Active stakeholder content */}
        <div key={current.key} className="grid lg:grid-cols-2 gap-12 items-center animate-[fadeIn_0.3s_ease-out]">
            {/* Left — pain point + value prop */}
            <div className="space-y-6">
              <h3 className="text-3xl sm:text-4xl font-bold text-gray-900 leading-tight font-serif">
                {current.headline}
              </h3>
              <p className="text-lg text-gray-600 leading-relaxed">
                {current.subheadline}
              </p>

              {/* Pain point */}
              <div className="p-5 rounded-xl bg-gray-100 border border-gray-200">
                <div className="flex items-start gap-3">
                  <AlertCircle className="w-6 h-6 text-gray-500 flex-shrink-0" />
                  <div>
                    <div className="font-semibold text-gray-900 text-sm mb-1">The problem today</div>
                    <p className="text-sm text-gray-600">{current.painPoint}</p>
                  </div>
                </div>
              </div>

              {/* Value prop */}
              <div className="p-5 rounded-xl bg-gray-100 border border-gray-300">
                <div className="flex items-start gap-3">
                  <Sparkles className="w-6 h-6 text-gray-700 flex-shrink-0" />
                  <div>
                    <div className="font-semibold text-gray-900 text-sm mb-1">With ForgeCircle</div>
                    <p className="text-sm text-gray-900">{current.valueProp}</p>
                  </div>
                </div>
              </div>

              <a
                href="/explore"
                className="group inline-flex items-center gap-2 px-6 py-3.5 bg-gray-900 text-white font-bold rounded-xl hover:bg-gray-800 shadow-md shadow-gray-900/20 transition-all"
              >
                {current.cta}
                <ArrowRight className="w-5 h-5 group-hover:translate-x-1 transition-transform" />
              </a>
            </div>

            {/* Right — feature checklist */}
            <div className="bg-white rounded-2xl p-8 border border-gray-100 shadow-sm">
              <h4 className="font-bold text-gray-900 mb-6 text-lg">
                What you get:
              </h4>
              <ul className="space-y-4">
                {current.features.map((feature) => (
                  <li key={feature} className="flex items-start gap-3">
                    <span className="flex-shrink-0 w-6 h-6 rounded-full bg-gray-200 flex items-center justify-center mt-0.5">
                      <Check className="w-4 h-4 text-gray-900" />
                    </span>
                    <span className="text-gray-700 font-medium">{feature}</span>
                  </li>
                ))}
              </ul>
            </div>
          </div>
      </div>
    </section>
  )
}
