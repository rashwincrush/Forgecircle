'use client'

import { useState } from 'react'
import {
  Calendar,
  Download,
  ArrowRight,
  Check,
  X,
  ChevronDown,
  TrendingUp,
  Sparkles,
} from 'lucide-react'
import {
  features,
  stats,
  problems,
  impacts,
  steps,
  testimonials,
  comparisons,
  advantages,
  faqs,
  ctaOptions,
  trustBadges,
} from '@/lib/institute-data'
import TemplateNav from '@/components/templates/shared/TemplateNav'
import TemplateFooter from '@/components/templates/shared/TemplateFooter'
import CTAModal from '@/components/templates/shared/CTAModal'
import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

export default function CorporateTrustTemplate() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [openFaq, setOpenFaq] = useState<number | null>(0)

  return (
    <main className="min-h-screen bg-white">
      <TemplateNav activeTemplate="corporate" theme="light" />

      {/* Hero */}
      <section className="relative pt-32 pb-20 lg:pt-40 lg:pb-28 overflow-hidden bg-gradient-to-br from-white via-teal-50/50 to-white">
        <div className="absolute inset-0 mesh-gradient opacity-40" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid lg:grid-cols-2 gap-12 lg:gap-16 items-center">
            <FadeIn animation="fadeUp" duration={900}>
              <div className="space-y-8">
                <span className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-teal-100 text-teal-700 text-sm font-semibold border border-teal-200">
                  <Sparkles className="w-4 h-4" />
                  Built for Indian universities — piloted with a launch partner
                </span>

                <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-gray-900 leading-tight">
                  Measure What Matters.
                  <br />
                  <span className="bg-gradient-to-r from-teal-600 to-emerald-500 bg-clip-text text-transparent">
                    Proven ROI for Alumni Engagement.
                  </span>
                </h1>

                <p className="text-lg sm:text-xl text-gray-600 leading-relaxed max-w-xl">
                  Every feature tracked. Every metric reported. Forgecircle gives your institution the
                  data to prove alumni engagement impact — from placement rates to mentorship hours.
                </p>

                <div className="flex flex-col sm:flex-row gap-4">
                  <button
                    onClick={() => setActiveForm('demo')}
                    className="group inline-flex items-center justify-center px-8 py-4 bg-teal-700 text-white font-bold rounded-xl hover:bg-teal-800 transition-all shadow-lg hover:shadow-xl"
                  >
                    <Calendar className="w-5 h-5 mr-2" />
                    Schedule Demo
                    <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
                  </button>
                  <button
                    onClick={() => setActiveForm('casestudy')}
                    className="group inline-flex items-center justify-center px-8 py-4 bg-white text-gray-700 font-semibold rounded-xl border-2 border-gray-200 hover:border-teal-300 hover:text-teal-700 transition-all"
                  >
                    <Download className="w-5 h-5 mr-2" />
                    Download Case Study
                  </button>
                </div>

                <div className="flex flex-wrap items-center gap-4 pt-4">
                  <div className="flex -space-x-2">
                    {['AK', 'RS', 'SP', 'MP'].map((init) => (
                      <div
                        key={init}
                        className="w-10 h-10 rounded-full border-2 border-white bg-gradient-to-br from-teal-500 to-teal-700 flex items-center justify-center text-white text-xs font-bold"
                      >
                        {init}
                      </div>
                    ))}
                  </div>
                  <p className="text-gray-600 text-sm">
                    <span className="text-gray-900 font-semibold">Now onboarding</span> pilot institutions
                  </p>
                </div>

                <div className="flex flex-wrap gap-3 pt-2">
                  {trustBadges.map((badge) => (
                    <span
                      key={badge.label}
                      className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-white border border-teal-100 text-sm text-gray-700 shadow-sm"
                    >
                      <badge.icon className="w-4 h-4 text-teal-600" />
                      {badge.label}
                    </span>
                  ))}
                </div>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={300} duration={1000}>
              <div className="relative">
                <div className="bg-white rounded-2xl shadow-2xl border border-gray-100 p-6">
                  <div className="flex items-center gap-2 mb-6">
                    <div className="w-3 h-3 rounded-full bg-red-400" />
                    <div className="w-3 h-3 rounded-full bg-yellow-400" />
                    <div className="w-3 h-3 rounded-full bg-green-400" />
                    <div className="ml-auto text-xs text-gray-400">Forgecircle Dashboard</div>
                  </div>
                  <div className="grid grid-cols-2 gap-4">
                    {[
                      { label: 'Active Alumni', value: '12,450', change: '+18%' },
                      { label: 'Mentorships', value: '1,240', change: '+32%' },
                      { label: 'Jobs Matched', value: '3,680', change: '+47%' },
                      { label: 'Events Hosted', value: '84', change: '+21%' },
                    ].map((stat) => (
                      <div key={stat.label} className="bg-gray-50 rounded-xl p-4 border border-gray-100">
                        <p className="text-sm text-gray-500 mb-1">{stat.label}</p>
                        <div className="flex items-end justify-between">
                          <span className="text-2xl font-bold text-gray-900">{stat.value}</span>
                          <span className="text-xs font-semibold text-emerald-600 bg-emerald-50 px-1.5 py-0.5 rounded">
                            {stat.change}
                          </span>
                        </div>
                      </div>
                    ))}
                  </div>
                  <div className="mt-6 h-2 bg-gray-100 rounded-full overflow-hidden">
                    <div className="h-full w-3/4 bg-gradient-to-r from-teal-500 to-emerald-500 rounded-full" />
                  </div>
                  <p className="text-xs text-gray-500 mt-2">Institution engagement score: 74% (+12% vs last quarter)</p>
                </div>
              </div>
            </FadeIn>
          </div>
        </div>
      </section>

      {/* Stats bar */}
      <section className="py-16 bg-teal-900 relative overflow-hidden">
        <div className="absolute inset-0 mesh-gradient-dark opacity-30" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-8 text-center">
            {stats.map((stat, index) => (
              <FadeIn key={stat.label} delay={index * 100} animation="fadeUp">
                <div className="text-white">
                  <div className="text-3xl sm:text-4xl lg:text-5xl font-bold mb-2">
                    <AnimatedCounter value={stat.value} suffix={stat.suffix} className="text-white" />
                  </div>
                  <div className="text-lg font-semibold text-teal-100">{stat.label}</div>
                  <div className="text-sm text-teal-300/70 mt-1">{stat.sublabel}</div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* Problem section */}
      <section className="py-24 bg-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-red-50 text-red-700 text-sm font-semibold mb-4 border border-red-100">
                The Challenge
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Why Alumni Engagement Matters for Indian Universities
              </h2>
              <p className="text-xl text-gray-600 max-w-3xl mx-auto">
                With 15,000+ Indian institutions, fragmented alumni networks are costing universities
                opportunities in placements, mentorship, and donations.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 gap-12">
            <FadeIn animation="fadeRight" delay={200}>
              <div className="bg-red-50 rounded-2xl p-8 border border-red-100">
                <div className="flex items-center gap-3 mb-6">
                  <div className="w-10 h-10 rounded-xl bg-red-100 flex items-center justify-center">
                    <X className="w-5 h-5 text-red-600" />
                  </div>
                  <h3 className="text-2xl font-bold text-gray-900">The Challenge</h3>
                </div>
                <div className="space-y-4">
                  {problems.map((item, i) => (
                    <div key={i} className="flex items-start group">
                      <div className="w-2 h-2 bg-red-400 rounded-full mt-2.5 mr-4 flex-shrink-0" />
                      <p className="text-gray-700 leading-relaxed">{item}</p>
                    </div>
                  ))}
                </div>
              </div>
            </FadeIn>

            <FadeIn animation="fadeLeft" delay={300}>
              <div className="bg-emerald-50 rounded-2xl p-8 border border-emerald-100">
                <div className="flex items-center gap-3 mb-6">
                  <div className="w-10 h-10 rounded-xl bg-emerald-100 flex items-center justify-center">
                    <TrendingUp className="w-5 h-5 text-emerald-600" />
                  </div>
                  <h3 className="text-2xl font-bold text-gray-900">The Impact</h3>
                </div>
                <div className="space-y-4">
                  {impacts.map((item, i) => (
                    <div key={i} className="flex items-start group">
                      <div className="w-2 h-2 bg-emerald-400 rounded-full mt-2.5 mr-4 flex-shrink-0" />
                      <p className="text-gray-700 leading-relaxed">{item}</p>
                    </div>
                  ))}
                </div>
              </div>
            </FadeIn>
          </div>
        </div>
      </section>

      {/* Features */}
      <section className="py-24 bg-gray-50 relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                The Solution
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                One Platform. All Alumni. One Community.
              </h2>
              <p className="text-xl text-gray-600 max-w-3xl mx-auto">
                Forgecircle brings together all your alumni engagement tools into a single, powerful
                platform designed for Indian universities.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
            {features.map((feature, index) => {
              const Icon = feature.icon
              return (
                <FadeIn key={feature.title} delay={index * 100} animation="fadeUp">
                  <div className="group bg-white p-8 rounded-2xl shadow-sm border border-gray-100 hover-lift hover:-translate-y-1 hover:shadow-xl transition-all duration-500 relative overflow-hidden">
                    <div className={`absolute top-0 left-0 right-0 h-1 bg-gradient-to-r ${feature.gradient}`} />
                    <div className={`w-14 h-14 bg-gradient-to-br ${feature.gradient} rounded-xl flex items-center justify-center mb-6 shadow-lg`}>
                      <Icon className="w-7 h-7 text-white" />
                    </div>
                    <h3 className="text-xl font-bold text-gray-900 mb-3">{feature.title}</h3>
                    <p className="text-gray-600 mb-4 leading-relaxed">{feature.description}</p>
                    <p className="text-sm text-gray-500 leading-relaxed">{feature.details}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* Comparison table */}
      <section className="py-24 bg-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-indigo-50 text-indigo-700 text-sm font-semibold mb-4 border border-indigo-100">
                Compare
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Forgecircle vs Alternatives
              </h2>
              <p className="text-xl text-gray-600 max-w-3xl mx-auto">
                A clear, side-by-side comparison of what makes Forgecircle the right choice for your
                institution.
              </p>
            </div>
          </FadeIn>

          <FadeIn delay={100}>
            <div className="bg-white rounded-2xl shadow-lg overflow-hidden border border-gray-100">
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="bg-[#111B2E]">
                      <th className="px-6 py-5 text-left font-semibold text-white">Feature</th>
                      <th className="px-6 py-5 text-center font-semibold bg-teal-700 text-white">
                        <div className="flex items-center justify-center gap-2">
                          <span className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" />
                          Forgecircle
                        </div>
                      </th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-300">LinkedIn</th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-300">Facebook Groups</th>
                      <th className="px-6 py-5 text-center font-semibold text-slate-300">Manual</th>
                    </tr>
                  </thead>
                  <tbody>
                    {comparisons.map((item, index) => (
                      <tr
                        key={index}
                        className={`${index % 2 === 0 ? 'bg-white' : 'bg-gray-50/50'} hover:bg-teal-50/30 transition-colors`}
                      >
                        <td className="px-6 py-4 text-gray-900 font-medium">{item.feature}</td>
                        <td className="px-6 py-4 text-center bg-teal-50/50">
                          {item.forgecircle ? (
                            <Check className="w-6 h-6 text-emerald-500 mx-auto" />
                          ) : (
                            <X className="w-6 h-6 text-red-400 mx-auto" />
                          )}
                        </td>
                        <td className="px-6 py-4 text-center">
                          {item.linkedin ? (
                            <Check className="w-6 h-6 text-emerald-500 mx-auto" />
                          ) : (
                            <X className="w-6 h-6 text-red-300 mx-auto" />
                          )}
                        </td>
                        <td className="px-6 py-4 text-center">
                          {item.facebook ? (
                            <Check className="w-6 h-6 text-emerald-500 mx-auto" />
                          ) : (
                            <X className="w-6 h-6 text-red-300 mx-auto" />
                          )}
                        </td>
                        <td className="px-6 py-4 text-center">
                          {item.manual ? (
                            <Check className="w-6 h-6 text-emerald-500 mx-auto" />
                          ) : (
                            <X className="w-6 h-6 text-red-300 mx-auto" />
                          )}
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

      {/* How it works */}
      <section className="py-24 bg-gray-50 relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                How It Works
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Simple. Effective. Three Steps to Transform Alumni Engagement
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8 relative">
            <div className="hidden md:block absolute top-16 left-[16%] right-[16%] h-0.5 bg-gradient-to-r from-teal-200 via-teal-200 to-emerald-200" />
            {steps.map((step, index) => {
              const Icon = step.icon
              return (
                <FadeIn key={step.title} delay={index * 200} animation="fadeUp">
                  <div className="relative bg-white p-8 rounded-2xl border border-gray-200 h-full hover-lift group">
                    <div className="absolute -top-5 left-1/2 -translate-x-1/2 w-10 h-10 bg-gradient-to-br from-teal-600 to-teal-500 text-white rounded-full flex items-center justify-center text-lg font-bold shadow-lg z-10">
                      {index + 1}
                    </div>
                    <div className="w-16 h-16 bg-gradient-to-br from-teal-100 to-teal-50 rounded-xl flex items-center justify-center mb-6 shadow-sm mt-4">
                      <Icon className="w-8 h-8 text-teal-600" />
                    </div>
                    <h3 className="text-xl font-bold text-gray-900 mb-3">{step.title}</h3>
                    <p className="text-gray-700 mb-4">{step.description}</p>
                    <p className="text-sm text-gray-500">{step.details}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* Testimonials */}
      <section className="py-24 bg-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-amber-50 text-amber-700 text-sm font-semibold mb-4 border border-amber-100">
                Testimonials
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Trusted by Institutions Like Yours
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8">
            {testimonials.map((t, index) => (
              <FadeIn key={index} delay={index * 100} animation="fadeUp">
                <div className="bg-gray-50 rounded-2xl p-8 border border-gray-100 hover-lift h-full">
                  <div className="text-4xl text-teal-300 font-serif mb-4">&quot;</div>
                  <p className="text-gray-700 leading-relaxed mb-6">{t.quote}</p>
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-full bg-gradient-to-br from-teal-500 to-teal-700 flex items-center justify-center text-white text-sm font-bold">
                      {t.initials}
                    </div>
                    <div>
                      <div className="font-semibold text-gray-900">{t.name}</div>
                      <div className="text-sm text-gray-500">{t.role}</div>
                    </div>
                  </div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* Advantages */}
      <section className="py-24 bg-gray-50 relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                Why Us
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Why Indian Universities Choose Forgecircle
              </h2>
              <p className="text-xl text-gray-600 max-w-3xl mx-auto">
                Unlike generic platforms, Forgecircle is specifically designed for the unique needs of
                Indian higher education institutions.
              </p>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
            {advantages.map((adv, index) => (
                <FadeIn key={adv.title} delay={index * 100} animation="fadeUp">
                  <div className="bg-white p-6 rounded-2xl shadow-sm border border-gray-100 hover-lift group h-full">
                    <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-teal-100 to-teal-50 flex items-center justify-center mb-4 group-hover:scale-110 transition-transform">
                      <span className="text-lg font-bold text-teal-700">{String(index + 1).padStart(2, '0')}</span>
                    </div>
                    <h3 className="text-xl font-bold text-gray-900 mb-3">{adv.title}</h3>
                    <p className="text-gray-600 leading-relaxed">{adv.description}</p>
                  </div>
                </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* FAQ */}
      <section className="py-24 bg-white relative">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                FAQ
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Frequently Asked Questions
              </h2>
            </div>
          </FadeIn>

          <div className="space-y-4">
            {faqs.map((faq, index) => (
              <FadeIn key={index} delay={index * 50} animation="fadeUp">
                <div className="border border-gray-200 rounded-2xl overflow-hidden">
                  <button
                    onClick={() => setOpenFaq(openFaq === index ? null : index)}
                    className="w-full flex items-center justify-between p-6 text-left hover:bg-gray-50 transition-colors"
                  >
                    <span className="font-semibold text-gray-900 pr-4">{faq.question}</span>
                    <ChevronDown
                      className={`w-5 h-5 text-gray-500 flex-shrink-0 transition-transform ${openFaq === index ? 'rotate-180' : ''}`}
                    />
                  </button>
                  {openFaq === index && (
                    <div className="px-6 pb-6 text-gray-600 leading-relaxed">{faq.answer}</div>
                  )}
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* CTA */}
      <section id="cta" className="py-24 bg-[#111B2E] relative overflow-hidden">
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
                Join our pilot program and measure the impact of your alumni community.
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
