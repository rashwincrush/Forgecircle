'use client'

import { useState, useEffect } from 'react'
import { Check, X, ChevronRight } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

export default function WhyForgecircle() {
  const [showComparison, setShowComparison] = useState(false)

  // Escape key + body scroll lock for modal
  useEffect(() => {
    if (!showComparison) return
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setShowComparison(false)
    }
    document.addEventListener('keydown', handleEsc)
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', handleEsc)
      document.body.style.overflow = ''
    }
  }, [showComparison])

  const comparisons = [
    { feature: 'Purpose-built for universities', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'One unified platform', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Real-time engagement tracking', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Admin tools included', forgecircle: true, linkedin: false, facebook: false, manual: true },
    { feature: 'India-specific features', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Pilot deployment with launch partner', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Direct founder support', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Job portal with education-matched recommendations (free)', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'AI Career Fit analysis (Enterprise)', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Mentorship program management', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Event & chapter coordination', forgecircle: true, linkedin: false, facebook: true, manual: false },
  ]

  const advantages = [
    {
      title: 'Institution-Focused',
      description: 'Unlike LinkedIn which is individual-focused, Forgecircle is built around your institution\'s brand and community identity.',
    },
    {
      title: 'Unified Ecosystem',
      description: 'One platform for jobs, mentorship, events, directory, and messaging. No more juggling multiple tools and systems.',
    },
    {
      title: 'Admin Control',
      description: 'Full visibility and control over your alumni community. Track engagement, manage content, and measure impact.',
    },
    {
      title: 'India-Ready',
      description: 'Designed for Indian universities with features like regional chapters, local compliance, and India-based support.',
    },
    {
      title: 'Pilot Stage',
      description: 'Currently piloting with a launch partner institution. Early partners get hands-on implementation support and the opportunity to shape the product roadmap.',
    },
    {
      title: 'Direct Support',
      description: 'Personalized onboarding with direct founder access. Email and phone support during pilot stage, with response within 24 hours.',
    },
  ]

  return (
    <section className="py-24 bg-gray-50 relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-indigo-50 text-indigo-700 text-sm font-semibold mb-4 border border-indigo-100">
              Why Us
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Why Indian Universities Choose Forgecircle
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              Unlike generic platforms, Forgecircle is specifically designed for the unique needs of Indian higher education institutions.
            </p>
          </div>
        </FadeIn>

        {/* Comparison Table */}
        <FadeIn delay={100}>
          <div className="bg-white rounded-2xl shadow-lg overflow-hidden mb-16 border border-gray-100">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="bg-theme-dark">
                    <th className="px-6 py-5 text-left font-semibold text-white">Feature</th>
                    <th className="px-6 py-5 text-center font-semibold bg-teal-700 text-white">
                      <div className="flex items-center justify-center gap-2">
                        <span className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" />
                        Forgecircle
                      </div>
                    </th>
                    <th className="px-6 py-5 text-center font-semibold text-slate-300">LinkedIn</th>
                    <th className="px-6 py-5 text-center font-semibold text-slate-300">Facebook Groups</th>
                    <th className="px-6 py-5 text-center font-semibold text-slate-300">Manual</th>
                  </tr>
                </thead>
                <tbody>
                  {comparisons.map((item, index) => (
                    <tr
                      key={index}
                      className={`${index % 2 === 0 ? 'bg-white' : 'bg-gray-50/50'} hover:bg-teal-50/30 transition-colors`}
                    >
                      <td className="px-6 py-4 text-gray-900 font-medium">{item.feature}</td>
                      <td className="px-6 py-4 text-center bg-teal-50/50">
                        {item.forgecircle ? <Check className="w-6 h-6 text-emerald-500 mx-auto" /> : <X className="w-6 h-6 text-red-400 mx-auto" />}
                      </td>
                      <td className="px-6 py-4 text-center">
                        {item.linkedin ? <Check className="w-6 h-6 text-emerald-500 mx-auto" /> : <X className="w-6 h-6 text-red-300 mx-auto" />}
                      </td>
                      <td className="px-6 py-4 text-center">
                        {item.facebook ? <Check className="w-6 h-6 text-emerald-500 mx-auto" /> : <X className="w-6 h-6 text-red-300 mx-auto" />}
                      </td>
                      <td className="px-6 py-4 text-center">
                        {item.manual ? <Check className="w-6 h-6 text-emerald-500 mx-auto" /> : <X className="w-6 h-6 text-red-300 mx-auto" />}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </FadeIn>

        {/* Key Advantages */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8 mb-12">
          {advantages.map((adv, index) => (
            <FadeIn key={index} delay={index * 100} animation="fadeUp">
              <div className="bg-white p-6 rounded-2xl shadow-sm border border-gray-100 hover-lift group">
                <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-teal-100 to-teal-50 flex items-center justify-center mb-4 group-hover:scale-110 transition-transform">
                  <span className="text-lg font-bold text-teal-700">{String(index + 1).padStart(2, '0')}</span>
                </div>
                <h3 className="text-xl font-bold text-gray-900 mb-3">{adv.title}</h3>
                <p className="text-gray-600 leading-relaxed">{adv.description}</p>
              </div>
            </FadeIn>
          ))}
        </div>

        <FadeIn delay={200}>
          <div className="text-center">
            <button
              onClick={() => setShowComparison(true)}
              className="inline-flex items-center justify-center px-8 py-4 bg-theme-dark text-white font-semibold rounded-xl hover:bg-slate-800 transition-all shadow-lg hover:shadow-xl group"
            >
              Compare Full Feature Set
              <ChevronRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
            </button>
          </div>
        </FadeIn>

        {/* Comparison Modal */}
        {showComparison && (
          <div
            className="fixed inset-0 bg-black/60 backdrop-blur-sm flex items-center justify-center z-[100] p-4"
            onClick={() => setShowComparison(false)}
          >
            <FadeIn animation="scaleIn" duration={400}>
              <div
                className="bg-white rounded-2xl p-8 max-w-4xl w-full max-h-[90vh] overflow-y-auto shadow-2xl relative"
                onClick={(e) => e.stopPropagation()}
              >
                <button
                  onClick={() => setShowComparison(false)}
                  aria-label="Close"
                  className="absolute top-4 right-4 w-8 h-8 rounded-full bg-gray-100 hover:bg-gray-200 flex items-center justify-center text-gray-500 hover:text-gray-700 transition-colors z-10"
                >
                  <X className="w-5 h-5" />
                </button>
                <h3 className="text-2xl font-bold text-gray-900 mb-6">Complete Feature Comparison</h3>
                <div className="space-y-6">
                  {[
                    { title: 'Jobs & Career', text: 'Forgecircle: Education-matched job recommendations (free), AI Career Fit analysis (Enterprise), alumni job postings, student applications. LinkedIn: General job search, no institution-specific matching.' },
                    { title: 'Mentorship', text: 'Forgecircle: Structured mentorship programs, calendar integration, progress tracking. Others: No dedicated mentorship features.' },
                    { title: 'Events', text: 'Forgecircle: RSVP management, automated reminders, chapter coordination. Facebook: Basic event creation, no institutional branding.' },
                    { title: 'Directory', text: 'Forgecircle: Verified alumni profiles, advanced search, privacy controls. LinkedIn: Public profiles, no verification, limited search.' },
                    { title: 'Analytics', text: 'Forgecircle: Engagement metrics, ROI tracking, custom reports. Others: Limited or no analytics capabilities.' },
                  ].map((section, i) => (
                    <div key={i} className="border-b border-gray-100 pb-4 last:border-0">
                      <h4 className="font-bold text-gray-900 mb-2">{section.title}</h4>
                      <p className="text-gray-600">{section.text}</p>
                    </div>
                  ))}
                </div>
                <button
                  onClick={() => setShowComparison(false)}
                  className="mt-6 w-full bg-gray-100 text-gray-800 py-3 rounded-xl font-semibold hover:bg-gray-200 transition-colors"
                >
                  Close
                </button>
              </div>
            </FadeIn>
          </div>
        )}
      </div>
    </section>
  )
}
