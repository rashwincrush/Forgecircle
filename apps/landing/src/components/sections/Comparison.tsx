'use client'

import { Check, X } from 'lucide-react'
import FadeIn from '@/components/FadeIn'
import { comparisonData } from '@/lib/gtm-landing-data'

function Cell({ value }: { value: boolean | string }) {
  if (value === true) {
    return (
      <div className="flex justify-center">
        <div className="w-6 h-6 rounded-full bg-gray-200 flex items-center justify-center">
          <Check className="w-4 h-4 text-gray-900" />
        </div>
      </div>
    )
  }
  if (value === false) {
    return (
      <div className="flex justify-center">
        <div className="w-6 h-6 rounded-full bg-gray-100 flex items-center justify-center">
          <X className="w-4 h-4 text-gray-400" />
        </div>
      </div>
    )
  }
  return <div className="text-center text-xs text-gray-500 font-medium">{value}</div>
}

export default function Comparison() {
  return (
    <section className="py-20 lg:py-28 bg-white relative overflow-hidden">
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />
      <div className="relative max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn animation="fadeUp">
          <div className="text-center max-w-3xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-medium mb-6 border border-gray-200">
              The comparison
            </div>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              ForgeCircle vs the old way
            </h2>
            <p className="text-lg text-gray-600">
              You are not choosing between ForgeCircle and nothing. You are choosing between ForgeCircle
              and the chaos of spreadsheets, WhatsApp groups, and disconnected tools.
            </p>
          </div>
        </FadeIn>

        <FadeIn animation="fadeUp" delay={100}>
          <div className="overflow-x-auto rounded-2xl border border-gray-200 shadow-sm">
            <table className="w-full bg-white">
              <thead>
                <tr className="border-b border-gray-200">
                  <th className="text-left p-4 lg:p-6 font-semibold text-gray-900 text-sm lg:text-base w-1/3">
                    Feature
                  </th>
                  <th className="p-4 lg:p-6 text-center">
                    <div className="font-bold text-gray-900 text-sm lg:text-base">ForgeCircle</div>
                    <div className="text-xs text-gray-400 mt-1">Unified platform</div>
                  </th>
                  <th className="p-4 lg:p-6 text-center">
                    <div className="font-semibold text-gray-700 text-sm lg:text-base">LinkedIn</div>
                    <div className="text-xs text-gray-400 mt-1">Generic network</div>
                  </th>
                  <th className="p-4 lg:p-6 text-center">
                    <div className="font-semibold text-gray-700 text-sm lg:text-base">Facebook</div>
                    <div className="text-xs text-gray-400 mt-1">Social media</div>
                  </th>
                  <th className="p-4 lg:p-6 text-center">
                    <div className="font-semibold text-gray-700 text-sm lg:text-base">Manual</div>
                    <div className="text-xs text-gray-400 mt-1">Excel + WhatsApp</div>
                  </th>
                </tr>
              </thead>
              <tbody>
                {comparisonData.map((row, i) => (
                  <tr
                    key={row.feature}
                    className={`border-b border-gray-100 ${i % 2 === 0 ? 'bg-gray-50/50' : 'bg-white'} ${row.forgecircle ? 'lg:bg-gray-100/20' : ''}`}
                  >
                    <td className="p-4 lg:p-6 text-sm lg:text-base text-gray-700 font-medium">
                      {row.feature}
                    </td>
                    <td className="p-4 lg:p-6"><Cell value={row.forgecircle} /></td>
                    <td className="p-4 lg:p-6"><Cell value={row.linkedin} /></td>
                    <td className="p-4 lg:p-6"><Cell value={row.facebook} /></td>
                    <td className="p-4 lg:p-6"><Cell value={row.manual} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </FadeIn>

        <FadeIn animation="fadeUp" delay={200}>
          <p className="text-center text-sm text-gray-400 mt-4">
            LinkedIn and Facebook are great products — for individuals. ForgeCircle is built for institutions.
          </p>
        </FadeIn>
      </div>
    </section>
  )
}
