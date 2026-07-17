'use client'

import { useEffect, useState } from 'react'
import Image from 'next/image'
import Link from 'next/link'
import { Menu, X, LayoutGrid, ArrowLeft } from 'lucide-react'

const templateLinks = [
  { label: 'Corporate', href: '/templates/corporate' },
  { label: 'Storytelling', href: '/templates/storytelling' },
  { label: 'Modern SaaS', href: '/templates/modern-saas' },
  { label: 'Immersive', href: '/templates/immersive' },
]

interface TemplateNavProps {
  /** Current template slug to highlight in the switcher */
  activeTemplate?: string
  /** Override nav background — 'light' for white bg pages, 'dark' for dark bg pages */
  theme?: 'light' | 'dark'
}

export default function TemplateNav({ activeTemplate, theme = 'light' }: TemplateNavProps) {
  const [scrolled, setScrolled] = useState(false)
  const [mobileOpen, setMobileOpen] = useState(false)
  const [switcherOpen, setSwitcherOpen] = useState(false)

  const isDark = theme === 'dark'

  useEffect(() => {
    const handleScroll = () => setScrolled(window.scrollY > 50)
    window.addEventListener('scroll', handleScroll, { passive: true })
    return () => window.removeEventListener('scroll', handleScroll)
  }, [])

  useEffect(() => {
    if (!mobileOpen) return
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMobileOpen(false)
    }
    document.addEventListener('keydown', handleEsc)
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', handleEsc)
      document.body.style.overflow = ''
    }
  }, [mobileOpen])

  const scrollToCTA = () => {
    setMobileOpen(false)
    const el = document.getElementById('cta')
    if (el) {
      const top = el.getBoundingClientRect().top + window.scrollY - 80
      window.scrollTo({ top, behavior: 'smooth' })
    }
  }

  // Determine surface styles based on scroll state + theme
  const surfaceBg = scrolled
    ? isDark
      ? 'bg-[#111B2E]/80 backdrop-blur-xl shadow-lg border-b border-white/10'
      : 'bg-white/80 backdrop-blur-xl shadow-lg border-b border-gray-100'
    : 'bg-transparent'

  const textColor = isDark
    ? scrolled
      ? 'text-white'
      : 'text-white'
    : scrolled
      ? 'text-gray-900'
      : 'text-white'

  const subTextColor = isDark ? 'text-slate-300' : scrolled ? 'text-gray-600' : 'text-white/80'

  return (
    <nav className={`fixed top-0 left-0 right-0 z-50 transition-all duration-500 ${surfaceBg}`}>
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16 lg:h-20">
          {/* Logo + back link */}
          <div className="flex items-center gap-4">
            <Link
              href="/templates"
              className={`flex items-center gap-1.5 text-sm font-medium transition-colors ${subTextColor} hover:opacity-80`}
            >
              <ArrowLeft className="w-4 h-4" />
              <span className="hidden sm:inline">All Templates</span>
            </Link>
            <div className="w-px h-6 bg-current opacity-20" />
            <Link href="/" className="flex items-center">
              <Image
                src="/Forgecirclenobg.png"
                alt="Forgecircle"
                width={140}
                height={40}
                className={`h-8 w-auto ${!scrolled && !isDark ? 'brightness-0 invert' : ''}`}
              />
            </Link>
          </div>

          {/* Desktop: Template switcher + CTA */}
          <div className="hidden lg:flex items-center gap-3">
            {/* Template switcher dropdown */}
            <div className="relative">
              <button
                onClick={() => setSwitcherOpen(!switcherOpen)}
                className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition-all ${
                  isDark
                    ? 'text-white hover:bg-white/10'
                    : scrolled
                      ? 'text-gray-700 hover:bg-gray-100'
                      : 'text-white hover:bg-white/10'
                }`}
              >
                <LayoutGrid className="w-4 h-4" />
                Templates
              </button>
              {switcherOpen && (
                <>
                  <div className="fixed inset-0 z-10" onClick={() => setSwitcherOpen(false)} />
                  <div className="absolute right-0 mt-2 w-56 bg-white rounded-xl shadow-2xl border border-gray-100 overflow-hidden z-20">
                    <div className="px-4 py-2 text-xs font-semibold text-gray-400 uppercase tracking-wide">
                      Switch Template
                    </div>
                    {templateLinks.map((link) => {
                      const slug = link.href.split('/').pop()
                      const isActive = slug === activeTemplate
                      return (
                        <Link
                          key={link.href}
                          href={link.href}
                          onClick={() => setSwitcherOpen(false)}
                          className={`flex items-center justify-between px-4 py-3 text-sm font-medium transition-colors ${
                            isActive
                              ? 'bg-teal-50 text-teal-700'
                              : 'text-gray-700 hover:bg-gray-50'
                          }`}
                        >
                          {link.label}
                          {isActive && <span className="w-2 h-2 bg-teal-500 rounded-full" />}
                        </Link>
                      )
                    })}
                  </div>
                </>
              )}
            </div>

            <Link
              href="/login"
              className={`px-4 py-2 rounded-lg text-sm font-semibold transition-all ${subTextColor} hover:opacity-80`}
            >
              Sign In
            </Link>
            <button
              onClick={scrollToCTA}
              className="px-5 py-2.5 rounded-lg text-sm font-semibold bg-teal-700 text-white hover:bg-teal-800 shadow-md hover:shadow-lg transition-all"
            >
              Schedule Demo
            </button>
          </div>

          {/* Mobile menu button */}
          <button
            onClick={() => setMobileOpen(!mobileOpen)}
            className={`lg:hidden p-2 rounded-lg transition-colors ${textColor} hover:bg-current/10`}
          >
            {mobileOpen ? <X className="w-6 h-6" /> : <Menu className="w-6 h-6" />}
          </button>
        </div>
      </div>

      {/* Mobile menu */}
      {mobileOpen && (
        <div className="lg:hidden bg-white/95 backdrop-blur-xl border-b border-gray-100 shadow-lg">
          <div className="px-4 py-4 space-y-1">
            <div className="px-4 py-2 text-xs font-semibold text-gray-400 uppercase tracking-wide">
              Templates
            </div>
            {templateLinks.map((link) => {
              const slug = link.href.split('/').pop()
              const isActive = slug === activeTemplate
              return (
                <Link
                  key={link.href}
                  href={link.href}
                  onClick={() => setMobileOpen(false)}
                  className={`block px-4 py-3 rounded-lg text-sm font-medium transition-colors ${
                    isActive ? 'text-teal-700 bg-teal-50' : 'text-gray-700 hover:bg-gray-50'
                  }`}
                >
                  {link.label}
                </Link>
              )
            })}
            <div className="pt-3 border-t border-gray-100 flex flex-col gap-2">
              <Link href="/login" className="px-4 py-3 text-sm font-semibold text-gray-700">
                Sign In
              </Link>
              <button
                onClick={scrollToCTA}
                className="px-4 py-3 bg-teal-700 text-white rounded-lg text-sm font-semibold"
              >
                Schedule Demo
              </button>
            </div>
          </div>
        </div>
      )}
    </nav>
  )
}
