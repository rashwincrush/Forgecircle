import { Download, TrendingUp, Users, Award } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function CaseStudy() {
  return (
    <section className="py-24 bg-gray-50 relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-semibold mb-4 border border-gray-200">
              Success Story
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              Pilot Implementation — <span className="text-gray-900">Launch Partner Story</span>
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              See how ForgeCircle is being deployed at our launch partner institution to unify a fragmented alumni community.
            </p>
          </div>
        </FadeIn>

        <div className="grid lg:grid-cols-2 gap-12 items-start">
          {/* Left Side - Launch Partner Info */}
          <div className="space-y-8">
            <FadeIn animation="fadeRight">
              <div className="bg-white p-8 rounded-2xl border border-gray-100 shadow-sm hover:shadow-md transition-shadow">
                <h3 className="text-2xl font-bold text-gray-900 mb-4 font-serif">Launch Partner Institution</h3>
                <p className="text-gray-700 mb-6 leading-relaxed">
                  A multi-disciplinary university with alumni across multiple cities and countries. Currently in pilot deployment.
                </p>
                <div className="aspect-video bg-gray-100 rounded-xl flex items-center justify-center relative overflow-hidden">
                  <div className="text-center relative z-10">
                    <div className="w-16 h-16 mx-auto mb-3 bg-white rounded-2xl shadow-md flex items-center justify-center">
                      <svg className="w-8 h-8 text-gray-900" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                        <path strokeLinecap="round" strokeLinejoin="round" d="M4.26 10.147a60.436 60.436 0 00-.491 6.347A48.627 48.627 0 0112 20.904a48.627 48.627 0 018.232-4.41 60.46 60.46 0 00-.491-6.347m-15.482 0a50.57 50.57 0 00-2.658-.813A59.905 59.905 0 0112 3.493a59.902 59.902 0 0110.499 5.221 50.552 50.552 0 00-2.658.813m-15.482 0A50.697 50.697 0 0112 13.489a50.702 50.702 0 017.74-3.342M6.75 15a.75.75 0 100-1.5.75.75 0 000 1.5zm0 0v-3.675A55.378 55.378 0 0112 8.443m-7.007 11.55A5.981 5.981 0 006.75 15.75v-1.5" />
                      </svg>
                    </div>
                    <p className="text-gray-700 font-semibold">University Campus</p>
                    <p className="text-gray-900 text-sm mt-1">Premier Institution, India</p>
                  </div>
                </div>
              </div>
            </FadeIn>

            <FadeIn delay={150}>
              <div className="grid grid-cols-2 gap-4">
                {[
                  { icon: TrendingUp, value: 'Pilot', suffix: '', label: 'Currently Deploying', bg: 'bg-gray-100', border: 'border-gray-300', text: 'text-gray-900', iconColor: 'text-gray-900' },
                  { icon: Users, value: '15+', suffix: '', label: 'Core Modules Live', bg: 'bg-gray-100', border: 'border-gray-200', text: 'text-gray-900', iconColor: 'text-gray-600' },
                  { icon: Award, value: '100+', suffix: '', label: 'RLS Security Policies', bg: 'bg-gray-100', border: 'border-gray-300', text: 'text-gray-900', iconColor: 'text-gray-900' },
                  { value: 'Beta', suffix: '', label: 'Current Stage', bg: 'bg-gray-100', border: 'border-gray-200', text: 'text-gray-900' },
                ].map((stat, i) => (
                  <div key={i} className={`${stat.bg} p-6 rounded-xl border ${stat.border} hover:shadow-md transition-shadow`}>
                    {stat.icon && <stat.icon className={`w-6 h-6 ${stat.iconColor} mb-2`} />}
                    <div className={`text-3xl font-bold ${stat.text}`}>
                      <AnimatedCounter value={stat.value} suffix={stat.suffix} />
                    </div>
                    <p className="text-sm text-gray-600 mt-1">{stat.label}</p>
                  </div>
                ))}
              </div>
            </FadeIn>
          </div>

          {/* Right Side - Challenge, Solution, Results */}
          <div className="space-y-6">
            <FadeIn animation="fadeLeft">
              <div className="bg-gray-100 p-6 rounded-2xl border border-gray-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-gray-300 flex items-center justify-center">
                    <span className="text-gray-700 font-bold text-sm">!</span>
                  </div>
                  <h4 className="text-xl font-bold text-gray-900">The Challenge</h4>
                </div>
                <p className="text-gray-700 leading-relaxed">
                  Alumni spread across multiple cities and countries, using different systems for communication. No unified platform, fragmented engagement, and missed opportunities for placements, mentorship, and donations.
                </p>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={150}>
              <div className="bg-gray-100 p-6 rounded-2xl border border-gray-300 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-gray-200 flex items-center justify-center">
                    <svg className="w-4 h-4 text-gray-900" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                      <path strokeLinecap="round" strokeLinejoin="round" d="M13 10V3L4 14h7v7l9-11h-7z" />
                    </svg>
                  </div>
                  <h4 className="text-xl font-bold text-gray-900">The Solution</h4>
                </div>
                <p className="text-gray-700 leading-relaxed">
                  Implemented ForgeCircle as a single, unified platform. Migrated all alumni data, launched regional chapters, integrated job portal and mentorship programs, and provided admin dashboard for real-time insights.
                </p>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={250}>
              <div className="bg-white p-6 rounded-2xl border border-gray-200 hover:shadow-md transition-shadow">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-gray-200 flex items-center justify-center">
                    <svg className="w-4 h-4 text-gray-900" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                      <path strokeLinecap="round" strokeLinejoin="round" d="M5 13l4 4L19 7" />
                    </svg>
                  </div>
                  <h4 className="text-xl font-bold text-gray-900">Pilot Scope</h4>
                </div>
                <ul className="space-y-2 text-gray-700">
                  {[
                    'Unified alumni directory with searchable profiles',
                    'Job portal with alumni employer postings',
                    'Mentorship program with session tracking',
                    'Event management with RSVP and reminders',
                    'Admin dashboard with engagement analytics',
                    'GDPR/DPDP privacy center with data export',
                  ].map((item, i) => (
                    <li key={i} className="flex items-start gap-2">
                      <span className="text-gray-900 mt-1">&#10003;</span>
                      {item}
                    </li>
                  ))}
                </ul>
              </div>
            </FadeIn>

            {/* Testimonials */}
            <FadeIn delay={300}>
              <div className="bg-gray-100 p-6 rounded-xl border-l-4 border-gray-900">
                <p className="text-gray-700 leading-relaxed">
                  Pilot partner testimonials will be shared here once the pilot deployment is complete and results are verified.
                </p>
                <div className="mt-4 flex items-center gap-3">
                  <div className="w-10 h-10 rounded-full bg-gray-900 flex items-center justify-center text-white text-sm font-bold">
                    AS
                  </div>
                  <div>
                    <p className="font-semibold text-gray-900 text-sm">Ashwin S.</p>
                    <p className="text-xs text-gray-500">Founder, ForgeCircle</p>
                  </div>
                </div>
              </div>
            </FadeIn>
          </div>
        </div>

        {/* Download CTA */}
        <FadeIn delay={200}>
          <div className="text-center mt-12">
            <a
              href="#contact"
              className="inline-flex items-center gap-2 px-8 py-4 bg-gray-900 text-white font-semibold rounded-xl hover:bg-gray-800 transition-all shadow-sm hover:shadow-md group"
            >
              <Download className="w-5 h-5" />
              Download Full Case Study
            </a>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
