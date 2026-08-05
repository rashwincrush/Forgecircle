'use client'

import { ArrowRight, Users, Briefcase, GraduationCap, Calendar, MessageSquare, BarChart3, Gift, FileCheck } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { coreModules, howItWorks as storySteps } from '@/lib/gtm-landing-data'

const iconMap: Record<string, React.ElementType> = {
  Users,
  Briefcase,
  GraduationCap,
  Calendar,
  MessageSquare,
  BarChart3,
  Gift,
  DocumentCheck: FileCheck,
}

export default function Solution() {
  return (
    <section className="py-20 lg:py-28 bg-gray-100/30 relative overflow-hidden">
      <div className="absolute top-0 right-0 w-96 h-96 bg-gray-200/30 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-16">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-gray-200 shadow-sm text-gray-900 text-sm font-medium mb-6">
              The solution
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-6 font-serif">
              One platform.
              <br />
              <span className="text-gray-900">One community. One login.</span>
            </h2>
            <p className="text-lg text-gray-600 leading-relaxed">
              ForgeCircle is not a directory. Not a job board. Not an event tool. It is a living community
              where students find mentors, alumni give back, and institutions finally see their greatest asset
              in one place.
            </p>
          </div>
        </FadeIn>

        {/* Story steps */}
        <div className="grid md:grid-cols-3 gap-8 mb-20">
          {storySteps.map((item, i) => (
            <FadeIn key={item.step} animation="fadeUp" delay={i * 120}>
              <div className="relative">
                {i < 2 && (
                  <div className="hidden md:block absolute top-8 -right-3 w-6 h-6 text-gray-500 text-2xl font-bold z-10">
                    →
                  </div>
                )}
                <div className="bg-white rounded-2xl p-6 border border-gray-100 shadow-sm hover:shadow-md transition-shadow h-full">
                  <div className="w-10 h-10 rounded-full bg-gray-900 text-white flex items-center justify-center text-lg font-bold mb-4">
                    {item.step}
                  </div>
                  <div className="font-bold text-gray-900 mb-2">{item.title}</div>
                  <p className="text-sm text-gray-600 leading-relaxed mb-3">{item.description}</p>
                  <p className="text-xs text-gray-500 leading-relaxed">{item.detail}</p>
                </div>
              </div>
            </FadeIn>
          ))}
        </div>

        {/* Module grid */}
        <FadeIn animation="fadeUp">
          <div className="text-center mb-12">
            <h3 className="text-2xl font-bold text-gray-900 mb-2 font-serif">Everything your community needs</h3>
            <p className="text-gray-600">Eight modules. One subscription. Zero integrations required.</p>
          </div>
        </FadeIn>

        <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-6">
          {coreModules.map((module, i) => (
            <FadeIn key={module.title} animation="fadeUp" delay={i * 60}>
              <div className="group bg-white rounded-2xl p-6 border border-gray-100 shadow-sm hover:shadow-md hover:border-gray-300 transition-all">
                <div className="w-12 h-12 rounded-xl bg-gray-100 flex items-center justify-center mb-4 group-hover:scale-110 transition-transform">
                  {iconMap[module.icon] ? (() => { const Icon = iconMap[module.icon]; return <Icon className="w-6 h-6 text-gray-700" /> })() : null}
                </div>
                <h4 className="font-bold text-gray-900 mb-2">{module.title}</h4>
                <p className="text-sm text-gray-600 leading-relaxed mb-3">{module.description}</p>
                <div className="inline-flex items-center gap-1 text-xs font-semibold text-gray-900 bg-gray-100 px-2 py-1 rounded-full">
                  {module.stat}
                </div>
              </div>
            </FadeIn>
          ))}
        </div>
      </div>
    </section>
  )
}
