'use client'

import { useState } from 'react'
import { Calendar, Download, MessageSquare } from 'lucide-react'

export default function CTA() {
  const [activeForm, setActiveForm] = useState<'demo' | 'casestudy' | 'contact' | null>(null)

  return (
    <section className="py-20 bg-gradient-to-br from-blue-900 to-blue-800 text-white">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold mb-4">
            Ready to Transform Your Alumni Community?
          </h2>
          <p className="text-xl text-blue-100 max-w-3xl mx-auto">
            Join Indian universities that are uniting their global alumni communities with Forgecircle.
          </p>
        </div>

        {/* CTA Options */}
        <div className="grid md:grid-cols-3 gap-8 mb-12">
          <button
            onClick={() => setActiveForm('demo')}
            className="bg-white text-gray-900 p-8 rounded-xl hover:bg-blue-50 transition-all text-left"
          >
            <Calendar className="w-8 h-8 text-blue-600 mb-4" />
            <h3 className="text-xl font-bold mb-2">Schedule Demo</h3>
            <p className="text-gray-600 text-sm">
              20-minute walkthrough. See a launch partner's implementation. Ask questions.
            </p>
          </button>

          <button
            onClick={() => setActiveForm('casestudy')}
            className="bg-white text-gray-900 p-8 rounded-xl hover:bg-blue-50 transition-all text-left"
          >
            <Download className="w-8 h-8 text-blue-600 mb-4" />
            <h3 className="text-xl font-bold mb-2">Download Case Study</h3>
            <p className="text-gray-600 text-sm">
              Full case study PDF. Metrics and results. Stakeholder quotes.
            </p>
          </button>

          <button
            onClick={() => setActiveForm('contact')}
            className="bg-white text-gray-900 p-8 rounded-xl hover:bg-blue-50 transition-all text-left"
          >
            <MessageSquare className="w-8 h-8 text-blue-600 mb-4" />
            <h3 className="text-xl font-bold mb-2">Talk to Our Team</h3>
            <p className="text-gray-600 text-sm">
              No commitment. Understand your needs. Custom implementation discussion.
            </p>
          </button>
        </div>

        {/* Forms */}
        {activeForm && (
          <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
            <div className="bg-white rounded-2xl p-8 max-w-md w-full text-gray-900">
              <h3 className="text-2xl font-bold mb-4">
                {activeForm === 'demo' && 'Schedule Your Demo'}
                {activeForm === 'casestudy' && 'Download Case Study'}
                {activeForm === 'contact' && 'Contact Our Team'}
              </h3>
              <p className="text-gray-600 mb-6">
                {activeForm === 'demo' && 'Book a 20-minute walkthrough of the Forgecircle platform.'}
                {activeForm === 'casestudy' && 'Enter your email to receive the launch partner case study.'}
                {activeForm === 'contact' && 'Tell us about your needs and we\'ll get back to you.'}
              </p>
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
                {activeForm === 'contact' && (
                  <textarea
                    placeholder="Your Message"
                    rows={4}
                    className="w-full px-4 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                  />
                )}
                <button
                  type="submit"
                  className="w-full bg-blue-900 text-white py-3 rounded-lg font-semibold hover:bg-blue-800 transition-all"
                >
                  {activeForm === 'demo' && 'Schedule Demo'}
                  {activeForm === 'casestudy' && 'Download Case Study'}
                  {activeForm === 'contact' && 'Send Message'}
                </button>
              </form>
              <button
                onClick={() => setActiveForm(null)}
                className="mt-4 w-full text-gray-600 hover:text-gray-900"
              >
                Cancel
              </button>
            </div>
          </div>
        )}

        {/* Closing Message */}
        <div className="bg-white/10 backdrop-blur-sm rounded-xl p-8 text-center">
          <p className="text-lg text-blue-100 leading-relaxed max-w-3xl mx-auto">
            Forgecircle is trusted by Indian universities to unite their global alumni communities. Let's explore what's possible for your institution.
          </p>
          <p className="text-blue-200 mt-4 font-semibold">
            No pricing surprises. No obligation. Just a conversation about value.
          </p>
        </div>

        {/* Contact Info */}
        <div className="mt-12 grid md:grid-cols-2 gap-8 text-center">
          <div>
            <p className="text-blue-200 mb-2">Email</p>
            <a href="mailto:connect@forgecircle.in" className="text-white font-semibold text-lg hover:underline">
              connect@forgecircle.in
            </a>
          </div>
          <div>
            <p className="text-blue-200 mb-2">Phone (Mon–Fri, 9am–5pm IST)</p>
            <a href="tel:+916369126439" className="text-white font-semibold text-lg hover:underline">
              +91 63691 26439
            </a>
            <p className="text-blue-200 text-sm mt-1">WhatsApp available</p>
          </div>
        </div>
      </div>
    </section>
  )
}
