export default function TrustedBy() {
  const testimonials = [
    {
      name: 'Dr. R. Kumar',
      role: 'Registrar',
      institution: 'Launch Partner Institution',
      quote: 'Forgecircle has transformed how we engage with our 50,000+ alumni. The platform is intuitive, powerful, and specifically designed for Indian institutions.'
    },
    {
      name: 'Prof. S. Sharma',
      role: 'Director of Alumni Relations',
      institution: 'Leading Technical Institute',
      quote: 'The mentorship program alone has increased our student placement rate by 200%. Our alumni are now actively involved in shaping the next generation.'
    },
    {
      name: 'Ms. A. Patel',
      role: 'VP of Development',
      institution: 'Premier Business School',
      quote: 'We saw a 180% increase in alumni donations within the first year. Forgecircle made it easy to keep our community engaged and informed.'
    }
  ]

  return (
    <section className="py-20 bg-gradient-to-br from-blue-900 to-blue-800 text-white">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold mb-4">
            Trusted by Leading Indian Institutions
          </h2>
          <p className="text-xl text-blue-100 max-w-3xl mx-auto">
            Join the universities that are transforming their alumni engagement with Forgecircle.
          </p>
        </div>

        {/* Stats */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-8 mb-16">
          <div className="text-center">
            <div className="text-4xl sm:text-5xl font-bold mb-2">50,000+</div>
            <p className="text-blue-200">Alumni on Platform</p>
          </div>
          <div className="text-center">
            <div className="text-4xl sm:text-5xl font-bold mb-2">450+</div>
            <p className="text-blue-200">Active Mentors</p>
          </div>
          <div className="text-center">
            <div className="text-4xl sm:text-5xl font-bold mb-2">35,000+</div>
            <p className="text-blue-200">Verified Profiles</p>
          </div>
          <div className="text-center">
            <div className="text-4xl sm:text-5xl font-bold mb-2">99.9%</div>
            <p className="text-blue-200">Uptime</p>
          </div>
        </div>

        {/* Logos Grid */}
        <div className="bg-white/10 backdrop-blur-sm rounded-xl p-8 mb-16">
          <p className="text-center text-blue-200 mb-8 font-semibold">Trusted by institutions across India</p>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-8 items-center justify-items-center">
            <div className="bg-white p-6 rounded-lg w-full h-24 flex items-center justify-center">
              <div className="text-center">
                <div className="text-3xl mb-1">🎓</div>
                <p className="text-gray-800 font-bold text-sm">Launch Partner</p>
              </div>
            </div>
            <div className="bg-white/50 p-6 rounded-lg w-full h-24 flex items-center justify-center border-2 border-dashed border-white/30">
              <p className="text-blue-200 text-sm font-semibold">Your Institution</p>
            </div>
            <div className="bg-white/50 p-6 rounded-lg w-full h-24 flex items-center justify-center border-2 border-dashed border-white/30">
              <p className="text-blue-200 text-sm font-semibold">Your Institution</p>
            </div>
            <div className="bg-white/50 p-6 rounded-lg w-full h-24 flex items-center justify-center border-2 border-dashed border-white/30">
              <p className="text-blue-200 text-sm font-semibold">Your Institution</p>
            </div>
          </div>
        </div>

        {/* Testimonials */}
        <div className="grid md:grid-cols-3 gap-8">
          {testimonials.map((testimonial, index) => (
            <div key={index} className="bg-white/10 backdrop-blur-sm p-8 rounded-xl border border-white/20">
              <div className="mb-4">
                <svg className="w-8 h-8 text-blue-300" fill="currentColor" viewBox="0 0 24 24">
                  <path d="M14.017 21v-7.391c0-5.704 3.731-9.57 8.983-10.609l.995 2.151c-2.432.917-3.995 3.638-3.995 5.849h4v10h-9.983zm-14.017 0v-7.391c0-5.704 3.748-9.57 9-10.609l.996 2.151c-2.433.917-3.996 3.638-3.996 5.849h3.983v10h-9.983z" />
                </svg>
              </div>
              <p className="text-lg mb-6 text-blue-100 leading-relaxed">"{testimonial.quote}"</p>
              <div>
                <p className="font-bold text-white">{testimonial.name}</p>
                <p className="text-blue-200 text-sm">{testimonial.role}</p>
                <p className="text-blue-300 text-sm">{testimonial.institution}</p>
              </div>
            </div>
          ))}
        </div>
      </div>
    </section>
  )
}
