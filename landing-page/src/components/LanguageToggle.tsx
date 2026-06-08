'use client'

import { useState } from 'react'
import { Globe } from 'lucide-react'

export default function LanguageToggle() {
  const [language, setLanguage] = useState<'en' | 'hi'>('en')

  return (
    <button
      onClick={() => setLanguage(language === 'en' ? 'hi' : 'en')}
      className="flex items-center space-x-2 px-4 py-2 bg-white/10 hover:bg-white/20 rounded-lg transition-colors text-white"
      aria-label="Toggle language"
    >
      <Globe className="w-5 h-5" />
      <span className="font-medium">{language === 'en' ? 'EN' : 'हिंदी'}</span>
    </button>
  )
}
