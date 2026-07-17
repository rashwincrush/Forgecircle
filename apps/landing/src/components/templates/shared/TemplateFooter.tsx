import Link from 'next/link'
import Image from 'next/image'
import { Mail, Phone, MapPin } from 'lucide-react'
import { contactInfo } from '@/lib/institute-data'

export default function TemplateFooter() {
  return (
    <footer className="bg-[#111B2E] text-white py-16">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid md:grid-cols-2 lg:grid-cols-4 gap-12 mb-12">
          {/* Brand */}
          <div className="lg:col-span-1">
            <Image
              src="/Forgecircle Whitelogo.png"
              alt="Forgecircle"
              width={160}
              height={46}
              className="h-10 w-auto mb-4"
            />
            <p className="text-slate-400 text-sm leading-relaxed">
              The alumni engagement platform built for Indian universities. Unify your alumni.
              Strengthen your institution.
            </p>
          </div>

          {/* Platform */}
          <div>
            <h4 className="text-sm font-semibold text-white mb-4 uppercase tracking-wide">Platform</h4>
            <ul className="space-y-3 text-sm text-slate-400">
              <li><Link href="/templates/corporate" className="hover:text-teal-400 transition-colors">Corporate Template</Link></li>
              <li><Link href="/templates/storytelling" className="hover:text-teal-400 transition-colors">Storytelling Template</Link></li>
              <li><Link href="/templates/modern-saas" className="hover:text-teal-400 transition-colors">Modern SaaS Template</Link></li>
              <li><Link href="/templates/immersive" className="hover:text-teal-400 transition-colors">Immersive Template</Link></li>
            </ul>
          </div>

          {/* Company */}
          <div>
            <h4 className="text-sm font-semibold text-white mb-4 uppercase tracking-wide">Company</h4>
            <ul className="space-y-3 text-sm text-slate-400">
              <li><Link href="/" className="hover:text-teal-400 transition-colors">Home</Link></li>
              <li><Link href="/login" className="hover:text-teal-400 transition-colors">Sign In</Link></li>
              <li><a href={`mailto:${contactInfo.email}`} className="hover:text-teal-400 transition-colors">Contact</a></li>
            </ul>
          </div>

          {/* Contact */}
          <div>
            <h4 className="text-sm font-semibold text-white mb-4 uppercase tracking-wide">Get in Touch</h4>
            <ul className="space-y-3 text-sm text-slate-400">
              <li className="flex items-center gap-2">
                <Mail className="w-4 h-4 text-teal-400" />
                <a href={`mailto:${contactInfo.email}`} className="hover:text-teal-400 transition-colors">{contactInfo.email}</a>
              </li>
              <li className="flex items-center gap-2">
                <Phone className="w-4 h-4 text-teal-400" />
                <a href={`tel:${contactInfo.phone}`} className="hover:text-teal-400 transition-colors">{contactInfo.phone}</a>
              </li>
              <li className="flex items-center gap-2">
                <MapPin className="w-4 h-4 text-teal-400" />
                <span>India</span>
              </li>
            </ul>
          </div>
        </div>

        <div className="pt-8 border-t border-white/10 flex flex-col sm:flex-row justify-between items-center gap-4">
          <p className="text-slate-500 text-sm">
            &copy; {new Date().getFullYear()} Forgecircle. All rights reserved.
          </p>
          <p className="text-slate-500 text-sm">
            Built for Indian universities. Piloted with a launch partner.
          </p>
        </div>
      </div>
    </footer>
  )
}
