'use client'

import { Puzzle, FileSpreadsheet, Unplug, ClipboardList, CalendarX, Gift } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { problems } from '@/lib/gtm-landing-data'

const iconMap: Record<string, React.ElementType> = {
  Scatter: Puzzle,
  Spreadsheet: FileSpreadsheet,
  Disconnect: Unplug,
  Clipboard: ClipboardList,
  Calendar: CalendarX,
  Gift: Gift,
}

export default function Problem() {
  return (
    <section className="py-20 lg:py-28 bg-white relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/50 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-16">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-medium mb-6 border border-gray-200">
              The reality today
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-6 font-serif">
              Your alumni are everywhere.
              <br />
              <span className="text-gray-400">Your data is nowhere.</span>
            </h2>
            <p className="text-lg text-gray-600 leading-relaxed">
              Indian universities lose millions in alumni value every year — not because alumni do not want to help,
              but because there is no platform to connect them. Here is what that looks like:
            </p>
          </div>
        </FadeIn>

        {/* Problem grid */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
          {problems.map((problem, i) => {
            const Icon = iconMap[problem.icon] || Puzzle;
            return (
            <FadeIn key={problem.title} animation="fadeUp" delay={i * 80}>
              <div className="bg-white rounded-2xl p-6 border border-gray-100 shadow-sm hover:shadow-md hover:border-gray-300 transition-all">
                <div className="w-12 h-12 rounded-xl bg-gray-100 flex items-center justify-center mb-4">
                  <Icon className="w-6 h-6 text-gray-700" />
                </div>
                <h3 className="font-bold text-lg mb-2 text-gray-900">{problem.title}</h3>
                <p className="text-sm text-gray-600 leading-relaxed">{problem.description}</p>
              </div>
            </FadeIn>
            );
          })}
        </div>

        {/* Transition line */}
        <FadeIn animation="fadeUp" delay={300}>
          <div className="text-center mt-16">
            <p className="text-xl text-gray-600 font-light">
              There is a better way.{' '}
              <span className="text-gray-900 font-semibold">One platform. One community. One login.</span>
            </p>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
