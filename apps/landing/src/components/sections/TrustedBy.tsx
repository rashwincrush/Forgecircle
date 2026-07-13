import FadeIn from '@/components/FadeIn'

export default function TrustedBy() {
  return (
    <section className="py-24 bg-theme-dark relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient-dark opacity-50" />
      <div className="absolute top-0 left-1/4 w-96 h-96 rounded-full blur-3xl" style={{ backgroundColor: 'rgba(13, 148, 136, 0.1)' }} />
      <div className="absolute bottom-0 right-1/4 w-96 h-96 rounded-full blur-3xl" style={{ backgroundColor: 'rgba(20, 184, 166, 0.1)' }} />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-white/10 text-teal-200 text-sm font-semibold mb-4 border border-white/10">
              Early Access
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
              Piloting with Indian Institutions
            </h2>
            <p className="text-xl text-slate-300 max-w-3xl mx-auto">
              Forgecircle is currently in pilot with our launch partner institution. We are onboarding a limited number of early partners.
            </p>
          </div>
        </FadeIn>

        {/* Stats — honest, no fabricated numbers */}
        <FadeIn delay={100}>
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-8 mb-20">
            {[
              { value: '1', suffix: '', label: 'Launch Partner (Pilot)' },
              { value: '15+', suffix: '', label: 'Core Modules Built' },
              { value: '100+', suffix: '', label: 'RLS Security Policies' },
              { value: 'Beta', suffix: '', label: 'Current Stage' },
            ].map((stat, i) => (
              <div key={i} className="text-center group">
                <div className="text-4xl sm:text-5xl font-bold text-white mb-2 group-hover:text-teal-300 transition-colors">
                  {stat.value}{stat.suffix}
                </div>
                <p className="text-slate-400">{stat.label}</p>
              </div>
            ))}
          </div>
        </FadeIn>

        {/* Logos Grid — honest about pilot stage */}
        <FadeIn delay={150}>
          <div className="glass rounded-2xl p-8 mb-20 border border-white/10">
            <p className="text-center text-teal-200 mb-8 font-semibold tracking-wide uppercase text-sm">Our Pilot Partner</p>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-8 items-center justify-items-center">
              <div className="bg-white/90 p-6 rounded-xl w-full h-24 flex items-center justify-center hover-lift">
                <div className="text-center">
                  <svg className="w-8 h-8 mx-auto mb-1 text-teal-700" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M4.26 10.147a60.436 60.436 0 00-.491 6.347A48.627 48.627 0 0112 20.904a48.627 48.627 0 018.232-4.41 60.46 60.46 0 00-.491-6.347m-15.482 0a50.57 50.57 0 00-2.658-.813A59.905 59.905 0 0112 3.493a59.902 59.902 0 0110.499 5.221 50.552 50.552 0 00-2.658.813m-15.482 0A50.697 50.697 0 0112 13.489a50.702 50.702 0 017.74-3.342M6.75 15a.75.75 0 100-1.5.75.75 0 000 1.5z" />
                  </svg>
                  <p className="text-gray-800 font-bold text-sm">Launch Partner</p>
                  <p className="text-gray-500 text-xs mt-1">Pilot Institution</p>
                </div>
              </div>
              {[1, 2, 3].map((i) => (
                <div key={i} className="bg-white/5 p-6 rounded-xl w-full h-24 flex items-center justify-center border border-dashed border-white/15 hover:bg-white/10 transition-colors cursor-pointer group">
                  <p className="text-slate-400 text-sm font-semibold group-hover:text-slate-200 transition-colors text-center">
                    Your Institution<br />
                    <span className="text-xs text-slate-500 font-normal">Join the pilot</span>
                  </p>
                </div>
              ))}
            </div>
          </div>
        </FadeIn>

        {/* Testimonials — removed fake ones, replaced with honest early-stage CTA */}
        <FadeIn delay={200}>
          <div className="glass rounded-2xl p-8 border border-white/10 text-center">
            <h3 className="text-2xl font-bold text-white mb-4">Be Among the First</h3>
            <p className="text-lg text-slate-300 leading-relaxed max-w-2xl mx-auto mb-6">
              We are currently piloting Forgecircle with a launch partner institution.
              Early partners get hands-on implementation support, direct founder access,
              and the opportunity to shape the product roadmap.
            </p>
            <p className="text-teal-300 font-semibold">
              Pilot partners will be featured here with their stories and results.
            </p>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
