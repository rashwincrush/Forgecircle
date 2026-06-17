import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function TrustedBy() {
  const testimonials = [
    {
      name: 'Dr. R. Kumar',
      role: 'Registrar',
      institution: 'Launch Partner Institution',
      quote: 'Forgecircle has transformed how we engage with our 50,000+ alumni. The platform is intuitive, powerful, and specifically designed for Indian institutions.',
    },
    {
      name: 'Prof. S. Sharma',
      role: 'Director of Alumni Relations',
      institution: 'Leading Technical Institute',
      quote: 'The mentorship program alone has increased our student placement rate by 200%. Our alumni are now actively involved in shaping the next generation.',
    },
    {
      name: 'Ms. A. Patel',
      role: 'VP of Development',
      institution: 'Premier Business School',
      quote: 'We saw a 180% increase in alumni donations within the first year. Forgecircle made it easy to keep our community engaged and informed.',
    },
  ]

  return (
    <section className="py-24 bg-[#0f172a] relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient-dark opacity-50" />
      <div className="absolute top-0 left-1/4 w-96 h-96 bg-blue-500/10 rounded-full blur-3xl" />
      <div className="absolute bottom-0 right-1/4 w-96 h-96 bg-cyan-500/10 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-white/10 text-blue-200 text-sm font-semibold mb-4 border border-white/10">
              Trusted By
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
              Trusted by Leading Indian Institutions
            </h2>
            <p className="text-xl text-slate-300 max-w-3xl mx-auto">
              Join the universities that are transforming their alumni engagement with Forgecircle.
            </p>
          </div>
        </FadeIn>

        {/* Stats */}
        <FadeIn delay={100}>
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-8 mb-20">
            {[
              { value: 50000, suffix: '+', label: 'Alumni on Platform' },
              { value: 450, suffix: '+', label: 'Active Mentors' },
              { value: 35000, suffix: '+', label: 'Verified Profiles' },
              { value: 99.9, suffix: '%', label: 'Uptime' },
            ].map((stat, i) => (
              <div key={i} className="text-center group">
                <div className="text-4xl sm:text-5xl font-bold text-white mb-2 group-hover:text-cyan-300 transition-colors">
                  <AnimatedCounter value={stat.value} suffix={stat.suffix} />
                </div>
                <p className="text-slate-400">{stat.label}</p>
              </div>
            ))}
          </div>
        </FadeIn>

        {/* Logos Grid */}
        <FadeIn delay={150}>
          <div className="glass rounded-2xl p-8 mb-20 border border-white/10">
            <p className="text-center text-blue-200 mb-8 font-semibold tracking-wide uppercase text-sm">Trusted by institutions across India</p>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-8 items-center justify-items-center">
              <div className="bg-white/90 p-6 rounded-xl w-full h-24 flex items-center justify-center hover-lift">
                <div className="text-center">
                  <svg className="w-8 h-8 mx-auto mb-1 text-blue-700" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                    <path strokeLinecap="round" strokeLinejoin="round" d="M4.26 10.147a60.436 60.436 0 00-.491 6.347A48.627 48.627 0 0112 20.904a48.627 48.627 0 018.232-4.41 60.46 60.46 0 00-.491-6.347m-15.482 0a50.57 50.57 0 00-2.658-.813A59.905 59.905 0 0112 3.493a59.902 59.902 0 0110.499 5.221 50.552 50.552 0 00-2.658.813m-15.482 0A50.697 50.697 0 0112 13.489a50.702 50.702 0 017.74-3.342M6.75 15a.75.75 0 100-1.5.75.75 0 000 1.5z" />
                  </svg>
                  <p className="text-gray-800 font-bold text-sm">Launch Partner</p>
                </div>
              </div>
              {[1, 2, 3].map((i) => (
                <div key={i} className="bg-white/10 p-6 rounded-xl w-full h-24 flex items-center justify-center border border-dashed border-white/20 hover:bg-white/20 transition-colors cursor-pointer group">
                  <p className="text-slate-300 text-sm font-semibold group-hover:text-white transition-colors">Your Institution</p>
                </div>
              ))}
            </div>
          </div>
        </FadeIn>

        {/* Testimonials */}
        <div className="grid md:grid-cols-3 gap-8">
          {testimonials.map((testimonial, index) => (
            <FadeIn key={index} delay={index * 150} animation="fadeUp">
              <div className="glass p-8 rounded-2xl border border-white/10 hover-lift group">
                <div className="mb-6">
                  <svg className="w-10 h-10 text-blue-400/60" fill="currentColor" viewBox="0 0 24 24">
                    <path d="M14.017 21v-7.391c0-5.704 3.731-9.57 8.983-10.609l.995 2.151c-2.432.917-3.995 3.638-3.995 5.849h4v10h-9.983zm-14.017 0v-7.391c0-5.704 3.748-9.57 9-10.609l.996 2.151c-2.433.917-3.996 3.638-3.996 5.849h3.983v10h-9.983z" />
                  </svg>
                </div>
                <p className="text-lg mb-6 text-slate-200 leading-relaxed group-hover:text-white transition-colors">
                  "{testimonial.quote}"
                </p>
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-full bg-gradient-to-br from-blue-500 to-cyan-500 flex items-center justify-center text-white text-sm font-bold">
                    {testimonial.name.split(' ').map(n => n[0]).join('')}
                  </div>
                  <div>
                    <p className="font-bold text-white">{testimonial.name}</p>
                    <p className="text-slate-400 text-sm">{testimonial.role}</p>
                    <p className="text-blue-300 text-sm">{testimonial.institution}</p>
                  </div>
                </div>
              </div>
            </FadeIn>
          ))}
        </div>
      </div>
    </section>
  )
}
