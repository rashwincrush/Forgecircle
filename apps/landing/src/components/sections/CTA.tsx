'use client'

import { useState } from 'react'
import { Calendar, Download, MessageSquare, ArrowRight, Rocket } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

export default function CTA() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'submitting' | 'success' | 'error'>('idle')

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
      // Open email client with pre-filled message as fallback
      const subject = encodeURIComponent(
        activeForm === 'demo' ? 'Demo Request — Forgecircle' :
        activeForm === 'casestudy' ? 'Case Study Request — Forgecircle' :
        'Contact — Forgecircle'
      )
      const body = encodeURIComponent(
        `Name: ${data.name}\nEmail: ${data.email}\nInstitution: ${data.institution}\nRole: ${data.role}\n\nMessage:\n${data.message}`
      )
      window.location.href = `mailto:connect@forgecircle.in?subject=${subject}&body=${body}`
      setSubmitStatus('success')
      form.reset()
    } catch {
      setSubmitStatus('error')
    }
  }

  return (
    <section className="py-24 bg-theme-dark relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient-dark opacity-60" />
      <div className="absolute top-0 left-1/4 w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(13, 148, 136, 0.1)' }} />
      <div className="absolute bottom-0 right-1/4 w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(20, 184, 166, 0.1)', animationDelay: '3s' }} />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-white/10 text-teal-300 text-sm font-semibold mb-4 border border-white/10">
              Get Started
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
              Ready to Transform Your Alumni Community?
            </h2>
            <p className="text-xl text-slate-300 max-w-3xl mx-auto">
              Join our pilot program and unite your alumni community with Forgecircle.
            </p>
            <a
              href="https://app.forgecircle.in/explore"
              className="inline-flex items-center gap-2 mt-6 px-6 py-3 rounded-full bg-gradient-to-r from-teal-500 to-teal-600 text-white font-semibold text-sm hover:from-teal-400 hover:to-teal-500 transition-all hover:scale-105 shadow-lg"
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
              { id: 'demo' as const, icon: Calendar, title: 'Schedule Demo', desc: '20-minute walkthrough. See a launch partner\'s implementation. Ask questions.', gradient: 'from-teal-500 to-teal-600' },
              { id: 'casestudy' as const, icon: Download, title: 'Download Case Study', desc: 'Full case study PDF. Metrics and results. Stakeholder quotes.', gradient: 'from-teal-400 to-teal-600' },
              { id: 'contact' as const, icon: MessageSquare, title: 'Talk to Our Team', desc: 'No commitment. Understand your needs. Custom implementation discussion.', gradient: 'from-emerald-500 to-teal-600' },
            ].map((opt) => (
              <button
                key={opt.id}
                onClick={() => setActiveForm(opt.id)}
                className="group bg-white/5 backdrop-blur-sm p-8 rounded-2xl border border-white/10 hover:bg-white/10 hover:border-white/20 transition-all text-left hover:-translate-y-1"
              >
                <div className={`w-12 h-12 bg-gradient-to-br ${opt.gradient} rounded-xl flex items-center justify-center mb-4 shadow-lg group-hover:scale-110 transition-transform`}>
                  <opt.icon className="w-6 h-6 text-white" />
                </div>
                <h3 className="text-xl font-bold text-white mb-2">{opt.title}</h3>
                <p className="text-slate-400 text-sm leading-relaxed">{opt.desc}</p>
                <div className="mt-4 flex items-center text-teal-400 text-sm font-medium group-hover:text-teal-300 transition-colors">
                  Get Started
                  <ArrowRight className="w-4 h-4 ml-1 group-hover:translate-x-1 transition-transform" />
                </div>
              </button>
            ))}
          </div>
        </FadeIn>

        {/* Forms */}
        {activeForm && (
          <div className="fixed inset-0 bg-black/60 backdrop-blur-sm flex items-center justify-center z-[100] p-4">
            <FadeIn animation="scaleIn" duration={400}>
              <div className="bg-white rounded-2xl p-8 max-w-md w-full shadow-2xl">
                <h3 className="text-2xl font-bold text-gray-900 mb-2">
                  {activeForm === 'demo' && 'Schedule Your Demo'}
                  {activeForm === 'casestudy' && 'Download Case Study'}
                  {activeForm === 'contact' && 'Contact Our Team'}
                </h3>
                <p className="text-gray-600 mb-6">
                  {activeForm === 'demo' && 'Book a 20-minute walkthrough of the Forgecircle platform.'}
                  {activeForm === 'casestudy' && 'Enter your email to receive the launch partner case study.'}
                  {activeForm === 'contact' && 'Tell us about your needs and we\'ll get back to you.'}
                </p>
                <form className="space-y-4" onSubmit={handleSubmit}>
                  {submitStatus === 'success' && (
                    <div className="bg-green-50 border border-green-200 text-green-800 text-sm rounded-lg p-3">
                      Your email client has been opened. Please send the email to complete your request.
                    </div>
                  )}
                  {submitStatus === 'error' && (
                    <div className="bg-red-50 border border-red-200 text-red-800 text-sm rounded-lg p-3">
                      Something went wrong. Please email us directly at connect@forgecircle.in
                    </div>
                  )}
                  <input
                    type="text"
                    name="name"
                    placeholder="Your Name"
                    required
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
                  />
                  <input
                    type="email"
                    name="email"
                    placeholder="Email Address"
                    required
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
                  />
                  <input
                    type="text"
                    name="institution"
                    placeholder="Institution Name"
                    className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
                  />
                  <select name="role" className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none bg-white">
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
                      rows={4}
                      className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none resize-none"
                    />
                  )}
                  <button
                    type="submit"
                    disabled={submitStatus === 'submitting'}
                    className="w-full bg-teal-700 text-white py-3.5 rounded-xl font-semibold hover:bg-teal-800 transition-all shadow-lg hover:shadow-xl disabled:opacity-60"
                  >
                    {submitStatus === 'submitting' ? 'Opening email…' :
                    activeForm === 'demo' ? 'Schedule Demo' :
                    activeForm === 'casestudy' ? 'Download Case Study' :
                    'Send Message'}
                  </button>
                </form>
                <button
                  onClick={() => setActiveForm(null)}
                  className="mt-4 w-full text-gray-500 hover:text-gray-900 py-2 transition-colors text-sm font-medium"
                >
                  Cancel
                </button>
              </div>
            </FadeIn>
          </div>
        )}

        {/* Closing Message */}
        <FadeIn delay={200}>
          <div className="glass rounded-2xl p-8 text-center">
            <p className="text-lg text-slate-200 leading-relaxed max-w-3xl mx-auto">
              Forgecircle is currently in pilot with our launch partner institution. Let&apos;s explore what&apos;s possible for your alumni community.
            </p>
            <p className="text-teal-300 mt-4 font-semibold">
              No pricing surprises. No obligation. Just a conversation about value.
            </p>
          </div>
        </FadeIn>

        {/* Contact Info */}
        <FadeIn delay={250}>
          <div className="mt-12 grid md:grid-cols-2 gap-8 text-center">
            <div className="glass rounded-xl p-6 border border-white/10">
              <p className="text-slate-400 mb-2 text-sm">Email</p>
              <a href="mailto:connect@forgecircle.in" className="text-white font-semibold text-lg hover:text-teal-300 transition-colors hover:underline">
                connect@forgecircle.in
              </a>
            </div>
            <div className="glass rounded-xl p-6 border border-white/10">
              <p className="text-slate-400 mb-2 text-sm">Phone (Mon-Fri, 9am-5pm IST)</p>
              <a href="tel:+916369126439" className="text-white font-semibold text-lg hover:text-teal-300 transition-colors hover:underline">
                +91 63691 26439
              </a>
              <p className="text-slate-500 text-sm mt-1">WhatsApp available</p>
            </div>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
