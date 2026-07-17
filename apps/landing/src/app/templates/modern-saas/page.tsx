'use client'

import { useState, useEffect, useRef } from 'react'
import {
  Calendar,
  ArrowRight,
  Check,
  X,
  Play,
  Plus,
  Minus,
  Sparkles,
  Monitor,
  Rocket,
  Zap,
} from 'lucide-react'
import {
  features,
  stats,
  problems,
  impacts,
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

export default function ModernSaaSTemplate() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [openFaq, setOpenFaq] = useState<number | null>(0)
  const [expandedFeature, setExpandedFeature] = useState<number | null>(null)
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
    <main className="min-h-screen bg-[#0B1120]">
      <TemplateNav activeTemplate="modern-saas" theme="dark" />

      {/* Hero */}
      <section className="relative min-h-screen flex items-center pt-20 overflow-hidden bg-[#0B1120]">
        <div className="absolute inset-0 mesh-gradient-dark opacity-50" />
        <div
          className="absolute inset-0 opacity-20 pointer-events-none"
          style={{
            background: `radial-gradient(700px circle at ${mousePos.x}px ${mousePos.y}px, rgba(20, 184, 166, 0.15), transparent 40%)`,
          }}
        />
        <div className="absolute top-20 left-[10%] w-72 h-72 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(13, 148, 136, 0.2)' }} />
        <div className="absolute bottom-20 right-[15%] w-96 h-96 rounded-full blur-3xl animate-mesh-breathe" style={{ backgroundColor: 'rgba(20, 184, 166, 0.1)', animationDelay: '2s' }} />
        <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[800px] h-[800px] bg-indigo-500/5 rounded-full blur-3xl animate-mesh-breathe" style={{ animationDelay: '4s' }} />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 w-full py-32">
          <div className="grid lg:grid-cols-2 gap-16 items-center">
            <FadeIn animation="fadeUp" duration={900}>
              <div className="space-y-8">
                <span className="inline-flex items-center gap-2 px-4 py-2 rounded-full glass text-teal-200 text-sm font-medium">
                  <Sparkles className="w-4 h-4 text-teal-400" />
                  6 modules. 1 login. 0 spreadsheets.
                </span>

                <h1 className="text-5xl sm:text-6xl lg:text-7xl font-bold leading-[1.1] text-white">
                  The Alumni{' '}
                  <span className="bg-gradient-to-r from-teal-400 via-cyan-300 to-emerald-400 bg-clip-text text-transparent">
                    Platform
                  </span>
                  .<br />
                  Built Like the Best SaaS.
                </h1>

                <p className="text-xl sm:text-2xl text-slate-300 leading-relaxed max-w-xl">
                  Forgecircle is the product your alumni office has been waiting for — designed, engineered,
                  and supported like a modern SaaS company.
                </p>

                <div className="flex flex-col sm:flex-row gap-4">
                  <button
                    onClick={() => setActiveForm('demo')}
                    className="group inline-flex items-center justify-center px-8 py-4 bg-white text-teal-900 font-bold rounded-xl hover:bg-teal-50 transition-all glow-shadow-primary animate-pulse-glow"
                  >
                    <Calendar className="w-5 h-5 mr-2" />
                    See Live Demo
                    <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
                  </button>
                  <button
                    onClick={() => document.getElementById('features')?.scrollIntoView({ behavior: 'smooth' })}
                    className="group inline-flex items-center justify-center px-8 py-4 glass text-white font-semibold rounded-xl hover:bg-white/10 transition-all border border-white/20"
                  >
                    <Monitor className="w-5 h-5 mr-2" />
                    Explore Features
                  </button>
                </div>

                <div className="flex items-center gap-4 pt-4">
                  <div className="flex -space-x-3">
                    {['AK', 'RS', 'SP', 'MP'].map((i) => (
                      <div
                        key={i}
                        className="w-10 h-10 rounded-full border-2 border-[#0B1120] bg-gradient-to-br from-teal-500 to-teal-400 flex items-center justify-center text-white text-xs font-bold"
                      >
                        {i}
                      </div>
                    ))}
                  </div>
                  <p className="text-slate-400 text-sm">
                    <span className="text-white font-semibold">Now onboarding</span> pilot institutions
                  </p>
                </div>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={300} duration={1000}>
              <div className="relative">
                <div className="relative bg-slate-800/50 backdrop-blur-xl rounded-2xl border border-slate-700/50 p-6 shadow-2xl">
                  <div className="flex items-center gap-2 mb-4">
                    <div className="w-3 h-3 rounded-full bg-red-400" />
                    <div className="w-3 h-3 rounded-full bg-yellow-400" />
                    <div className="w-3 h-3 rounded-full bg-green-400" />
                    <div className="ml-auto text-xs text-slate-400">Forgecircle Dashboard</div>
                  </div>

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

                    <div className="bg-slate-900/60 rounded-xl p-4 border border-slate-700/50">
                      <div className="flex items-center justify-between mb-3">
                        <span className="text-sm text-slate-300">Network Growth</span>
                        <span className="text-xs text-emerald-400 font-semibold">+24%</span>
                      </div>
                      <div className="h-2 bg-slate-700 rounded-full overflow-hidden">
                        <div className="h-full w-3/4 bg-gradient-to-r from-teal-500 to-cyan-400 rounded-full" />
                      </div>
                    </div>

                    <div className="space-y-2">
                      {['Job: Product Manager at Google', 'Mentorship: Session booked', 'Event: Alumni Meetup Mumbai'].map((item) => (
                        <div key={item} className="flex items-center gap-3 p-2 rounded-lg bg-slate-900/40 border border-slate-700/30">
                          <div className="w-2 h-2 rounded-full bg-teal-400" />
                          <span className="text-sm text-slate-300">{item}</span>
                        </div>
                      ))}
                    </div>
                  </div>
                </div>

                <div className="absolute -top-6 -right-6 bg-gradient-to-br from-teal-500 to-cyan-400 rounded-2xl p-4 shadow-xl animate-float">
                  <Rocket className="w-6 h-6 text-white" />
                </div>
                <div className="absolute -bottom-6 -left-6 glass-dark rounded-2xl p-4 shadow-xl animate-float-slow">
                  <Zap className="w-6 h-6 text-teal-300" />
                </div>
              </div>
            </FadeIn>
          </div>
        </div>
      </section>

      {/* Stats */}
      <section className="py-20 bg-[#0B1120] border-t border-slate-800/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-6">
            {stats.map((stat, index) => (
              <FadeIn key={stat.label} delay={index * 100} animation="fadeUp">
                <div className="glass-dark rounded-2xl p-6 text-center hover:border-teal-500/30 transition-colors">
                  <div className="text-3xl sm:text-4xl font-bold text-white mb-2">
                    <AnimatedCounter value={stat.value} suffix={stat.suffix} className="text-white" />
                  </div>
                  <div className="text-lg font-semibold text-teal-100">{stat.label}</div>
                  <div className="text-sm text-slate-400 mt-1">{stat.sublabel}</div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* Problem */}
      <section className="py-24 bg-[#0B1120] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-red-500/10 text-red-300 text-sm font-semibold mb-4 border border-red-500/20">
                The Problem
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                The Alumni Engagement Stack is Broken
              </h2>
              <p className="text-xl text-slate-400 max-w-3xl mx-auto">
                Scattered tools, manual processes, and generic platforms that don&apos;t understand universities.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 gap-8">
            <FadeIn animation="fadeRight" delay={200}>
              <div className="glass-dark rounded-2xl p-8 border border-red-500/10">
                <h3 className="text-2xl font-bold text-white mb-6">Why the Old Way Fails</h3>
                <div className="space-y-4">
                  {problems.map((item, i) => (
                    <div key={i} className="flex items-start gap-4 p-4 rounded-xl bg-slate-900/50">
                      <X className="w-5 h-5 text-red-400 flex-shrink-0 mt-0.5" />
                      <p className="text-slate-300">{item}</p>
                    </div>
                  ))}
                </div>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={300}>
              <div className="glass-dark rounded-2xl p-8 border border-emerald-500/10">
                <h3 className="text-2xl font-bold text-white mb-6">Why the New Way Wins</h3>
                <div className="space-y-4">
                  {impacts.map((item, i) => (
                    <div key={i} className="flex items-start gap-4 p-4 rounded-xl bg-slate-900/50">
                      <Check className="w-5 h-5 text-emerald-400 flex-shrink-0 mt-0.5" />
                      <p className="text-slate-300">{item}</p>
                    </div>
                  ))}
                </div>
              </div>
            </FadeIn>
          </div>
        </div>
      </section>

      {/* Features */}
      <section id="features" className="py-24 bg-[#0B1120] relative overflow-hidden">
        <div className="absolute inset-0 mesh-gradient-dark opacity-30" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-500/10 text-teal-300 text-sm font-semibold mb-4 border border-teal-500/20">
                Product
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                Six Modules. One Platform.
              </h2>
              <p className="text-xl text-slate-400 max-w-3xl mx-auto">
                Everything your alumni team needs in one modern product. No more Frankenstein stacks.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
            {features.map((feature, index) => {
              const Icon = feature.icon
              const isExpanded = expandedFeature === index
              return (
                <FadeIn key={feature.title} delay={index * 100} animation="fadeUp">
                  <button
                    onClick={() => setExpandedFeature(isExpanded ? null : index)}
                    className="group w-full text-left bg-slate-800/40 backdrop-blur-sm p-8 rounded-2xl border border-slate-700/50 hover:border-teal-500/50 transition-all hover:-translate-y-1 hover:shadow-2xl hover:shadow-teal-500/10 relative overflow-hidden"
                  >
                    <div className={`absolute top-0 left-0 right-0 h-1 bg-gradient-to-r ${feature.gradient}`} />
                    <div className={`w-14 h-14 bg-gradient-to-br ${feature.gradient} rounded-xl flex items-center justify-center mb-6 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-7 h-7 text-white" />
                    </div>
                    <h3 className="text-xl font-bold text-white mb-3 group-hover:text-teal-300 transition-colors">
                      {feature.title}
                    </h3>
                    <p className="text-slate-400 mb-4 leading-relaxed">{feature.description}</p>
                    <div className={`overflow-hidden transition-all ${isExpanded ? 'max-h-40 opacity-100' : 'max-h-0 opacity-0'}`}>
                      <p className="text-sm text-slate-500 leading-relaxed pt-2 border-t border-slate-700/50">{feature.details}</p>
                    </div>
                    <div className="mt-4 flex items-center text-teal-400 text-sm font-medium">
                      {isExpanded ? 'Show less' : 'See details'}
                      {isExpanded ? <Minus className="w-4 h-4 ml-2" /> : <Plus className="w-4 h-4 ml-2" />}
                    </div>
                  </button>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* How it works */}
      <section className="py-24 bg-[#0B1120] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-cyan-500/10 text-cyan-300 text-sm font-semibold mb-4 border border-cyan-500/20">
                How It Works
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                From Sign-Up to Impact in Three Steps
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8 relative">
            <div className="hidden md:block absolute top-16 left-[16%] right-[16%] h-0.5 bg-gradient-to-r from-teal-500/30 via-cyan-500/30 to-emerald-500/30" />
            {steps.map((step, index) => {
              const Icon = step.icon
              return (
                <FadeIn key={step.title} delay={index * 200} animation="fadeUp">
                  <div className="relative glass-dark p-8 rounded-2xl border border-slate-700/50 h-full hover:border-teal-500/30 transition-colors group">
                    <div className="absolute -top-5 left-1/2 -translate-x-1/2 w-10 h-10 bg-gradient-to-br from-teal-500 to-cyan-400 text-white rounded-full flex items-center justify-center text-lg font-bold shadow-lg z-10 group-hover:scale-110 transition-transform">
                      {index + 1}
                    </div>
                    <div className="w-16 h-16 bg-gradient-to-br from-teal-500/20 to-cyan-500/20 rounded-xl flex items-center justify-center mb-6 shadow-sm mt-4">
                      <Icon className="w-8 h-8 text-teal-300" />
                    </div>
                    <h3 className="text-xl font-bold text-white mb-3">{step.title}</h3>
                    <p className="text-slate-300 mb-4">{step.description}</p>
                    <p className="text-sm text-slate-500">{step.details}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>

          <FadeIn delay={200}>
            <div className="mt-20 glass-dark rounded-2xl p-8 lg:p-12 relative overflow-hidden">
              <div className="absolute inset-0 mesh-gradient-dark opacity-40" />
              <div className="relative grid lg:grid-cols-2 gap-8 items-center">
                <div>
                  <span className="inline-block px-3 py-1 rounded-full bg-white/10 text-teal-200 text-sm font-medium mb-4 border border-white/10">
                    Watch Demo
                  </span>
                  <h3 className="text-2xl sm:text-3xl font-bold text-white mb-4">See Forgecircle in Action</h3>
                  <p className="text-slate-400 mb-8 leading-relaxed">
                    Watch a 2-minute demo of how Forgecircle transforms alumni engagement for Indian universities.
                  </p>
                  <button
                    onClick={() => setActiveForm('demo')}
                    className="inline-flex items-center justify-center px-8 py-4 bg-white text-slate-900 font-semibold rounded-xl hover:bg-teal-50 transition-all shadow-lg hover:shadow-xl group"
                  >
                    <div className="w-8 h-8 rounded-full bg-teal-600 flex items-center justify-center mr-3 group-hover:scale-110 transition-transform">
                      <Play className="w-4 h-4 text-white ml-0.5" />
                    </div>
                    Watch Demo Video
                  </button>
                </div>
                <div className="aspect-video bg-slate-900/50 rounded-xl flex items-center justify-center border border-slate-700/50 relative overflow-hidden group">
                  <div className="absolute inset-0 bg-gradient-to-br from-teal-600/20 to-cyan-400/20 opacity-0 group-hover:opacity-100 transition-opacity" />
                  <div className="text-center relative z-10">
                    <div className="w-16 h-16 rounded-full bg-white/10 backdrop-blur-sm flex items-center justify-center mx-auto mb-4 border border-white/20 group-hover:scale-110 transition-transform">
                      <Play className="w-7 h-7 text-white ml-1" />
                    </div>
                    <p className="text-slate-300 font-medium">2-Minute Platform Walkthrough</p>
                  </div>
                </div>
              </div>
            </div>
          </FadeIn>
        </div>
      </section>

      {/* Comparison */}
      <section className="py-24 bg-[#0B1120] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-indigo-500/10 text-indigo-300 text-sm font-semibold mb-4 border border-indigo-500/20">
                Compare
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                Forgecircle vs The Old Way
              </h2>
            </div>
          </FadeIn>

          <FadeIn delay={100}>
            <div className="glass-dark rounded-2xl overflow-hidden border border-slate-700/50">
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="bg-slate-900/80">
                      <th className="px-6 py-5 text-left font-semibold text-white">Feature</th>
                      <th className="px-6 py-5 text-center font-semibold bg-teal-700/30 text-teal-100">
                        <div className="flex items-center justify-center gap-2">
                          <span className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" />
                          Forgecircle
                        </div>
                      </th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-400">LinkedIn</th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-400">Facebook</th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-400">Manual</th>
                    </tr>
                  </thead>
                  <tbody>
                    {comparisons.map((item, index) => (
                      <tr
                        key={index}
                        className={`${index % 2 === 0 ? 'bg-slate-900/20' : 'bg-slate-900/40'} hover:bg-teal-500/5 transition-colors`}
                      >
                        <td className="px-6 py-4 text-slate-300 font-medium">{item.feature}</td>
                        <td className="px-6 py-4 text-center bg-teal-500/5">
                          {item.forgecircle ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400 mx-auto" />}
                        </td>
                        <td className="px-6 py-4 text-center">
                          {item.linkedin ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400/60 mx-auto" />}
                        </td>
                        <td className="px-6 py-4 text-center">
                          {item.facebook ? <Check className="w-6 h-6 text-emerald-400 mx-auto" /> : <X className="w-6 h-6 text-red-400/60 mx-auto" />}
                        </td>
                        <td className="px-6 py-4 text-center">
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
      <section className="py-24 bg-[#0B1120] relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-amber-500/10 text-amber-300 text-sm font-semibold mb-4 border border-amber-500/20">
                Testimonials
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                Trusted by Product-Focused Teams
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8">
            {testimonials.map((t, index) => (
              <FadeIn key={index} delay={index * 100} animation="fadeUp">
                <div className="glass-dark rounded-2xl p-8 border border-slate-700/50 hover:border-teal-500/30 transition-colors h-full">
                  <div className="text-4xl text-teal-500/40 font-serif mb-4">&quot;</div>
                  <p className="text-slate-300 leading-relaxed mb-6">{t.quote}</p>
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-full bg-gradient-to-br from-teal-500 to-cyan-400 flex items-center justify-center text-white text-sm font-bold">
                      {t.initials}
                    </div>
                    <div>
                      <div className="font-semibold text-white">{t.name}</div>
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
      <section className="py-24 bg-[#0B1120] relative">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-500/10 text-teal-300 text-sm font-semibold mb-4 border border-teal-500/20">
                FAQ
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                Questions? We have answers.
              </h2>
            </div>
          </FadeIn>

          <div className="space-y-4">
            {faqs.map((faq, index) => (
              <FadeIn key={index} delay={index * 50} animation="fadeUp">
                <div className="glass-dark rounded-2xl border border-slate-700/50 overflow-hidden">
                  <button
                    onClick={() => setOpenFaq(openFaq === index ? null : index)}
                    className="w-full flex items-center justify-between p-6 text-left hover:bg-white/5 transition-colors"
                  >
                    <span className="font-semibold text-white pr-4">{faq.question}</span>
                    {openFaq === index ? <Minus className="w-5 h-5 text-teal-400 flex-shrink-0" /> : <Plus className="w-5 h-5 text-slate-400 flex-shrink-0" />}
                  </button>
                  {openFaq === index && (
                    <div className="px-6 pb-6 text-slate-400 leading-relaxed">{faq.answer}</div>
                  )}
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* CTA */}
      <section id="cta" className="py-24 bg-[#0B1120] relative overflow-hidden">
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
                Ready to Ship a Better Alumni Experience?
              </h2>
              <p className="text-xl text-slate-300 max-w-3xl mx-auto">
                Join the pilot program and get the product your alumni office has been waiting for.
              </p>
            </div>
          </FadeIn>

          <FadeIn delay={150}>
            <div className="grid md:grid-cols-3 gap-8">
              {ctaOptions.map((opt) => {
                const Icon = opt.icon
                return (
                  <button
                    key={opt.id}
                    onClick={() => setActiveForm(opt.id)}
                    className="group bg-white/5 backdrop-blur-sm p-8 rounded-2xl border border-white/10 hover:bg-white/10 hover:border-white/20 transition-all text-left hover:-translate-y-1"
                  >
                    <div className={`w-12 h-12 bg-gradient-to-br ${opt.gradient} rounded-xl flex items-center justify-center mb-4 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-6 h-6 text-white" />
                    </div>
                    <h3 className="text-xl font-bold text-white mb-2">{opt.title}</h3>
                    <p className="text-slate-400 text-sm leading-relaxed">{opt.desc}</p>
                    <div className="mt-4 flex items-center text-teal-400 text-sm font-medium group-hover:text-teal-300 transition-colors">
                      Get Started
                      <ArrowRight className="w-4 h-4 ml-1 group-hover:translate-x-1 transition-transform" />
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
