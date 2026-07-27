'use client'

import { Mail } from 'lucide-react'
import Image from 'next/image'
import { SVGProps } from 'react'
import FadeIn from '@/components/FadeIn'

// Custom social icons
const SocialLinkedin = (props: SVGProps<SVGSVGElement>) => (
  <svg {...props} viewBox="0 0 24 24" fill="currentColor">
    <path d="M16 8a6 6 0 0 1 6 6v7h-4v-7a2 2 0 0 0-2-2 2 2 0 0 0-2 2v7h-4v-7a6 6 0 0 1 6-6z"/>
    <rect x="2" y="9" width="4" height="12"/>
    <circle cx="4" cy="4" r="2"/>
  </svg>
)

const SocialTwitter = (props: SVGProps<SVGSVGElement>) => (
  <svg {...props} viewBox="0 0 24 24" fill="currentColor">
    <path d="M22 4s-.7 2.1-2 3.4c1.6 10-9.4 17.3-18 11.6 2.2.1 4.4-.6 6-2C3 15.5.5 9.6 3 5c2.2 2.6 5.6 4.1 9 4-.9-4.2 4-6.6 7-3.8 1.1 0 3-1.2 3-1.2z"/>
  </svg>
)

const SocialFacebook = (props: SVGProps<SVGSVGElement>) => (
  <svg {...props} viewBox="0 0 24 24" fill="currentColor">
    <path d="M18 2h-3a5 5 0 0 0-5 5v3H7v4h3v8h4v-8h3l1-4h-4V7a1 1 0 0 1 1-1h3z"/>
  </svg>
)

export default function Footer() {
  return (
    <footer className="bg-theme-dark text-white py-16 border-t border-white/5">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="grid md:grid-cols-4 gap-12 mb-12">
            {/* Company Info */}
            <div className="space-y-4">
              <div className="flex items-center space-x-2">
                <Image
                  src="/Forgecircle Whitelogo.png"
                  alt="Forgecircle white logo"
                  width={150}
                  height={60}
                  className="h-12 w-auto brightness-0 invert"
                />
              </div>
              <p className="text-slate-400 leading-relaxed">
                The alumni engagement platform built for Indian universities. Proven with a launch partner. Ready for yours.
              </p>
              <p className="text-slate-500 text-sm">
                Made for Indian universities, by people who understand Indian higher education.
              </p>
            </div>

            {/* Quick Links */}
            <div>
              <h4 className="font-bold mb-4 text-slate-200">Quick Links</h4>
              <ul className="space-y-2">
                <li><a href="#features" className="text-slate-400 hover:text-white transition-colors text-sm">Features</a></li>
                <li><a href="#case-study" className="text-slate-400 hover:text-white transition-colors text-sm">Case Studies</a></li>
                <li><a href="#about" className="text-slate-400 hover:text-white transition-colors text-sm">About</a></li>
                <li><a href="#contact" className="text-slate-400 hover:text-white transition-colors text-sm">Contact</a></li>
              </ul>
            </div>

            {/* Legal */}
            <div>
              <h4 className="font-bold mb-4 text-slate-200">Legal</h4>
              <ul className="space-y-2">
                <li><a href="/privacy" className="text-slate-400 hover:text-white transition-colors text-sm">Privacy Policy</a></li>
                <li><a href="/terms" className="text-slate-400 hover:text-white transition-colors text-sm">Terms of Service</a></li>
                <li><a href="/cookies" className="text-slate-400 hover:text-white transition-colors text-sm">Cookie Policy</a></li>
              </ul>
            </div>

            {/* Newsletter */}
            <div>
              <h4 className="font-bold mb-4 text-slate-200">Stay Updated</h4>
              <p className="text-slate-400 text-sm mb-4 leading-relaxed">
                Get alumni engagement best practices for Indian institutions.
              </p>
              <form className="space-y-2" onSubmit={(e) => e.preventDefault()}>
                <input
                  type="email"
                  placeholder="Your email"
                  className="w-full px-4 py-2.5 bg-white/5 border border-white/10 rounded-xl text-white placeholder-slate-500 focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none text-sm"
                />
                <button
                  type="submit"
                  className="w-full px-4 py-2.5 bg-teal-700 text-white rounded-xl hover:bg-teal-600 transition-colors font-semibold text-sm"
                >
                  Subscribe
                </button>
              </form>
            </div>
          </div>
        </FadeIn>

        {/* Social Links & CTA */}
        <div className="border-t border-white/5 pt-8 flex flex-col md:flex-row justify-between items-center gap-6">
          <div className="flex space-x-4">
            <a href="https://linkedin.com/company/forgecircle" target="_blank" rel="noopener noreferrer" className="w-10 h-10 rounded-full bg-white/5 flex items-center justify-center text-slate-400 hover:text-white hover:bg-white/10 transition-all">
              <SocialLinkedin className="w-5 h-5" />
            </a>
            <a href="https://twitter.com/forgecircle" target="_blank" rel="noopener noreferrer" className="w-10 h-10 rounded-full bg-white/5 flex items-center justify-center text-slate-400 hover:text-white hover:bg-white/10 transition-all">
              <SocialTwitter className="w-5 h-5" />
            </a>
            <a href="https://facebook.com/forgecircle" target="_blank" rel="noopener noreferrer" className="w-10 h-10 rounded-full bg-white/5 flex items-center justify-center text-slate-400 hover:text-white hover:bg-white/10 transition-all">
              <SocialFacebook className="w-5 h-5" />
            </a>
            <a href="mailto:connect@forgecircle.in" className="w-10 h-10 rounded-full bg-white/5 flex items-center justify-center text-slate-400 hover:text-white hover:bg-white/10 transition-all">
              <Mail className="w-5 h-5" />
            </a>
          </div>

          <button className="inline-flex items-center justify-center px-6 py-3 bg-teal-700 text-white font-semibold rounded-xl hover:bg-teal-600 transition-all shadow-lg hover:shadow-xl text-sm">
            Schedule Demo
          </button>
        </div>

        {/* Copyright */}
        <div className="mt-8 text-center text-slate-600 text-sm">
          <p>© {new Date().getFullYear()} Forgecircle. All rights reserved.</p>
          <p className="mt-2">Built for Indian universities. Made with care in India.</p>
        </div>
      </div>
    </footer>
  )
}
