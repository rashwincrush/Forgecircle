'use client'

import { useState, useEffect } from 'react'
import { ArrowRight, Sparkles, Calendar, Shield, Zap, Globe, Users, Briefcase, GraduationCap, CalendarDays, MessageSquare, BarChart3 } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

export default function Hero() {
  const [showDemoModal, setShowDemoModal] = useState(false)

  useEffect(() => {
    if (!showDemoModal) return
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setShowDemoModal(false)
    }
    document.addEventListener('keydown', handleEsc)
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', handleEsc)
      document.body.style.overflow = ''
    }
  }, [showDemoModal])

  return (
    <section className="relative overflow-hidden pt-12 pb-20 lg:pt-20 lg:pb-32 bg-gradient-to-b from-gray-100 via-white to-white">
      {/* Soft decorative orbs */}
      <div className="absolute inset-0 pointer-events-none">
        <div className="absolute top-0 right-0 -translate-y-1/4 translate-x-1/4 w-[600px] h-[600px] bg-gray-300/30 rounded-full blur-3xl" />
        <div className="absolute bottom-0 left-0 translate-y-1/4 -translate-x-1/4 w-[500px] h-[500px] bg-gray-300/20 rounded-full blur-3xl" />
      </div>

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid lg:grid-cols-2 gap-12 lg:gap-16 items-center">
          {/* Left — headline + CTAs */}
          <FadeIn animation="fadeUp" duration={900}>
            <div className="text-center lg:text-left">
              <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-gray-200 shadow-sm text-gray-900 text-sm font-medium mb-6">
                <Sparkles className="w-4 h-4" />
                <span>Built for Indian universities — engineering, medical, law, management & more</span>
              </div>

              <h1 className="text-4xl md:text-5xl lg:text-6xl font-bold text-gray-900 tracking-tight leading-[1.1] font-serif">
                Every alumnus has a story.
                <br />
                <span className="text-gray-900">Yours starts here.</span>
              </h1>

              <p className="mt-6 text-lg md:text-xl text-gray-600 leading-relaxed max-w-2xl mx-auto lg:mx-0">
                The unified platform for{' '}
                <span className="text-gray-900 font-semibold">alumni engagement, campus placements, and mentorship</span>.
                Built for Indian universities. Ready in days, not months.
              </p>

              <div className="mt-8 flex flex-col sm:flex-row items-center justify-center lg:justify-start gap-4">
                <a
                  href="/explore"
                  className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-gray-900 rounded-xl hover:bg-gray-800 shadow-lg shadow-gray-900/20 transition-all"
                >
                  <Sparkles className="w-5 h-5" />
                  Explore in 15 Minutes
                  <span className="text-xs bg-white/20 rounded-full px-2 py-0.5">Free</span>
                </a>
                <button
                  onClick={() => setShowDemoModal(true)}
                  className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-gray-900 bg-white border border-gray-200 rounded-xl hover:bg-gray-50 shadow-sm transition-all"
                >
                  <Calendar className="w-5 h-5" />
                  Schedule a Demo
                </button>
              </div>

              {/* Trust signals */}
              <div className="mt-6 flex flex-wrap items-center justify-center lg:justify-start gap-4">
                <div className="inline-flex items-center gap-2 text-gray-500 text-sm">
                  <Shield className="w-4 h-4 text-gray-900" />
                  DPDP-compliant
                </div>
                <div className="inline-flex items-center gap-2 text-gray-500 text-sm">
                  <Zap className="w-4 h-4 text-gray-900" />
                  5-minute onboarding
                </div>
                <div className="inline-flex items-center gap-2 text-gray-500 text-sm">
                  <Globe className="w-4 h-4 text-gray-900" />
                  Multi-language
                </div>
              </div>

              {/* Social proof */}
              <div className="mt-6 flex items-center justify-center lg:justify-start gap-4">
                <div className="flex -space-x-3">
                  {[1, 2, 3, 4].map((i) => (
                    <div
                      key={i}
                      className="w-10 h-10 rounded-full border-2 border-white bg-gray-900 flex items-center justify-center text-white text-xs font-bold shadow-sm"
                    >
                      {['AK', 'RS', 'SP', 'MP'][i - 1]}
                    </div>
                  ))}
                </div>
                <p className="text-gray-500 text-sm">
                  <span className="text-gray-900 font-semibold">Now onboarding</span> institutions across India
                </p>
              </div>
            </div>
          </FadeIn>

          {/* Right — feature grid (like old landing) */}
          <FadeIn animation="fadeLeft" delay={300} duration={1000}>
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-4">
              {[
                { icon: Users, label: 'Alumni Directory' },
                { icon: Briefcase, label: 'Jobs & Placements' },
                { icon: GraduationCap, label: 'Mentorship' },
                { icon: CalendarDays, label: 'Events & Chapters' },
                { icon: MessageSquare, label: 'Messaging' },
                { icon: BarChart3, label: 'Analytics' },
              ].map((feature) => {
                const Icon = feature.icon;
                return (
                <div
                  key={feature.label}
                  className="flex flex-col items-center gap-3 p-5 bg-white rounded-2xl border border-gray-100 shadow-sm hover:shadow-md hover:border-gray-300 transition-all"
                >
                  <div className="w-12 h-12 rounded-xl bg-gray-100 flex items-center justify-center">
                    <Icon className="w-6 h-6 text-gray-700" />
                  </div>
                  <span className="text-sm font-semibold text-gray-700 text-center">
                    {feature.label}
                  </span>
                </div>
                );
              })}
            </div>
          </FadeIn>
        </div>
      </div>

      {/* Demo modal */}
      {showDemoModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/40 backdrop-blur-sm" onClick={() => setShowDemoModal(false)}>
          <div className="bg-white rounded-2xl p-8 max-w-md w-full shadow-2xl" onClick={(e) => e.stopPropagation()}>
            <div className="flex items-center justify-between mb-6">
              <h3 className="text-2xl font-bold text-gray-900 font-serif">Schedule a Demo</h3>
              <button onClick={() => setShowDemoModal(false)} className="text-gray-400 hover:text-gray-600">
                <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" /></svg>
              </button>
            </div>
            <p className="text-gray-600 mb-6">20-minute walkthrough. We will show you the platform, discuss your institution&apos;s needs, and set up a pilot.</p>
            <form onSubmit={async (e) => {
              e.preventDefault()
              setShowDemoModal(false)
              alert('Thank you! We will reach out within 24 hours.')
            }} className="space-y-4">
              <input name="name" type="text" required placeholder="Your name" className="w-full px-4 py-3 rounded-xl border border-gray-200 focus:border-gray-900 focus:ring-2 focus:ring-gray-900/20 outline-none" />
              <input name="email" type="email" required placeholder="Email address" className="w-full px-4 py-3 rounded-xl border border-gray-200 focus:border-gray-900 focus:ring-2 focus:ring-gray-900/20 outline-none" />
              <input name="institution" type="text" required placeholder="Institution name" className="w-full px-4 py-3 rounded-xl border border-gray-200 focus:border-gray-900 focus:ring-2 focus:ring-gray-900/20 outline-none" />
              <select name="role" required className="w-full px-4 py-3 rounded-xl border border-gray-200 focus:border-gray-900 focus:ring-2 focus:ring-gray-900/20 outline-none bg-white">
                <option value="">Your role</option>
                <option value="principal">Principal / Director</option>
                <option value="alumni_officer">Alumni Relations Officer</option>
                <option value="placement_officer">Placement Officer</option>
                <option value="faculty">Faculty Member</option>
                <option value="other">Other</option>
              </select>
              <button type="submit" className="w-full px-6 py-3.5 bg-gray-900 text-white font-bold rounded-xl hover:bg-gray-800 transition-all">
                Request Demo
              </button>
            </form>
          </div>
        </div>
      )}
    </section>
  )
}
