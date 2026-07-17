'use client'

import Link from 'next/link'
import Image from 'next/image'
import { ArrowRight, Eye, Check } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { templates, features } from '@/lib/institute-data'

export default function TemplatesShowcase() {
  return (
    <div className="min-h-screen bg-white">
      {/* Nav */}
      <nav className="fixed top-0 left-0 right-0 z-50 bg-white/80 backdrop-blur-xl shadow-sm border-b border-gray-100">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-16 lg:h-20">
            <div className="flex items-center gap-4">
              <Link href="/" className="flex items-center">
                <Image
                  src="/Forgecirclenobg.png"
                  alt="Forgecircle"
                  width={140}
                  height={40}
                  className="h-8 w-auto"
                />
              </Link>
            </div>
            <div className="hidden lg:flex items-center gap-3">
              <Link
                href="/"
                className="px-4 py-2 rounded-lg text-sm font-semibold text-gray-700 hover:text-teal-700"
              >
                Back to Home
              </Link>
              <Link
                href="/login"
                className="px-4 py-2 rounded-lg text-sm font-semibold text-gray-700 hover:text-teal-700"
              >
                Sign In
              </Link>
            </div>
          </div>
        </div>
      </nav>

      {/* Hero */}
      <section className="pt-32 pb-16 bg-gradient-to-br from-teal-50 via-white to-emerald-50 relative overflow-hidden">
        <div className="absolute inset-0 mesh-gradient opacity-30" />
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <FadeIn>
            <span className="inline-block px-4 py-1.5 rounded-full bg-teal-100 text-teal-700 text-sm font-semibold mb-4 border border-teal-200">
              Template Gallery
            </span>
            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-gray-900 mb-6 leading-tight">
              4 Institute Landing Page Templates.
              <br />
              <span className="bg-gradient-to-r from-teal-600 to-emerald-500 bg-clip-text text-transparent">
                One Platform.
              </span>
            </h1>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto leading-relaxed">
              Each template targets a different institutional audience with unique messaging, visual
              design, and conversion strategy. Preview all four and pick the one that fits your
              institution.
            </p>
          </FadeIn>
        </div>
      </section>

      {/* Template Cards */}
      <section className="py-16 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid md:grid-cols-2 gap-8">
            {templates.map((tpl, index) => (
              <FadeIn key={tpl.slug} delay={index * 150} animation="fadeUp">
                <Link
                  href={`/templates/${tpl.slug}`}
                  className="group block rounded-3xl overflow-hidden shadow-lg hover:shadow-2xl transition-all duration-500 border border-gray-100 hover:-translate-y-2"
                >
                  {/* Preview banner */}
                  <div
                    className="relative h-56 flex items-center justify-center overflow-hidden"
                    style={{ backgroundColor: tpl.preview.bg }}
                  >
                    <div
                      className="absolute inset-0 opacity-30"
                      style={{
                        background: `radial-gradient(circle at 30% 50%, ${tpl.accent}40, transparent 60%)`,
                      }}
                    />
                    {/* Mini mockup */}
                    <div
                      className="relative rounded-2xl p-6 w-3/4 shadow-xl"
                      style={{ backgroundColor: tpl.preview.card }}
                    >
                      <div className="flex items-center gap-2 mb-3">
                        <div className="w-2.5 h-2.5 rounded-full bg-red-400/60" />
                        <div className="w-2.5 h-2.5 rounded-full bg-yellow-400/60" />
                        <div className="w-2.5 h-2.5 rounded-full bg-green-400/60" />
                      </div>
                      <div
                        className="text-lg font-bold mb-2"
                        style={{ color: tpl.preview.text }}
                      >
                        {tpl.messaging.heroHeadline}
                      </div>
                      <div className="space-y-1.5">
                        <div className="h-2 rounded-full bg-current opacity-10" style={{ color: tpl.preview.text }} />
                        <div className="h-2 rounded-full bg-current opacity-10 w-4/5" style={{ color: tpl.preview.text }} />
                        <div className="h-2 rounded-full bg-current opacity-10 w-3/5" style={{ color: tpl.preview.text }} />
                      </div>
                      <div
                        className="mt-3 inline-block px-3 py-1 rounded-lg text-xs font-bold text-white"
                        style={{ backgroundColor: tpl.accent }}
                      >
                        {tpl.tagline}
                      </div>
                    </div>
                  </div>

                  {/* Card content */}
                  <div className="p-8 bg-white">
                    <div className="flex items-start justify-between mb-3">
                      <h3 className="text-2xl font-bold text-gray-900 group-hover:text-teal-700 transition-colors">
                        {tpl.name}
                      </h3>
                      <span
                        className="px-3 py-1 rounded-full text-xs font-semibold"
                        style={{
                          backgroundColor: `${tpl.accent}15`,
                          color: tpl.accent,
                        }}
                      >
                        {tpl.messaging.angle}
                      </span>
                    </div>
                    <p className="text-gray-600 leading-relaxed mb-6">{tpl.description}</p>

                    {/* Feature highlights */}
                    <div className="space-y-2 mb-6">
                      {features.slice(0, 3).map((f) => (
                        <div key={f.title} className="flex items-center gap-2 text-sm text-gray-500">
                          <Check className="w-4 h-4 text-teal-500" />
                          {f.title}
                        </div>
                      ))}
                      <div className="text-sm text-gray-400 font-medium">
                        + {features.length - 3} more modules
                      </div>
                    </div>

                    <div className="flex items-center justify-between">
                      <span className="flex items-center gap-2 text-sm font-semibold text-teal-700 group-hover:text-teal-800">
                        <Eye className="w-4 h-4" />
                        Preview Template
                        <ArrowRight className="w-4 h-4 group-hover:translate-x-1 transition-transform" />
                      </span>
                    </div>
                  </div>
                </Link>
              </FadeIn>
            ))}
          </div>
        </div>
      </section>

      {/* Bottom CTA */}
      <section className="py-20 bg-[#111B2E] relative overflow-hidden">
        <div className="absolute inset-0 mesh-gradient-dark opacity-40" />
        <div className="relative max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <FadeIn>
            <h2 className="text-3xl sm:text-4xl font-bold text-white mb-4">
              Can&apos;t decide? Schedule a demo.
            </h2>
            <p className="text-xl text-slate-300 mb-8">
              We&apos;ll walk you through all four templates and help you pick the one that fits your
              institution.
            </p>
            <Link
              href="/#cta"
              className="inline-flex items-center gap-2 px-8 py-4 bg-white text-teal-900 font-bold rounded-xl hover:bg-teal-50 transition-all shadow-lg"
            >
              Schedule Demo
              <ArrowRight className="w-5 h-5" />
            </Link>
          </FadeIn>
        </div>
      </section>
    </div>
  )
}
