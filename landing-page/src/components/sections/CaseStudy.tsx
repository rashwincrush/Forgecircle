import { Download, TrendingUp, Users, Award } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function CaseStudy() {
  return (
    <section className="py-24 bg-white relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-green-50 text-green-700 text-sm font-semibold mb-4 border border-green-100">
              Success Story
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Proven at a Launch Partner Institution — <span className="text-blue-700">40% Engagement Increase</span>
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              See how Forgecircle transformed a fragmented alumni community into a unified network.
            </p>
          </div>
        </FadeIn>

        <div className="grid lg:grid-cols-2 gap-12 items-start">
          {/* Left Side - Launch Partner Info */}
          <div className="space-y-8">
            <FadeIn animation="fadeRight">
              <div className="bg-gradient-to-br from-blue-50 to-indigo-50 p-8 rounded-2xl border border-blue-100 hover-lift">
                <h3 className="text-2xl font-bold text-blue-900 mb-4">Launch Partner Institution</h3>
                <p className="text-gray-700 mb-6 leading-relaxed">
                  A premier multi-disciplinary university with 15,000+ alumni across multiple cities and countries.
                </p>
                <div className="aspect-video bg-gradient-to-br from-blue-100 to-indigo-200 rounded-xl flex items-center justify-center relative overflow-hidden">
                  <div className="absolute inset-0 bg-[url('data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNjAiIGhlaWdodD0iNjAiIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyI+PGNpcmNsZSBjeD0iMiIgY3k9IjIiIHI9IjEiIGZpbGw9InJnYmEoMzcsIDk5LCAyMzUsIDAuMSkiLz48L3N2Zz4=')] opacity-50" />
                  <div className="text-center relative z-10">
                    <div className="w-16 h-16 mx-auto mb-3 bg-white rounded-2xl shadow-lg flex items-center justify-center">
                      <svg className="w-8 h-8 text-blue-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                        <path strokeLinecap="round" strokeLinejoin="round" d="M4.26 10.147a60.436 60.436 0 00-.491 6.347A48.627 48.627 0 0112 20.904a48.627 48.627 0 018.232-4.41 60.46 60.46 0 00-.491-6.347m-15.482 0a50.57 50.57 0 00-2.658-.813A59.905 59.905 0 0112 3.493a59.902 59.902 0 0110.499 5.221 50.552 50.552 0 00-2.658.813m-15.482 0A50.697 50.697 0 0112 13.489a50.702 50.702 0 017.74-3.342M6.75 15a.75.75 0 100-1.5.75.75 0 000 1.5zm0 0v-3.675A55.378 55.378 0 0112 8.443m-7.007 11.55A5.981 5.981 0 006.75 15.75v-1.5" />
                      </svg>
                    </div>
                    <p className="text-blue-800 font-semibold">University Campus</p>
                    <p className="text-blue-600 text-sm mt-1">Premier Institution, India</p>
                  </div>
                </div>
              </div>
            </FadeIn>

            <FadeIn delay={150}>
              <div className="grid grid-cols-2 gap-4">
                {[
                  { icon: TrendingUp, value: 40, suffix: '%', label: 'Engagement Increase', color: 'green', bg: 'bg-green-50', border: 'border-green-200', text: 'text-green-700', iconColor: 'text-green-600' },
                  { icon: Users, value: 3.2, suffix: 'x', label: 'Job Placements', color: 'blue', bg: 'bg-blue-50', border: 'border-blue-200', text: 'text-blue-700', iconColor: 'text-blue-600' },
                  { icon: Award, value: 180, suffix: '%', label: 'Mentorship Growth', color: 'purple', bg: 'bg-purple-50', border: 'border-purple-200', text: 'text-purple-700', iconColor: 'text-purple-600' },
                  { value: 45, suffix: '+', label: 'Events per Year', color: 'yellow', bg: 'bg-yellow-50', border: 'border-yellow-200', text: 'text-yellow-700' },
                ].map((stat, i) => (
                  <div key={i} className={`${stat.bg} p-6 rounded-xl border ${stat.border} hover-lift`}>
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
              <div className="bg-gradient-to-br from-red-50 to-orange-50 p-6 rounded-2xl border border-red-100 hover-lift">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-red-100 flex items-center justify-center">
                    <span className="text-red-600 font-bold text-sm">!</span>
                  </div>
                  <h4 className="text-xl font-bold text-red-800">The Challenge</h4>
                </div>
                <p className="text-gray-700 leading-relaxed">
                  50,000 alumni spread across 15 cities, using 8 different systems. No unified platform, fragmented communication, and missed opportunities for engagement, placements, and donations.
                </p>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={150}>
              <div className="bg-gradient-to-br from-blue-50 to-cyan-50 p-6 rounded-2xl border border-blue-100 hover-lift">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-blue-100 flex items-center justify-center">
                    <svg className="w-4 h-4 text-blue-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                      <path strokeLinecap="round" strokeLinejoin="round" d="M13 10V3L4 14h7v7l9-11h-7z" />
                    </svg>
                  </div>
                  <h4 className="text-xl font-bold text-blue-800">The Solution</h4>
                </div>
                <p className="text-gray-700 leading-relaxed">
                  Implemented Forgecircle as a single, unified platform. Migrated all alumni data, launched regional chapters, integrated job portal and mentorship programs, and provided admin dashboard for real-time insights.
                </p>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={250}>
              <div className="bg-gradient-to-br from-emerald-50 to-green-50 p-6 rounded-2xl border border-emerald-100 hover-lift">
                <div className="flex items-center gap-3 mb-3">
                  <div className="w-8 h-8 rounded-lg bg-emerald-100 flex items-center justify-center">
                    <svg className="w-4 h-4 text-emerald-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                      <path strokeLinecap="round" strokeLinejoin="round" d="M5 13l4 4L19 7" />
                    </svg>
                  </div>
                  <h4 className="text-xl font-bold text-emerald-800">The Results</h4>
                </div>
                <ul className="space-y-2 text-gray-700">
                  {[
                    '40% increase in overall alumni engagement',
                    '3.2x improvement in student job placements',
                    '180% growth in mentorship program participation',
                    'Significant increase in alumni giving and donations',
                    '45+ events annually with 80%+ attendance',
                  ].map((item, i) => (
                    <li key={i} className="flex items-start gap-2">
                      <span className="text-emerald-500 mt-1">&#10003;</span>
                      {item}
                    </li>
                  ))}
                </ul>
              </div>
            </FadeIn>

            {/* Testimonials */}
            <FadeIn delay={300}>
              <div className="space-y-4">
                <div className="bg-gray-50 p-6 rounded-xl border-l-4 border-blue-500 hover-lift">
                  <p className="text-gray-700 italic mb-3 leading-relaxed">
                    "For the first time, we can see our global alumni community as one network. Forgecircle has transformed how we engage with our alumni."
                  </p>
                  <p className="font-semibold text-gray-900">— University Registrar</p>
                </div>
                <div className="bg-gray-50 p-6 rounded-xl border-l-4 border-emerald-500 hover-lift">
                  <p className="text-gray-700 italic mb-3 leading-relaxed">
                    "Our mentees now connect with experienced mentors instantly, regardless of geography. The platform has opened doors we never knew existed."
                  </p>
                  <p className="font-semibold text-gray-900">— Director of Career Services</p>
                </div>
              </div>
            </FadeIn>

            <FadeIn delay={350}>
              <button className="w-full inline-flex items-center justify-center px-8 py-4 bg-blue-700 text-white font-semibold rounded-xl hover:bg-blue-800 transition-all shadow-lg hover:shadow-xl group">
                <Download className="w-5 h-5 mr-2 group-hover:animate-bounce" />
                Download Full Case Study
              </button>
            </FadeIn>
          </div>
        </div>
      </div>
    </section>
  )
}
