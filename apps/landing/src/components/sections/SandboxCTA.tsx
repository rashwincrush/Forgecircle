'use client'

import { ArrowRight, Clock, Sparkles, Eye, Globe, Shield } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

export default function SandboxCTA() {
  const features = [
    { icon: Clock, label: '15-minute guided tour' },
    { icon: Eye, label: 'No signup required' },
    { icon: Globe, label: '5 languages' },
    { icon: Shield, label: 'No credit card' },
  ]

  return (
    <section className="py-20 lg:py-24 bg-gray-100/50 border-y border-gray-200 relative overflow-hidden">
      <div className="absolute top-0 right-0 w-96 h-96 bg-gray-200/40 rounded-full blur-3xl -translate-y-1/2 translate-x-1/2" />
      <div className="absolute bottom-0 left-0 w-72 h-72 bg-gray-200/30 rounded-full blur-3xl translate-y-1/2 -translate-x-1/2" />

      <div className="relative max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
        <FadeIn animation="fadeUp">
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-gray-200 shadow-sm text-gray-900 text-sm font-medium mb-6">
            <Sparkles className="w-4 h-4" />
            New: Self-serve sandbox explorer
          </div>

          <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-6 leading-tight font-serif">
            See ForgeCircle in action.
            <br />
            <span className="text-gray-900">In 15 minutes. No strings.</span>
          </h2>

          <p className="text-lg text-gray-600 max-w-2xl mx-auto mb-10">
            Explore the full platform with sample data across 5 disciplines. Switch roles, try features,
            see how it works for your institution — all without creating an account.
          </p>

          {/* Feature pills */}
          <div className="flex flex-wrap justify-center gap-3 mb-10">
            {features.map((f) => (
              <div
                key={f.label}
                className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white text-gray-700 text-sm font-medium border border-gray-200 shadow-sm"
              >
                <f.icon className="w-4 h-4 text-gray-900" />
                {f.label}
              </div>
            ))}
          </div>

          {/* CTA buttons */}
          <div className="flex flex-col sm:flex-row gap-4 justify-center">
            <a
              href="/explore"
              className="group inline-flex items-center justify-center px-8 py-4 bg-gray-900 text-white font-bold rounded-xl hover:bg-gray-800 shadow-lg shadow-gray-900/20 transition-all"
            >
              <Sparkles className="w-5 h-5 mr-2" />
              Explore Now — Free
              <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
            </a>
            <a
              href="#pricing"
              className="inline-flex items-center justify-center px-8 py-4 bg-white text-gray-900 font-semibold rounded-xl hover:bg-gray-50 border border-gray-200 shadow-sm transition-all"
            >
              View Plans
            </a>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
