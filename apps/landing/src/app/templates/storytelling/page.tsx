'use client'

import { useState } from 'react'
import {
  ArrowRight,
  ChevronDown,
  Heart,
  Users,
  GraduationCap,
  TrendingUp,
  Quote,
  Sparkles,
} from 'lucide-react'
import {
  features,
  stats,
  problems,
  steps,
  testimonials,
  faqs,
  ctaOptions,
} from '@/lib/institute-data'
import TemplateNav from '@/components/templates/shared/TemplateNav'
import TemplateFooter from '@/components/templates/shared/TemplateFooter'
import CTAModal from '@/components/templates/shared/CTAModal'
import FadeIn from '@/components/FadeIn'
import AnimatedCounter from '@/components/AnimatedCounter'

const storyChapters = [
  {
    title: 'The Beginning',
    subtitle: 'Where it all starts',
    description:
      'A student walks through your gates for the first time. They are full of questions, ambition, and the quiet hope that someone will show them the way.',
    step: steps[0],
    color: 'from-amber-100 to-orange-50',
    accent: 'text-amber-700',
    iconBg: 'bg-amber-100',
    iconColor: 'text-amber-600',
  },
  {
    title: 'The Connection',
    subtitle: 'Finding their people',
    description:
      'Years later, they find an alumnus who has walked the path they dream of. A conversation becomes a mentorship. A mentorship becomes a career.',
    step: steps[1],
    color: 'from-teal-100 to-emerald-50',
    accent: 'text-teal-700',
    iconBg: 'bg-teal-100',
    iconColor: 'text-teal-600',
  },
  {
    title: 'The Impact',
    subtitle: 'The ripple effect',
    description:
      'That first job becomes a leadership role. The mentorship they received becomes the mentorship they give. The cycle continues.',
    step: steps[2],
    color: 'from-emerald-100 to-teal-50',
    accent: 'text-emerald-700',
    iconBg: 'bg-emerald-100',
    iconColor: 'text-emerald-600',
  },
  {
    title: 'The Legacy',
    subtitle: 'Coming home',
    description:
      'They return — not just as a successful graduate, but as a part of a living community. Giving back. Hiring. Guiding. Belonging.',
    step: null,
    color: 'from-rose-100 to-amber-50',
    accent: 'text-rose-700',
    iconBg: 'bg-rose-100',
    iconColor: 'text-rose-600',
    customIcon: Heart,
  },
]

