import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function Problem() {
  return (
    <section className="py-24 bg-white relative overflow-hidden">
      {/* Subtle mesh */}
      <div className="absolute inset-0 mesh-gradient opacity-40" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-red-50 text-red-700 text-sm font-semibold mb-4 border border-red-100">
              The Challenge
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Why Alumni Engagement Matters for Indian Universities
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              With 15,000+ Indian institutions, fragmented alumni networks are costing universities opportunities in placements, mentorship, and donations.
            </p>
          </div>
        </FadeIn>

        <FadeIn delay={150}>
          <div className="grid md:grid-cols-3 gap-8 mb-20">
            {[
              { value: 50000, suffix: '+', label: 'alumni across 15 Indian cities (launch partner example)', color: 'from-red-500 to-rose-500', bg: 'from-red-50 to-rose-50', border: 'border-red-100' },
              { value: 60, suffix: '%', label: 'of Indian alumni are passive or disengaged', color: 'from-orange-500 to-amber-500', bg: 'from-orange-50 to-amber-50', border: 'border-orange-100' },
              { value: 3, suffix: 'x', label: 'higher placement rate when alumni are engaged', color: 'from-emerald-500 to-teal-500', bg: 'from-emerald-50 to-teal-50', border: 'border-emerald-100' },
            ].map((stat) => (
              <div
                key={stat.label}
                className={`bg-gradient-to-br ${stat.bg} p-8 rounded-2xl border ${stat.border} hover-lift`}
              >
                <div className={`text-5xl font-bold bg-gradient-to-r ${stat.color} bg-clip-text text-transparent mb-3`}>
                  <AnimatedCounter value={stat.value} suffix={stat.suffix} />
                </div>
                <p className="text-gray-700 leading-relaxed">{stat.label}</p>
              </div>
            ))}
          </div>
        </FadeIn>

        <div className="grid md:grid-cols-2 gap-12">
          <FadeIn animation="fadeRight" delay={200}>
            <div className="space-y-6">
              <div className="flex items-center gap-3 mb-2">
                <div className="w-10 h-10 rounded-xl bg-red-100 flex items-center justify-center">
                  <svg className="w-5 h-5 text-red-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                  </svg>
                </div>
                <h3 className="text-2xl font-bold text-gray-900">The Challenge</h3>
              </div>
              <div className="space-y-4">
                {[
                  'Alumni scattered across different cities, platforms, and time zones',
                  'No unified platform to connect students with alumni mentors',
                  'Missed job opportunities from alumni employers',
                  'Fragmented event management across regional chapters',
                  'Lost donation potential due to lack of engagement',
                ].map((item, i) => (
                  <div key={i} className="flex items-start group">
                    <div className="w-2 h-2 bg-red-400 rounded-full mt-2.5 mr-4 flex-shrink-0 group-hover:scale-150 transition-transform" />
                    <p className="text-gray-700 leading-relaxed group-hover:text-gray-900 transition-colors">{item}</p>
                  </div>
                ))}
              </div>
            </div>
          </FadeIn>

          <FadeIn animation="fadeLeft" delay={300}>
            <div className="space-y-6">
              <div className="flex items-center gap-3 mb-2">
                <div className="w-10 h-10 rounded-xl bg-emerald-100 flex items-center justify-center">
                  <svg className="w-5 h-5 text-emerald-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M13 10V3L4 14h7v7l9-11h-7z" />
                  </svg>
                </div>
                <h3 className="text-2xl font-bold text-gray-900">The Impact</h3>
              </div>
              <div className="space-y-4">
                {[
                  'Students miss out on mentorship from successful alumni',
                  'Placement rates suffer without alumni referrals',
                  'Regional chapters operate in silos, reducing impact',
                  'Institution loses connection with its most valuable asset',
                  'Research collaborations and networking opportunities are lost',
                ].map((item, i) => (
                  <div key={i} className="flex items-start group">
                    <div className="w-2 h-2 bg-emerald-400 rounded-full mt-2.5 mr-4 flex-shrink-0 group-hover:scale-150 transition-transform" />
                    <p className="text-gray-700 leading-relaxed group-hover:text-gray-900 transition-colors">{item}</p>
                  </div>
                ))}
              </div>
            </div>
          </FadeIn>
        </div>
      </div>
    </section>
  )
}
