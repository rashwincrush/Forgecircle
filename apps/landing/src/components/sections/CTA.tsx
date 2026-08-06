'use client'

import { useState, useEffect } from 'react'
import { Calendar, Download, MessageSquare, ArrowRight, Rocket } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

export default function CTA() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'submitting' | 'success' | 'error'>('idle')

  // Auto-open the contact form when arriving via #cta-contact hash (from Pricing section CTAs)
  useEffect(() => {
    if (typeof window === 'undefined') return
    const checkHash = () => {
      if (window.location.hash === '#cta-contact') {
        setActiveForm('contact')
        // Clear the hash so the modal doesn't re-open on every render
        if (window.history.replaceState) {
          window.history.replaceState(null, '', window.location.pathname + window.location.search)
        }
      }
    }
    checkHash()
    window.addEventListener('hashchange', checkHash)
    return () => window.removeEventListener('hashchange', checkHash)
  }, [])

  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const form = e.currentTarget
    const formData = new FormData(form)
    const data = {
      name: formData.get('name') || '',
      email: formData.get('email') || '',
      institution: formData.get('institution') || '',
      role: formData.get('role') || '',
      message: formData.get('message') || '',
      type: activeForm,
    }

    setSubmitStatus('submitting')
    try {
      const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL || (typeof window !== 'undefined' && window.location.hostname.includes('forgecircle') ? 'https://iltiotswqntfjiflkhzf.supabase.co' : '')
      const response = await fetch(`${supabaseUrl}/functions/v1/lead-capture`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          name: data.name,
          email: data.email,
          institution: data.institution,
          role: data.role,
          message: data.message,
          type: activeForm,
        }),
      })
      if (response.ok) {
        setSubmitStatus('success')
        form.reset()
      } else {
        setSubmitStatus('error')
      }
    } catch {
      setSubmitStatus('error')
    }
  }

  return (
    <section id="cta" className="py-24 bg-white relative overflow-hidden scroll-mt-20">
      <div className="absolute top-0 left-1/4 w-96 h-96 bg-gray-100/40 rounded-full blur-3xl" />
      <div className="absolute bottom-0 right-1/4 w-96 h-96 bg-gray-100/30 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-semibold mb-4 border border-gray-200">
              Get Started
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              Ready to Transform Your Alumni Community?
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              Join our pilot program and unite your alumni community with ForgeCircle.
            </p>
            <a
              href="https://app.forgecircle.in/explore"
              className="inline-flex items-center gap-2 mt-6 px-6 py-3 rounded-xl bg-gray-900 text-white font-semibold text-sm hover:bg-gray-800 transition-all shadow-lg shadow-gray-900/20"
              data-testid="explore-cta"
            >
              <Rocket className="w-4 h-4" />
              Explore ForgeCircle in 15 minutes
              <ArrowRight className="w-4 h-4" />
            </a>
          </div>
        </FadeIn>

        <FadeIn delay={150}>
          <div className="grid md:grid-cols-3 gap-8 mb-16">
            {[
              { id: 'demo' as const, icon: Calendar, title: 'Schedule Demo', desc: '20-minute walkthrough. See a launch partner\'s implementation. Ask questions.' },
              { id: 'casestudy' as const, icon: Download, title: 'Download Case Study', desc: 'Full case study PDF. Metrics and results. Stakeholder quotes.' },
              { id: 'contact' as const, icon: MessageSquare, title: 'Talk to Our Team', desc: 'No commitment. Understand your needs. Custom implementation discussion.' },
            ].map((opt) => (
              <button
                key={opt.id}
                onClick={() => setActiveForm(opt.id)}
                className="group bg-white p-8 rounded-2xl border border-gray-100 shadow-sm hover:shadow-md hover:border-gray-300 transition-all text-left hover:-translate-y-1"
              >
                <div className="w-12 h-12 bg-gray-100 rounded-xl flex items-center justify-center mb-4 group-hover:scale-110 transition-transform">
                  <opt.icon className="w-6 h-6 text-gray-900" />
                </div>
                <h3 className="text-xl font-bold text-gray-900 mb-2">{opt.title}</h3>
                <p className="text-gray-600 text-sm leading-relaxed">{opt.desc}</p>
                <div className="mt-4 flex items-center text-gray-900 text-sm font-medium group-hover:text-gray-900 transition-colors">
                  Get Started
                  <ArrowRight className="w-4 h-4 ml-1 group-hover:translate-x-1 transition-transform" />
                </div>
              </button>
            ))}
          </div>
        </FadeIn>

        {/* Forms */}
        {activeForm && (
          <div className="fixed inset-0 bg-black/40 backdrop-blur-sm flex items-center justify-center z-[100] p-4" onClick={() => setActiveForm(null)}>
            <FadeIn animation="scaleIn" duration={400}>
              <div className="bg-white rounded-2xl p-8 max-w-md w-full shadow-2xl" onClick={(e) => e.stopPropagation()}>
                <div className="flex items-center justify-between mb-6">
                  <h3 className="text-2xl font-bold text-gray-900 font-serif">
                    {activeForm === 'demo' && 'Schedule Your Demo'}
                    {activeForm === 'casestudy' && 'Download Case Study'}
                    {activeForm === 'contact' && 'Contact Our Team'}
                  </h3>
                  <button onClick={() => setActiveForm(null)} className="text-gray-400 hover:text-gray-600">
                    <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" /></svg>
                  </button>
                </div>
                <p className="text-gray-600 mb-6">
                  {activeForm === 'demo' && 'Book a 20-minute walkthrough of the ForgeCircle platform.'}
                  {activeForm === 'casestudy' && 'Enter your email to receive the launch partner case study.'}
                  {activeForm === 'contact' && 'Tell us about your needs and we&apos;ll get back to you.'}
                </p>
                <form className="space-y-4" onSubmit={handleSubmit}>
                  {submitStatus === 'success' && (
                    <div className="bg-gray-100 border border-gray-300 text-gray-900 text-sm rounded-lg p-3">
                      Thank you! Your request has been submitted. We&apos;ll be in touch within 24 hours.
                    </div>
                  )}
                  {submitStatus === 'error' && (
                    <div className="bg-gray-100 border border-gray-300 text-gray-700 text-sm rounded-lg p-3">
                      Something went wrong. Please email us directly at connect@forgecircle.in
                    </div>
                  )}
                  <input
                    type="text"
                    name="name"
                    placeholder="Your Name"
                    required
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-gray-900 focus:border-transparent transition-all outline-none"
                  />
                  <input
                    type="email"
                    name="email"
                    placeholder="Email Address"
                    required
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-gray-900 focus:border-transparent transition-all outline-none"
                  />
                  <input
                    type="text"
                    name="institution"
                    placeholder="Institution Name"
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-gray-900 focus:border-transparent transition-all outline-none"
                  />
                  <select name="role" className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-gray-900 focus:border-transparent transition-all outline-none bg-white">
                    <option value="">Select Your Role</option>
                    <option value="provost">Provost</option>
                    <option value="director">Director of Alumni Relations</option>
                    <option value="vp">VP of Development</option>
                    <option value="other">Other</option>
                  </select>
                  {activeForm === 'contact' && (
                    <textarea
                      name="message"
                      placeholder="Your Message"
                      rows={3}
                      className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-gray-900 focus:border-transparent transition-all outline-none"
                    />
                  )}
                  <button
                    type="submit"
                    disabled={submitStatus === 'submitting'}
                    className="w-full px-6 py-3.5 bg-gray-900 text-white font-bold rounded-xl hover:bg-gray-800 transition-all disabled:opacity-60"
                  >
                    {submitStatus === 'submitting' ? 'Submitting...' : 'Submit'}
                  </button>
                </form>
              </div>
            </FadeIn>
          </div>
        )}
      </div>
    </section>
  )
}