export default function StorytellingTemplate() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)
  const [openFaq, setOpenFaq] = useState<number | null>(0)

  return (
    <main className="min-h-screen bg-white">
      <TemplateNav activeTemplate="storytelling" theme="light" />

      {/* Hero */}
      <section className="relative pt-32 pb-20 lg:pt-40 lg:pb-28 overflow-hidden bg-gradient-to-br from-amber-50 via-white to-teal-50">
        <div className="absolute inset-0 mesh-gradient opacity-30" />
        <div className="absolute top-0 right-0 w-[600px] h-[600px] rounded-full bg-amber-200/20 blur-3xl" />
        <div className="absolute bottom-0 left-0 w-[500px] h-[500px] rounded-full bg-teal-200/20 blur-3xl" />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <FadeIn>
            <span className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white text-amber-700 text-sm font-semibold border border-amber-200 shadow-sm">
              <Sparkles className="w-4 h-4" />
              Your alumni community, reimagined
            </span>
          </FadeIn>

          <FadeIn delay={100}>
            <h1 className="text-5xl sm:text-6xl lg:text-7xl font-bold text-gray-900 leading-tight mt-8 mb-6">
              Every Alumnus Has a Story.
              <br />
              <span className="bg-gradient-to-r from-amber-500 via-orange-500 to-teal-600 bg-clip-text text-transparent">
                Yours Starts Here.
              </span>
            </h1>
          </FadeIn>

          <FadeIn delay={200}>
            <p className="text-xl sm:text-2xl text-gray-600 max-w-3xl mx-auto leading-relaxed mb-10">
              From first day to first job to giving back — Forgecircle weaves your alumni into a single,
              living community. Because alumni are not data points. They are people who came home.
            </p>
          </FadeIn>

          <FadeIn delay={300}>
            <div className="flex flex-col sm:flex-row gap-4 justify-center">
              <button
                onClick={() => setActiveForm('demo')}
                className="group inline-flex items-center justify-center px-8 py-4 bg-gradient-to-r from-amber-500 to-orange-500 text-white font-bold rounded-xl hover:from-amber-600 hover:to-orange-600 transition-all shadow-lg hover:shadow-xl"
              >
                <Heart className="w-5 h-5 mr-2" />
                Begin Your Story
                <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
              </button>
              <button
                onClick={() => document.getElementById('journey')?.scrollIntoView({ behavior: 'smooth' })}
                className="group inline-flex items-center justify-center px-8 py-4 bg-white text-gray-700 font-semibold rounded-xl border-2 border-amber-200 hover:border-amber-300 hover:text-amber-700 transition-all"
              >
                See How It Works
              </button>
            </div>
          </FadeIn>

          <FadeIn delay={400}>
            <div className="mt-16 grid grid-cols-2 md:grid-cols-4 gap-4 max-w-4xl mx-auto">
              {[
                { label: 'First Day', icon: GraduationCap, color: 'from-amber-100 to-amber-50', text: 'text-amber-700' },
                { label: 'First Job', icon: TrendingUp, color: 'from-orange-100 to-orange-50', text: 'text-orange-700' },
                { label: 'First Mentor', icon: Users, color: 'from-teal-100 to-teal-50', text: 'text-teal-700' },
                { label: 'Giving Back', icon: Heart, color: 'from-rose-100 to-rose-50', text: 'text-rose-700' },
              ].map((milestone) => (
                <div
                  key={milestone.label}
                  className={`bg-gradient-to-br ${milestone.color} rounded-2xl p-6 border border-white/50 shadow-sm hover:-translate-y-1 transition-transform`}
                >
                  <milestone.icon className={`w-8 h-8 ${milestone.text} mb-3 mx-auto`} />
                  <p className={`font-semibold ${milestone.text}`}>{milestone.label}</p>
                </div>
              ))}
            </div>
          </FadeIn>
        </div>
      </section>

      {/* The Journey */}
      <section id="journey" className="py-24 bg-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-20">
              <span className="inline-block px-4 py-1.5 rounded-full bg-amber-50 text-amber-700 text-sm font-semibold mb-4 border border-amber-100">
                The Alumni Journey
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Four Chapters. One Unbroken Thread.
              </h2>
              <p className="text-xl text-gray-600 max-w-3xl mx-auto">
                This is what happens when a community stays connected across time.
              </p>
            </div>
          </FadeIn>

          <div className="space-y-24">
            {storyChapters.map((chapter, index) => {
              const Icon = chapter.customIcon || chapter.step?.icon || GraduationCap
              const isReversed = index % 2 === 1
              return (
                <div
                  key={chapter.title}
                  className={`grid lg:grid-cols-2 gap-12 items-center ${isReversed ? 'lg:flex-row-reverse' : ''}`}
                >
                  <FadeIn animation={isReversed ? 'fadeLeft' : 'fadeRight'} delay={200}>
                    <div className={`${isReversed ? 'lg:order-2' : ''}`}>
                      <div className={`bg-gradient-to-br ${chapter.color} rounded-3xl p-12 h-80 flex items-center justify-center border border-white shadow-lg`}>
                        <div className="text-center">
                          <div className={`w-20 h-20 ${chapter.iconBg} rounded-2xl flex items-center justify-center mx-auto mb-6`}>
                            <Icon className={`w-10 h-10 ${chapter.iconColor}`} />
                          </div>
                          <p className={`text-2xl font-bold ${chapter.accent}`}>{chapter.title}</p>
                          <p className="text-gray-500 mt-2">{chapter.subtitle}</p>
                        </div>
                      </div>
                    </div>
                  </FadeIn>

                  <FadeIn animation={isReversed ? 'fadeRight' : 'fadeLeft'} delay={300}>
                    <div className={`${isReversed ? 'lg:order-1' : ''}`}>
                      <span className={`text-sm font-bold uppercase tracking-wider ${chapter.accent}`}>
                        Chapter {String(index + 1).padStart(2, '0')}
                      </span>
                      <h3 className="text-3xl sm:text-4xl font-bold text-gray-900 mt-2 mb-4">
                        {chapter.title}
                      </h3>
                      <p className="text-lg text-gray-600 leading-relaxed mb-6">{chapter.description}</p>
                      {chapter.step && (
                        <div className="bg-gray-50 rounded-2xl p-6 border border-gray-100">
                          <h4 className="font-bold text-gray-900 mb-2">{chapter.step.title}</h4>
                          <p className="text-gray-600 text-sm leading-relaxed">{chapter.step.details}</p>
                        </div>
                      )}
                    </div>
                  </FadeIn>
                </div>
              )
            })}
          </div>
        </div>
      </section>

      {/* Voices */}
      <section className="py-24 bg-amber-50 relative overflow-hidden">
        <div className="absolute top-0 left-0 w-96 h-96 rounded-full bg-amber-200/20 blur-3xl" />
        <div className="absolute bottom-0 right-0 w-96 h-96 rounded-full bg-teal-200/20 blur-3xl" />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-white text-amber-700 text-sm font-semibold mb-4 border border-amber-200">
                Voices from the Community
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Real Stories. Real Connection.
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8">
            {testimonials.map((t, index) => (
              <FadeIn key={index} delay={index * 100} animation="fadeUp">
                <div className="bg-white rounded-3xl p-8 shadow-lg border border-amber-100/50 h-full relative">
                  <Quote className="w-10 h-10 text-amber-300 mb-4" />
                  <p className="text-lg text-gray-700 leading-relaxed mb-6">{t.quote}</p>
                  <div className="flex items-center gap-3">
                    <div className="w-12 h-12 rounded-full bg-gradient-to-br from-amber-400 to-orange-500 flex items-center justify-center text-white font-bold">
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

      {/* Features as community tools */}
      <section className="py-24 bg-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                Tools for a Living Community
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Everything Your Community Needs
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
            {features.map((feature, index) => {
              const Icon = feature.icon
              return (
                <FadeIn key={feature.title} delay={index * 100} animation="fadeUp">
                  <div className="bg-gradient-to-br from-white to-amber-50/30 p-8 rounded-3xl border border-amber-100/50 shadow-sm hover:-translate-y-1 hover:shadow-xl transition-all duration-500 group">
                    <div className={`w-14 h-14 bg-gradient-to-br ${feature.gradient} rounded-2xl flex items-center justify-center mb-6 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-7 h-7 text-white" />
                    </div>
                    <h3 className="text-xl font-bold text-gray-900 mb-3">{feature.title}</h3>
                    <p className="text-gray-600 leading-relaxed">{feature.description}</p>
                  </div>
                </FadeIn>
              )
            })}
          </div>
        </div>
      </section>

      {/* Stats */}
      <section className="py-24 bg-gradient-to-br from-teal-50 to-amber-50 relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-white text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                The Community in Numbers
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Milestones That Matter
              </h2>
            </div>
          </FadeIn>

          <div className="grid grid-cols-2 lg:grid-cols-4 gap-6">
            {stats.map((stat, index) => (
              <FadeIn key={stat.label} delay={index * 100} animation="fadeUp">
                <div className="bg-white rounded-3xl p-8 shadow-sm border border-amber-100/50 text-center hover:-translate-y-1 transition-transform">
                  <div className="text-3xl sm:text-4xl font-bold text-gray-900 mb-2">
                    <AnimatedCounter value={stat.value} suffix={stat.suffix} className="text-gray-900" />
                  </div>
                  <div className="text-lg font-semibold text-gray-900">{stat.label}</div>
                  <div className="text-sm text-gray-500 mt-1">{stat.sublabel}</div>
                </div>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* When community fades */}
      <section className="py-24 bg-white relative">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <FadeIn>
            <span className="inline-block px-4 py-1.5 rounded-full bg-rose-50 text-rose-700 text-sm font-semibold mb-4 border border-rose-100">
              When Community Fades
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-8">
              Without a Home, Alumni Scatter.
              <br />
              <span className="text-rose-600">Without Connection, Opportunity Fades.</span>
            </h2>
          </FadeIn>

          <FadeIn delay={100}>
            <div className="grid sm:grid-cols-2 gap-6 text-left">
              {problems.map((item, i) => (
                <div key={i} className="bg-rose-50/50 rounded-2xl p-6 border border-rose-100">
                  <p className="text-gray-700 leading-relaxed">{item}</p>
                </div>
              ))}
            </div>
          </FadeIn>
        </div>
      </section>

      {/* How it works */}
      <section className="py-24 bg-gradient-to-br from-amber-50 to-white relative">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-white text-amber-700 text-sm font-semibold mb-4 border border-amber-200">
                Bringing Everyone Home
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Three Steps to a Connected Community
              </h2>
            </div>
          </FadeIn>

          <div className="grid md:grid-cols-3 gap-8 relative">
            <div className="hidden md:block absolute top-20 left-[16%] right-[16%] h-1 bg-gradient-to-r from-amber-200 via-orange-200 to-teal-200 rounded-full" />
            {steps.map((step, index) => {
              const Icon = step.icon
              return (
                <FadeIn key={step.title} delay={index * 200} animation="fadeUp">
                  <div className="relative bg-white p-8 rounded-3xl border border-amber-100/50 shadow-sm h-full hover:-translate-y-1 transition-transform">
                    <div className="absolute -top-5 left-1/2 -translate-x-1/2 w-12 h-12 bg-gradient-to-br from-amber-400 to-orange-500 text-white rounded-full flex items-center justify-center text-lg font-bold shadow-lg z-10">
                      {index + 1}
                    </div>
                    <div className="w-16 h-16 bg-amber-50 rounded-2xl flex items-center justify-center mb-6 mt-4">
                      <Icon className="w-8 h-8 text-amber-600" />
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

      {/* FAQ */}
      <section className="py-24 bg-white relative">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
                FAQ
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
                Questions About the Community
              </h2>
            </div>
          </FadeIn>

          <div className="space-y-4">
            {faqs.map((faq, index) => (
              <FadeIn key={index} delay={index * 50} animation="fadeUp">
                <div className="border border-amber-100 rounded-2xl overflow-hidden bg-amber-50/20">
                  <button
                    onClick={() => setOpenFaq(openFaq === index ? null : index)}
                    className="w-full flex items-center justify-between p-6 text-left hover:bg-amber-50/40 transition-colors"
                  >
                    <span className="font-semibold text-gray-900 pr-4">{faq.question}</span>
                    <ChevronDown
                      className={`w-5 h-5 text-amber-600 flex-shrink-0 transition-transform ${openFaq === index ? 'rotate-180' : ''}`}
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
      <section id="cta" className="py-24 bg-gradient-to-br from-teal-600 via-teal-700 to-amber-600 relative overflow-hidden">
        <div className="absolute inset-0 bg-[url('data:image/svg+xml,%3Csvg%20width%3D%2260%22%20height%3D%2260%22%20viewBox%3D%220%200%2060%2060%22%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%3E%3Cg%20fill%3D%22none%22%20fill-rule%3D%22evenodd%22%3E%3Cg%20fill%3D%22%23ffffff%22%20fill-opacity%3D%220.05%22%3E%3Cpath%20d%3D%22M36%2034v-4h-2v4h-4v2h4v4h2v-4h4v-2h-4zm0-30V0h-2v4h-4v2h4v4h2V6h4V4h-4zM6%2034v-4H4v4H0v2h4v4h2v-4h4v-2H6zM6%204V0H4v4H0v2h4v4h2V6h4V4H6z%22%2F%3E%3C%2Fg%3E%3C%2Fg%3E%3C%2Fsvg%3E')] opacity-30" />

        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <FadeIn>
            <div className="text-center mb-16">
              <span className="inline-block px-4 py-1.5 rounded-full bg-white/20 text-white text-sm font-semibold mb-4 border border-white/20">
                Get Started
              </span>
              <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-white mb-4">
                Your Community is Waiting.
              </h2>
              <p className="text-xl text-white/80 max-w-3xl mx-auto">
                Bring your alumni home. Let&apos;s write the next chapter together.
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
                    className="group bg-white/10 backdrop-blur-sm p-8 rounded-2xl border border-white/20 hover:bg-white/20 transition-all text-left hover:-translate-y-1"
                  >
                    <div className={`w-12 h-12 bg-gradient-to-br ${opt.gradient} rounded-xl flex items-center justify-center mb-4 shadow-lg group-hover:scale-110 transition-transform`}>
                      <Icon className="w-6 h-6 text-white" />
                    </div>
                    <h3 className="text-xl font-bold text-white mb-2">{opt.title}</h3>
                    <p className="text-white/70 text-sm leading-relaxed">{opt.desc}</p>
                    <div className="mt-4 flex items-center text-white text-sm font-medium group-hover:text-amber-200 transition-colors">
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
