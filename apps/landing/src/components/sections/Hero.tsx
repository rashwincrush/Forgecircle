'use client'

import { useState, useEffect, useRef } from 'react'
import { Calendar, Download, ArrowRight, Sparkles, X } from 'lucide-react'
import Image from 'next/image'
import FadeIn from '@/components/FadeIn'

export default function Hero() {
  const [showDemoModal, setShowDemoModal] = useState(false)
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'submitting' | 'success'>('idle')
  const [mousePos, setMousePos] = useState({ x: 0, y: 0 })
  const pendingMousePos = useRef({ x: 0, y: 0 })

  useEffect(() => {
    let rafId: number | null = null
    const handleMouseMove = (e: MouseEvent) => {
      pendingMousePos.current = { x: e.clientX, y: e.clientY }
      if (rafId === null) {
        rafId = requestAnimationFrame(() => {
          setMousePos(pendingMousePos.current)
          rafId = null
        })
      }
    }
    window.addEventListener('mousemove', handleMouseMove, { passive: true })
    return () => {
      window.removeEventListener('mousemove', handleMouseMove)
      if (rafId !== null) cancelAnimationFrame(rafId)
    }
  }, [])

  // Escape key + body scroll lock for modal
  useEffect(() => {
    if (!showDemoModal) return
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setShowDemoModal(false)
    }
    document.addEventListener('keydown', handleEsc)
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', handleEsc)
      document.body.style.overflow = ''
    }
  }, [showDemoModal])

  const handleDemoSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const form = e.currentTarget
    const formData = new FormData(form)
    const data = {
      name: formData.get('name') || '',
      email: formData.get('email') || '',
      institution: formData.get('institution') || '',
      role: formData.get('role') || '',
    }

    setSubmitStatus('submitting')
    try {
      const subject = encodeURIComponent('Demo Request — Forgecircle')
      const body = encodeURIComponent(
        `Name: ${data.name}\nEmail: ${data.email}\nInstitution: ${data.institution}\nRole: ${data.role}`
      )
      window.location.href = `mailto:connect@forgecircle.in?subject=${subject}&body=${body}`
      setSubmitStatus('success')
      form.reset()
    } catch {
      setSubmitStatus('idle')
    }
  }

  const scrollToCTA = () => {
    const el = document.getElementById('cta')
    if (el) {
      const top = el.getBoundingClientRect().top + window.scrollY - 80
      window.scrollTo({ top, behavior: 'smooth' })
    }
  }

  return (
    <section className="relative min-h-screen flex items-center overflow-hidden bg-theme-dark">
      {/* Animated mesh gradient background */}
      <div className="absolute inset-0">
        <div className="absolute inset-0 mesh-gradient-dark opacity-60" />
        <div
          className="absolute inset-0 opacity-30"
          style={{
            background: `radial-gradient(600px circle at ${mousePos.x}px ${mousePos.y}px, color-mix(in srgb, var(--c1) 15%, transparent), transparent 40%)`,
          }}
        />
        {/* Floating orbs */}
        <div className="absolute top-20 left-[10%] w-72 h-72 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(13, 148, 136, 0.2)' }} />
        <div className="absolute bottom-20 right-[15%] w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(20, 184, 166, 0.1)', animationDelay: '2s' }} />
        <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[800px] h-[800px] bg-indigo-500/5 rounded-full blur-3xl animate-mesh-breathe" style={{ animationDelay: '4s' }} />
      </div>

      {/* Grid pattern overlay */}
      <div className="absolute inset-0 opacity-[0.03]" style={{
        backgroundImage: 'linear-gradient(rgba(255,255,255,0.1) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.1) 1px, transparent 1px)',
        backgroundSize: '60px 60px'
      }} />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-32 lg:py-40 w-full">
        <div className="grid lg:grid-cols-2 gap-16 items-center">
          {/* Left Content */}
          <FadeIn animation="fadeUp" duration={900}>
            <div className="space-y-8">
              <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full glass text-teal-200 text-sm font-medium">
                <Sparkles className="w-4 h-4 text-teal-400" />
                Built for Indian universities — piloted with a launch partner
              </div>

              <h1 className="text-5xl sm:text-6xl lg:text-7xl font-bold leading-[1.1] text-white">
                Unify Your{' '}
                <span className="bg-gradient-to-r from-teal-400 via-teal-300 to-emerald-400 bg-clip-text text-transparent">
                  Alumni
                </span>
                . Strengthen Your Institution.
              </h1>

              <p className="text-xl sm:text-2xl text-slate-300 leading-relaxed max-w-xl">
                The platform built <span className="text-teal-400 font-semibold">FOR Indian universities</span>. Proven with a launch partner. Ready for yours.
              </p>

              <div className="flex flex-col sm:flex-row gap-4">
                <button
                  onClick={() => setShowDemoModal(true)}
                  className="group inline-flex items-center justify-center px-8 py-4 bg-white text-teal-900 font-bold rounded-xl hover:bg-teal-50 transition-all glow-shadow-primary animate-pulse-glow"
                >
                  <Calendar className="w-5 h-5 mr-2" />
                  See Live Demo
                  <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
                </button>
                <button
                  onClick={scrollToCTA}
                  className="group inline-flex items-center justify-center px-8 py-4 glass text-white font-semibold rounded-xl hover:bg-white/10 transition-all border border-white/20"
                >
                  <Download className="w-5 h-5 mr-2" />
                  Download Case Study
                </button>
              </div>

              {/* Social proof mini */}
              <div className="flex items-center gap-4 pt-4">
                <div className="flex -space-x-3">
                  {[1, 2, 3, 4].map((i) => (
                    <div
                      key={i}
                      className="w-10 h-10 rounded-full border-2 border-[var(--c-bg)] bg-gradient-to-br from-teal-500 to-teal-400 flex items-center justify-center text-white text-xs font-bold"
                    >
                      {['AK', 'RS', 'SP', 'MP'][i - 1]}
                    </div>
                  ))}
                </div>
                <p className="text-slate-400 text-sm">
                  <span className="text-white font-semibold">Now onboarding</span> pilot institutions
                </p>
              </div>
            </div>
          </FadeIn>

          {/* Right Content - Product Visual */}
          <FadeIn animation="fadeLeft" delay={300} duration={1000}>
            <div className="relative">
              {/* Main dashboard card */}
              <div className="relative bg-slate-800/50 backdrop-blur-xl rounded-2xl border border-slate-700/50 p-6 shadow-2xl">
                <div className="flex items-center gap-2 mb-4">
                  <div className="w-3 h-3 rounded-full bg-red-400" />
                  <div className="w-3 h-3 rounded-full bg-yellow-400" />
                  <div className="w-3 h-3 rounded-full bg-green-400" />
                  <div className="ml-auto text-xs text-slate-400">Forgecircle Dashboard</div>
                </div>

                {/* Dashboard content mockup */}
                <div className="space-y-4">
                  <div className="grid grid-cols-3 gap-3">
                    {[
                      { label: 'Alumni', value: 'Live', color: 'from-teal-500 to-teal-600' },
                      { label: 'Mentors', value: 'Active', color: 'from-teal-400 to-teal-500' },
                      { label: 'Events', value: 'Live', color: 'from-emerald-500 to-emerald-600' },
                    ].map((stat) => (
                      <div key={stat.label} className="bg-slate-900/60 rounded-xl p-4 border border-slate-700/50">
                        <div className={`text-2xl font-bold bg-gradient-to-r ${stat.color} bg-clip-text text-transparent`}>
                          {stat.value}
                        </div>
                        <div className="text-xs text-slate-400 mt-1">{stat.label}</div>
                      </div>
                    ))}
                  </div>

                  <div className="bg-slate-900/40 rounded-xl p-4 border border-slate-700/50">
                    <div className="flex items-center justify-between mb-3">
                      <span className="text-sm text-slate-300 font-medium">Engagement Growth</span>
                      <span className="text-xs text-emerald-400 font-semibold">Pilot</span>
                    </div>
                    <div className="flex items-end gap-1 h-20">
                      {[40, 55, 45, 70, 60, 85, 75, 90].map((h, i) => (
                        <div
                          key={i}
                          className="flex-1 bg-gradient-to-t from-teal-600/60 to-teal-400/60 rounded-t-sm transition-all hover:from-teal-500 hover:to-teal-400"
                          style={{ height: `${h}%`, animationDelay: `${i * 100}ms` }}
                        />
                      ))}
                    </div>
                  </div>

                  <div className="flex gap-3">
                    <div className="flex-1 bg-slate-900/40 rounded-xl p-3 border border-slate-700/50 flex items-center gap-3">
                      <div className="w-8 h-8 rounded-full bg-teal-500/20 flex items-center justify-center">
                        <Sparkles className="w-4 h-4 text-teal-400" />
                      </div>
                      <div>
                        <div className="text-xs text-slate-300 font-medium">Education Matching</div>
                        <div className="text-[10px] text-slate-500">Free, no setup</div>
                      </div>
                    </div>
                    <div className="flex-1 bg-slate-900/40 rounded-xl p-3 border border-slate-700/50 flex items-center gap-3">
                      <div className="w-8 h-8 rounded-full bg-emerald-500/20 flex items-center justify-center">
                        <Calendar className="w-4 h-4 text-emerald-400" />
                      </div>
                      <div>
                        <div className="text-xs text-slate-300 font-medium">Next Event</div>
                        <div className="text-[10px] text-slate-500">In 2 days</div>
                      </div>
                    </div>
                  </div>
                </div>
              </div>

              {/* Floating stat cards */}
              <div className="absolute -bottom-6 -left-6 glass-card p-4 rounded-xl shadow-xl animate-float-slow">
                <div className="text-3xl font-bold text-teal-700">40%</div>
                <div className="text-sm text-gray-600">Engagement Increase</div>
              </div>
              <div className="absolute -top-6 -right-6 glass-card p-4 rounded-xl shadow-xl animate-float">
                <div className="text-3xl font-bold text-teal-600">3.2x</div>
                <div className="text-sm text-gray-600">Job Placements</div>
              </div>
            </div>
          </FadeIn>
        </div>
      </div>

      {/* Scroll indicator */}
      <div className="absolute bottom-8 left-1/2 -translate-x-1/2 flex flex-col items-center gap-2 text-slate-400">
        <span className="text-xs tracking-widest uppercase">Scroll to explore</span>
        <div className="w-6 h-10 rounded-full border-2 border-slate-500 flex justify-center pt-2">
          <div className="w-1.5 h-1.5 rounded-full bg-slate-400 animate-bounce" />
        </div>
      </div>

      {/* Demo Modal */}
      {showDemoModal && (
        <div
          className="fixed inset-0 bg-black/60 backdrop-blur-sm flex items-center justify-center z-[100] p-4 animate-fadeIn"
          onClick={() => setShowDemoModal(false)}
        >
          <FadeIn animation="scaleIn" duration={400}>
            <div
              className="bg-white rounded-2xl p-8 max-w-md w-full shadow-2xl relative"
              onClick={(e) => e.stopPropagation()}
            >
              <button
                onClick={() => setShowDemoModal(false)}
                aria-label="Close"
                className="absolute top-4 right-4 w-8 h-8 rounded-full bg-gray-100 hover:bg-gray-200 flex items-center justify-center text-gray-500 hover:text-gray-700 transition-colors"
              >
                <X className="w-5 h-5" />
              </button>
              <h3 className="text-2xl font-bold text-gray-900 mb-2">Schedule Your Demo</h3>
              <p className="text-gray-600 mb-6">Book a 20-minute walkthrough of the Forgecircle platform.</p>
              <form className="space-y-4" onSubmit={handleDemoSubmit}>
                {submitStatus === 'success' && (
                  <div className="bg-green-50 border border-green-200 text-green-800 text-sm rounded-lg p-3">
                    Your email client has been opened. Please send the email to complete your request.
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
                <button
                  type="submit"
                  disabled={submitStatus === 'submitting'}
                  className="w-full bg-teal-700 text-white py-3.5 rounded-xl font-semibold hover:bg-teal-800 transition-all shadow-lg hover:shadow-xl disabled:opacity-60"
                >
                  {submitStatus === 'submitting' ? 'Opening email…' : 'Schedule Demo'}
                </button>
              </form>
              <button
                onClick={() => setShowDemoModal(false)}
                className="mt-4 w-full text-gray-500 hover:text-gray-900 py-2 transition-colors text-sm font-medium"
              >
                Cancel
              </button>
            </div>
          </FadeIn>
        </div>
      )}
    </section>
  )
}
