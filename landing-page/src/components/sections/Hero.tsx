'use client'

import { useState } from 'react'
import { Calendar, Download } from 'lucide-react'
import LanguageToggle from '@/components/LanguageToggle'
import Image from 'next/image'

export default function Hero() {
  const [showDemoModal, setShowDemoModal] = useState(false)

  return (
    <section className="relative bg-gradient-to-br from-blue-900 via-blue-800 to-blue-900 text-white overflow-hidden">
      {/* Background pattern */}
      <div className="absolute inset-0 opacity-10">
        <div className="absolute inset-0" style={{
          backgroundImage: 'radial-gradient(circle at 2px 2px, white 1px, transparent 0)',
          backgroundSize: '40px 40px'
        }}></div>
      </div>

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-24 lg:py-32">
        <div className="absolute top-4 right-4 flex items-center gap-4">
          <LanguageToggle />
          <a href="/login" className="inline-flex items-center px-4 py-2 bg-white/10 hover:bg-white/20 rounded-lg transition-colors text-white font-medium">
            Sign In
          </a>
        </div>
        <div className="grid lg:grid-cols-2 gap-12 items-center">
          {/* Left Content */}
          <div className="space-y-8">
            <div className="mb-4">
              <Image
                src="/Forgecircle Whitelogo.png"
                alt="Forgecircle white logo"
                width={200}
                height={80}
                className="h-16 w-auto"
              />
            </div>
            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold leading-tight">
              Unify Your Alumni. Strengthen Your Institution.
            </h1>
            <p className="text-xl sm:text-2xl text-blue-100 leading-relaxed">
              The platform built FOR Indian universities. Proven with a launch partner. Ready for yours.
            </p>
            <div className="flex flex-col sm:flex-row gap-4">
              <button
                onClick={() => setShowDemoModal(true)}
                className="inline-flex items-center justify-center px-8 py-4 bg-white text-blue-900 font-semibold rounded-lg hover:bg-blue-50 transition-all shadow-lg hover:shadow-xl"
              >
                <Calendar className="w-5 h-5 mr-2" />
                See Live Demo
              </button>
              <button className="inline-flex items-center justify-center px-8 py-4 bg-transparent border-2 border-white text-white font-semibold rounded-lg hover:bg-white/10 transition-all">
                <Download className="w-5 h-5 mr-2" />
                Download Case Study
              </button>
            </div>
          </div>

          {/* Right Content - Hero Image */}
          <div className="relative">
            <div className="aspect-video bg-gradient-to-br from-blue-700 to-blue-600 rounded-2xl shadow-2xl overflow-hidden flex items-center justify-center">
              <div className="text-center p-8">
                <div className="text-6xl mb-4">🎓</div>
                <p className="text-xl font-semibold">Indian Alumni Networking</p>
                <p className="text-blue-200 mt-2">Connecting 50,000+ alumni across India</p>
              </div>
            </div>
            {/* Floating stats */}
            <div className="absolute -bottom-6 -left-6 bg-white text-blue-900 p-4 rounded-lg shadow-xl">
              <p className="text-2xl font-bold">50,000+</p>
              <p className="text-sm text-gray-600">Alumni Connected</p>
            </div>
            <div className="absolute -top-6 -right-6 bg-white text-blue-900 p-4 rounded-lg shadow-xl">
              <p className="text-2xl font-bold">40%</p>
              <p className="text-sm text-gray-600">Engagement Increase</p>
            </div>
          </div>
        </div>
      </div>

      {/* Demo Modal */}
      {showDemoModal && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-2xl p-8 max-w-md w-full">
            <h3 className="text-2xl font-bold text-gray-900 mb-4">Schedule Your Demo</h3>
            <p className="text-gray-600 mb-6">Book a 20-minute walkthrough of the Forgecircle platform.</p>
            <form className="space-y-4">
              <input
                type="text"
                placeholder="Your Name"
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              />
              <input
                type="email"
                placeholder="Email Address"
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              />
              <input
                type="text"
                placeholder="Institution Name"
                className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              />
              <select className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent">
                <option value="">Select Your Role</option>
                <option value="provost">Provost</option>
                <option value="director">Director of Alumni Relations</option>
                <option value="vp">VP of Development</option>
                <option value="other">Other</option>
              </select>
              <button
                type="submit"
                className="w-full bg-blue-900 text-white py-3 rounded-lg font-semibold hover:bg-blue-800 transition-all"
              >
                Schedule Demo
              </button>
            </form>
            <button
              onClick={() => setShowDemoModal(false)}
              className="mt-4 w-full text-gray-600 hover:text-gray-900"
            >
              Cancel
            </button>
          </div>
        </div>
      )}
    </section>
  )
}
