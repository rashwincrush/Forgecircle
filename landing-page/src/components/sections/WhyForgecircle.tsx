'use client'

import { useState } from 'react'
import { Check, X } from 'lucide-react'

export default function WhyForgecircle() {
  const [showComparison, setShowComparison] = useState(false)

  const comparisons = [
    { feature: 'Purpose-built for universities', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'One unified platform', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Real-time engagement tracking', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Admin tools included', forgecircle: true, linkedin: false, facebook: false, manual: true },
    { feature: 'India-specific features', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Proven at scale (launch partner)', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Ongoing dedicated support', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Job portal with AI matching', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Mentorship program management', forgecircle: true, linkedin: false, facebook: false, manual: false },
    { feature: 'Event & chapter coordination', forgecircle: true, linkedin: false, facebook: true, manual: false },
  ]

  return (
    <section className="py-20 bg-gray-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            Why Indian Universities Choose Forgecircle
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            Unlike generic platforms, Forgecircle is specifically designed for the unique needs of Indian higher education institutions.
          </p>
        </div>

        {/* Comparison Table */}
        <div className="bg-white rounded-xl shadow-lg overflow-hidden mb-12">
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead className="bg-blue-900 text-white">
                <tr>
                  <th className="px-6 py-4 text-left font-semibold">Feature</th>
                  <th className="px-6 py-4 text-center font-semibold bg-blue-800">Forgecircle</th>
                  <th className="px-6 py-4 text-center font-semibold">LinkedIn</th>
                  <th className="px-6 py-4 text-center font-semibold">Facebook Groups</th>
                  <th className="px-6 py-4 text-center font-semibold">Manual</th>
                </tr>
              </thead>
              <tbody>
                {comparisons.map((item, index) => (
                  <tr key={index} className={index % 2 === 0 ? 'bg-white' : 'bg-gray-50'}>
                    <td className="px-6 py-4 text-gray-900 font-medium">{item.feature}</td>
                    <td className="px-6 py-4 text-center bg-blue-50">
                      {item.forgecircle ? <Check className="w-6 h-6 text-green-600 mx-auto" /> : <X className="w-6 h-6 text-red-600 mx-auto" />}
                    </td>
                    <td className="px-6 py-4 text-center">
                      {item.linkedin ? <Check className="w-6 h-6 text-green-600 mx-auto" /> : <X className="w-6 h-6 text-red-600 mx-auto" />}
                    </td>
                    <td className="px-6 py-4 text-center">
                      {item.facebook ? <Check className="w-6 h-6 text-green-600 mx-auto" /> : <X className="w-6 h-6 text-red-600 mx-auto" />}
                    </td>
                    <td className="px-6 py-4 text-center">
                      {item.manual ? <Check className="w-6 h-6 text-green-600 mx-auto" /> : <X className="w-6 h-6 text-red-600 mx-auto" />}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        {/* Key Advantages */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8 mb-12">
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">Institution-Focused</h3>
            <p className="text-gray-600">
              Unlike LinkedIn which is individual-focused, Forgecircle is built around your institution's brand and community identity.
            </p>
          </div>
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">Unified Ecosystem</h3>
            <p className="text-gray-600">
              One platform for jobs, mentorship, events, directory, and messaging. No more juggling multiple tools and systems.
            </p>
          </div>
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">Admin Control</h3>
            <p className="text-gray-600">
              Full visibility and control over your alumni community. Track engagement, manage content, and measure impact.
            </p>
          </div>
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">India-Ready</h3>
            <p className="text-gray-600">
              Designed for Indian universities with features like regional chapters, local compliance, and India-based support.
            </p>
          </div>
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">Proven Results</h3>
            <p className="text-gray-600">
              Battle-tested with a launch partner institution and measurable results: 40% engagement increase, 3.2x placements, and significant growth in alumni giving.
            </p>
          </div>
          <div className="bg-white p-6 rounded-xl shadow-md">
            <h3 className="text-xl font-bold text-gray-900 mb-3">Dedicated Support</h3>
            <p className="text-gray-600">
              White-glove onboarding, dedicated success manager, and ongoing support to ensure your success.
            </p>
          </div>
        </div>

        <div className="text-center">
          <button
            onClick={() => setShowComparison(true)}
            className="inline-flex items-center justify-center px-8 py-4 bg-blue-900 text-white font-semibold rounded-lg hover:bg-blue-800 transition-all"
          >
            Compare Full Feature Set
          </button>
        </div>

        {/* Comparison Modal */}
        {showComparison && (
          <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
            <div className="bg-white rounded-2xl p-8 max-w-4xl w-full max-h-[90vh] overflow-y-auto">
              <h3 className="text-2xl font-bold text-gray-900 mb-6">Complete Feature Comparison</h3>
              <div className="space-y-4">
                <div className="border-b pb-4">
                  <h4 className="font-bold text-gray-900 mb-2">Jobs & Career</h4>
                  <p className="text-gray-600">Forgecircle: AI-powered job matching, alumni job postings, student applications. LinkedIn: General job search, no institution-specific matching.</p>
                </div>
                <div className="border-b pb-4">
                  <h4 className="font-bold text-gray-900 mb-2">Mentorship</h4>
                  <p className="text-gray-600">Forgecircle: Structured mentorship programs, calendar integration, progress tracking. Others: No dedicated mentorship features.</p>
                </div>
                <div className="border-b pb-4">
                  <h4 className="font-bold text-gray-900 mb-2">Events</h4>
                  <p className="text-gray-600">Forgecircle: RSVP management, automated reminders, chapter coordination. Facebook: Basic event creation, no institutional branding.</p>
                </div>
                <div className="border-b pb-4">
                  <h4 className="font-bold text-gray-900 mb-2">Directory</h4>
                  <p className="text-gray-600">Forgecircle: Verified alumni profiles, advanced search, privacy controls. LinkedIn: Public profiles, no verification, limited search.</p>
                </div>
                <div>
                  <h4 className="font-bold text-gray-900 mb-2">Analytics</h4>
                  <p className="text-gray-600">Forgecircle: Engagement metrics, ROI tracking, custom reports. Others: Limited or no analytics capabilities.</p>
                </div>
              </div>
              <button
                onClick={() => setShowComparison(false)}
                className="mt-6 w-full bg-gray-200 text-gray-800 py-3 rounded-lg font-semibold hover:bg-gray-300 transition-all"
              >
                Close
              </button>
            </div>
          </div>
        )}
      </div>
    </section>
  )
}
