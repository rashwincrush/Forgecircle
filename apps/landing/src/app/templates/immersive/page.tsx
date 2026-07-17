'use client'

import { useState, useEffect, useRef } from 'react'
import {
  ArrowRight,
  Check,
  X,
  Plus,
  Minus,
  Sparkles,
  Rocket,
  Zap,
  Star,
  TrendingUp,
  Heart,
} from 'lucide-react'
import {
  features,
  stats,
  problems,
  steps,
  testimonials,
  comparisons,
  faqs,
  ctaOptions,
} from '@/lib/institute-data'
import TemplateNav from '@/components/templates/shared/TemplateNav'
import TemplateFooter from '@/components/templates/shared/TemplateFooter'
import CTAModal from '@/components/templates/shared/CTAModal'
import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function BoldImmersiveTemplate() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [openFaq, setOpenFaq] = useState<number | null>(0)
  const [mousePos, setMousePos] = useState({ x: 0, y: 0 })
  const rafIdRef = useRef<number | null>(null)

  useEffect(() => {
    const handleMouseMove = (e: MouseEvent) => {
      if (rafIdRef.current === null) {
        rafIdRef.current = requestAnimationFrame(() => {
          setMousePos({ x: e.clientX, y: e.clientY })
          rafIdRef.current = null
        })
      }
    }
    window.addEventListener('mousemove', handleMouseMove, { passive: true })
    return () => {
      window.removeEventListener('mousemove', handleMouseMove)
      if (rafIdRef.current !== null) cancelAnimationFrame(rafIdRef.current)
    }
  }, [])

  return (
    <main className="min-h-screen bg-[#05030a]">
      <TemplateNav activeTemplate="immersive" theme="dark" />

      {/* Hero */}
      <section className="relative min-h-screen flex items-center justify-center pt-20 overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-br from-indigo-950 via-[#0B0B1A] to-black" />
        <div className="absolute inset-0 mesh-gradient-dark opacity-40" />
        <div
          className="absolute inset-0 opacity-20 pointer-events-none"
          style={{
            background: `radial-gradient(800px circle at ${mousePos.x}px ${mousePos.y}px, rgba(99, 102, 241, 0.2), transparent 40%)`,
          }}
        />
        <div className="absolute top-20 left-[10%] w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(99, 102, 241, 0.2)' }} />
        <div className="absolute bottom-20 right-[10%] w-[500px] h-[500px] rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(13, 148, 136, 0.15)', animationDelay: '2s' }} />
        <div className="absolute top-1/2 left-1/3 w-[600px] h-[600px] rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(236, 72, 153, 0.1)', animationDelay: '4s' }} />

        <div className="absolute inset-0 opacity-[0.03]" style={{
          backgroundImage: 'linear-gradient(rgba(255,255,255,0.1) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.1) 1px, transparent 1px)',
          backgroundSize: '80px 80px'
        }} />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 w-full py-32 text-center">
          <FadeIn animation="fadeUp" duration={900}>
            <span className="inline-flex items-center gap-2 px-4 py-2 rounded-full glass text-indigo-200 text-sm font-medium">
              <Sparkles className="w-4 h-4 text-indigo-400" />
              Built for Indian universities
            </span>
          </FadeIn>

          <FadeIn delay={200} animation="fadeUp">
            <h1 className="text-6xl sm:text-7xl lg:text-8xl font-bold leading-[1.05] text-white mt-8 mb-8 text-glow">
              The Future of Alumni.
              <br />
              <span className="bg-gradient-to-r from-indigo-400 via-teal-300 to-emerald-400 bg-clip-text text-transparent">
                Is Here.
              </span>
            </h1>
          </FadeIn>

          <FadeIn delay={400} animation="fadeUp">
            <p className="text-xl sm:text-2xl text-slate-300 leading-relaxed max-w-3xl mx-auto mb-12">
              Bold. Immersive. Alive. Forgecircle reimagines what an alumni community can be — not a
              database, but a living, breathing network that moves at the speed of your ambition.
            </p>
          </FadeIn>

          <FadeIn delay={600} animation="fadeUp">
            <div className="flex flex-col sm:flex-row gap-4 justify-center">
              <button
                onClick={() => setActiveForm('demo')}
                className="group inline-flex items-center justify-center px-10 py-5 bg-gradient-to-r from-indigo-600 to-teal-600 text-white font-bold rounded-2xl hover:from-indigo-500 hover:to-teal-500 transition-all shadow-2xl shadow-indigo-500/30 hover:shadow-indigo-500/50 text-lg"
              >
                <Rocket className="w-6 h-6 mr-2" />
                Enter the Future
                <ArrowRight className="w-6 h-6 ml-2 group-hover:translate-x-1 transition-transform" />
              </button>
              <button
                onClick={() => document.getElementById('features')?.scrollIntoView({ behavior: 'smooth' })}
                className="group inline-flex items-center justify-center px-10 py-5 glass text-white font-semibold rounded-2xl hover:bg-white/10 transition-all border border-white/20 text-lg"
              >
                <Zap className="w-6 h-6 mr-2" />
                Explore
              </button>
            </div>
          </FadeIn>

          <FadeIn delay={800} animation="fadeUp">
            <div className="mt-16 flex flex-wrap items-center justify-center gap-8 text-slate-400">
              <div className="flex items-center gap-2">
                <div className="flex -space-x-2">
                  {['AK', 'RS', 'SP', 'MP'].map((i) => (
                    <div
                      key={i}
                      className="w-8 h-8 rounded-full border-2 border-[#05030a] bg-gradient-to-br from-indigo-500 to-purple-500 flex items-center justify-center text-white text-xs font-bold"
                    >
                      {i}
                    </div>
                  ))}
                </div>
                <span className="text-sm">Pilot institutions onboarding</span>
              </div>
              <div className="flex items-center gap-2 text-sm">
                <Star className="w-4 h-4 text-amber-400 fill-amber-400" />
                <span className="text-white">6</span> modules · <span className="text-white">1</span> platform
              </div>
            </div>
          </FadeIn>

          {/* Floating cards */}
          <div className="absolute top-1/4 left-8 hidden xl:block animate-float">
            <div className="glass-dark rounded-2xl p-4 shadow-2xl border border-white/10">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-indigo-500 to-purple-500 flex items-center justify-center">
                  <Heart className="w-5 h-5 text-white" />
                </div>
                <div>
                  <div className="text-white font-bold text-sm">Mentorship matched</div>
                  <div className="text-slate-400 text-xs">Real-time</div>
                </div>
              </div>
            </div>
          </div>
          <div className="absolute bottom-1/4 right-8 hidden xl:block animate-float-slow">
            <div className="glass-dark rounded-2xl p-4 shadow-2xl border border-white/10">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-teal-500 to-emerald-500 flex items-center justify-center">
                  <TrendingUp className="w-5 h-5 text-white" />
                </div>
                <div>
                  <div className="text-white font-bold text-sm">Placements up</div>
                  <div className="text-emerald-400 text-xs">+47%</div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Immersive Stats */}
      <section className="py-24 bg-[#05030a] border-t border-white/5 relative overflow-hidden">
        <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full h-px bg-gradient-to-r from-transparent via-indigo-500/30 to-transparent" />
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-6">
            {stats.map((stat, index) => (
              <FadeIn key={stat.label} delay={index * 100} animation="fadeUp">
                <div className="glass-dark rounded-2xl p-8 text-center border border-indigo-500/20 hover:border-indigo-500/40 transition-colors glow-blue">
                  <div className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-2">
                    <AnimatedCounter value={stat.value} suffix={stat.suffix} className="text-white" />
                  </div>
                  <div className="text-lg font-semibold text-indigo-200">{stat.label}</div>
                  <div className="text-sm text-slate-400 mt-1">{stat.sublabel}</div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* The Shift */}
      <section className="py-32 bg-[#05030a] relative overflow-hidden">
        <div className="absolute inset-0 bg-gradient-to-b from-indigo-950/20 via-transparent to-transparent" />
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 text-center relative">
          <FadeIn>
            <span className="inline-block px-4 py-1.5 rounded-full bg-red-500/10 text-red-300 text-sm font-semibold mb-6 border border-red-500/20">
              The Old Way is Dead
            </span>
            <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-16">
              The world moved forward.
              <br />
              <span className="text-red-400">Alumni engagement didn&apos;t.</span>
            </h2>
          </FadeIn>

          <div className="grid md:grid-cols-2 gap-8 text-left">
            {problems.map((item, i) => (
              <FadeIn key={i} delay={i * 100} animation="fadeUp">
                <div className="flex items-start gap-4 p-6 rounded-2xl bg-gradient-to-br from-red-500/5 to-transparent border border-red-500/10 hover:border-red-500/30 transition-colors">
                  <X className="w-6 h-6 text-red-400 flex-shrink-0 mt-1" />
                  <p className="text-xl text-slate-300 leading-relaxed">{item}</p>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* Features */}
      <section id="features" className="py-32 bg-[#05030a] relative overflow-hidden">
        <div className="absolute inset-0 bg-[radial-gradient(circle_at_50%_50%,rgba(99,102,241,0.08),transparent_50%)]" />
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-indigo-500/10 text-indigo-300 text-sm font-semibold mb-4 border border-indigo-500/20">
                The New Reality
              </span>
              <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
                Six Pillars of the Future.
              </h2>
              <p className="text-xl text-slate-400 max-w-3xl mx-auto">
                Not features. Foundations. Everything your alumni community needs to thrive in a new era.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
            {features.map((feature, index) => {
              const Icon = feature.icon
              return (
                <FadeIn key={feature.title} delay={index * 100} animation="fadeUp">
                  <div className="group relative bg-gradient-to-br from-indigo-950/50 to-slate-900/50 p-8 rounded-3xl border border-white/10 hover:border-indigo-500/50 transition-all hover:-translate-y-2 hover:shadow-2xl hover:shadow-indigo-500/20 overflow-hidden">
                    <div className={`absolute inset-0 bg-gradient-to-br ${feature.gradient} opacity-0 group-hover:opacity-10 transition-opacity`} />
                    <div className={`relative w-16 h-16 bg-gradient-to-br ${feature.gradient} rounded-2xl flex items-center justify-center mb-6 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-8 h-8 text-white" />
                    </div>
                    <h3 className="relative text-2xl font-bold text-white mb-3 group-hover:text-indigo-300 transition-colors">
                      {feature.title}
                    </h3>
                    <p className="relative text-slate-400 leading-relaxed mb-4">{feature.description}</p>
                    <p className="relative text-sm text-slate-500 leading-relaxed">{feature.details}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* How it works */}
      <section className="py-32 bg-[#05030a] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-500/10 text-teal-300 text-sm font-semibold mb-4 border border-teal-500/20">
                The Path Forward
              </span>
              <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
                Three Steps. No Ceiling.
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8 relative">
            <div className="hidden md:block absolute top-20 left-[16%] right-[16%] h-1 bg-gradient-to-r from-indigo-500/30 via-cyan-500/30 to-emerald-500/30 rounded-full" />
            {steps.map((step, index) => {
              const Icon = step.icon
              return (
                <FadeIn key={step.title} delay={index * 200} animation="fadeUp">
                  <div className="relative glass-dark p-8 rounded-3xl border border-white/10 hover:border-indigo-500/30 transition-colors h-full group">
                    <div className="absolute -top-6 left-1/2 -translate-x-1/2 w-14 h-14 bg-gradient-to-br from-indigo-500 to-cyan-400 text-white rounded-full flex items-center justify-center text-2xl font-bold shadow-lg z-10 group-hover:scale-110 transition-transform">
                      {index + 1}
                    </div>
                    <div className="w-20 h-20 bg-gradient-to-br from-indigo-500/20 to-cyan-500/20 rounded-2xl flex items-center justify-center mb-6 mt-6 mx-auto">
                      <Icon className="w-10 h-10 text-indigo-300" />
                    </div>
                    <h3 className="text-2xl font-bold text-white text-center mb-3">{step.title}</h3>
                    <p className="text-slate-400 text-center mb-4">{step.description}</p>
                    <p className="text-sm text-slate-500 text-center">{step.details}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* Comparison */}
      <section className="py-32 bg-[#05030a] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-emerald-500/10 text-emerald-300 text-sm font-semibold mb-4 border border-emerald-500/20">
                Why the Future Wins
              </span>
              <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
                No Contest.
              </h2>
            </div>
          </FadeIn>

          <FadeIn delay={100}>
            <div className="glass-dark rounded-3xl overflow-hidden border border-white/10">
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="bg-indigo-950/50">
                      <th className="px-6 py-6 text-left font-semibold text-white text-lg">Feature</th>
                      <th className="px-6 py-6 text-center font-semibold text-white text-lg bg-gradient-to-r from-indigo-600/40 to-teal-600/40">
                        <div className="flex items-center justify-center gap-2">
                          <span className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" />
                          Forgecircle
                        </div>
                      </th>
                      <th className="px-6 py-6 text-center font-semibold text-slate-400">LinkedIn</th>
                      <th className="px-6 py-6 text-center font-semibold text-slate-400">Facebook</th>
                      <th className="px-6 py-6 text-center font-semibold text-slate-400">Manual</th>
                    </tr>
                  </thead>
                  <tbody>
                    {comparisons.map((item, index) => (
                      <tr
                        key={index}
                        className={`${index % 2 === 0 ? 'bg-white/[0.02]' : 'bg-white/[0.04]'} hover:bg-indigo-500/5 transition-colors`}
                      >
                        <td className="px-6 py-5 text-slate-300 font-medium text-lg">{item.feature}</td>
                        <td className="px-6 py-5 text-center bg-indigo-500/5">
                          {item.forgecircle ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400 mx-auto" />}
                        </td>
                        <td className="px-6 py-5 text-center">
                          {item.linkedin ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400/60 mx-auto" />}
                        </td>
                        <td className="px-6 py-5 text-center">
                          {item.facebook ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400/60 mx-auto" />}
                        </td>
                        <td className="px-6 py-5 text-center">
                          {item.manual ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400/60 mx-auto" />}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </FadeIn>
        </div>
      </section>

      {/* Testimonials */}
      <section className="py-32 bg-[#05030a] relative overflow-hidden">
        <div className="absolute inset-0 bg-[radial-gradient(circle_at_50%_50%,rgba(236,72,153,0.05),transparent_50%)]" />
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-pink-500/10 text-pink-300 text-sm font-semibold mb-4 border border-pink-500/20">
                Voices
              </span>
              <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
                They See the Future Too.
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8">
            {testimonials.map((t, index) => (
              <FadeIn key={index} delay={index * 100} animation="fadeUp">
                <div className="glass-dark rounded-3xl p-10 border border-white/10 hover:border-pink-500/30 transition-colors h-full">
                  <div className="text-5xl text-pink-500/40 font-serif mb-6">&quot;</div>
                  <p className="text-xl text-slate-300 leading-relaxed mb-8">{t.quote}</p>
                  <div className="flex items-center gap-4">
                    <div className="w-12 h-12 rounded-full bg-gradient-to-br from-indigo-500 to-pink-500 flex items-center justify-center text-white font-bold">
                      {t.initials}
                    </div>
                    <div>
                      <div className="font-bold text-white">{t.name}</div>
                      <div className="text-sm text-slate-500">{t.role}</div>
                    </div>
                  </div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* FAQ */}
      <section className="py-32 bg-[#05030a] relative">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-cyan-500/10 text-cyan-300 text-sm font-semibold mb-4 border border-cyan-500/20">
                FAQ
              </span>
              <h2 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-white mb-6">
                Questions?
              </h2>
            </div>
          </FadeIn>

          <div className="space-y-4">
            {faqs.map((faq, index) => (
              <FadeIn key={index} delay={index * 50} animation="fadeUp">
                <div className="glass-dark rounded-2xl border border-white/10 overflow-hidden">
                  <button
                    onClick={() => setOpenFaq(openFaq === index ? null : index)}
                    className="w-full flex items-center justify-between p-6 text-left hover:bg-white/5 transition-colors"
                  >
                    <span className="font-semibold text-white text-lg pr-4">{faq.question}</span>
                    {openFaq === index ? <Minus className="w-5 h-5 text-teal-400 flex-shrink-0" /> : <Plus className="w-5 h-5 text-slate-400 flex-shrink-0" />}
                  </button>
                  {openFaq === index && (
                    <div className="px-6 pb-6 text-slate-400 text-lg leading-relaxed">{faq.answer}</div>
                  )}
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* CTA */}
      <section id="cta" className="py-40 bg-[#05030a] relative overflow-hidden flex items-center">
        <div className="absolute inset-0 bg-gradient-to-br from-indigo-950/50 via-[#05030a] to-teal-950/50" />
        <div className="absolute inset-0 mesh-gradient-dark opacity-60" />
        <div className="absolute top-1/4 left-1/4 w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(99, 102, 241, 0.15)' }} />
        <div className="absolute bottom-1/4 right-1/4 w-[500px] h-[500px] rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(13, 148, 136, 0.1)', animationDelay: '3s' }} />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 w-full">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-white/10 text-white text-sm font-semibold mb-6 border border-white/10">
                The Future is Calling
              </span>
              <h2 className="text-5xl sm:text-6xl lg:text-8xl font-bold text-white mb-8 text-glow">
                The Future is Calling.
              </h2>
              <p className="text-xl sm:text-2xl text-slate-300 max-w-3xl mx-auto">
                Don&apos;t build another alumni database. Build a movement. Start with Forgecircle.
              </p>
            </div>
          </FadeIn>

          <FadeIn delay={150}>
            <div className="grid md:grid-cols-3 gap-8 max-w-5xl mx-auto">
              {ctaOptions.map((opt) => {
                const Icon = opt.icon
                return (
                  <button
                    key={opt.id}
                    onClick={() => setActiveForm(opt.id)}
                    className="group relative bg-white/5 backdrop-blur-sm p-8 rounded-3xl border border-white/10 hover:bg-white/10 transition-all text-left hover:-translate-y-2 overflow-hidden"
                  >
                    <div className="absolute inset-0 bg-gradient-to-br from-indigo-600/20 to-teal-600/20 opacity-0 group-hover:opacity-100 transition-opacity" />
                    <div className={`relative w-14 h-14 bg-gradient-to-br ${opt.gradient} rounded-2xl flex items-center justify-center mb-6 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-7 h-7 text-white" />
                    </div>
                    <h3 className="relative text-2xl font-bold text-white mb-3">{opt.title}</h3>
                    <p className="relative text-slate-400 leading-relaxed">{opt.desc}</p>
                    <div className="relative mt-4 flex items-center text-teal-400 font-medium group-hover:text-teal-300 transition-colors">
                      Get Started
                      <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
                    </div>
                  </button>
                )
              })}
            </div>
          </FadeIn>
        </div>
      </section>

      <TemplateFooter />
      {activeForm && <CTAModal key={activeForm} activeForm={activeForm} onClose={() => setActiveForm(null)} />}
    </main>
  )
}
