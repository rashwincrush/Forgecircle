'use client'

import { useEffect } from 'react'

export default function GoogleAnalytics() {
  useEffect(() => {
    // Add Google Analytics 4 tracking
    const script = document.createElement('script')
    script.src = `https://www.googletagmanager.com/gtag/js?id=G-XXXXXXXXXX`
    script.async = true
    document.head.appendChild(script)

    const script2 = document.createElement('script')
    script2.innerHTML = `
      window.dataLayer = window.dataLayer || [];
      function gtag(){dataLayer.push(arguments);}
      gtag('js', new Date());
      gtag('config', 'G-XXXXXXXXXX');
    `
    document.head.appendChild(script2)

    return () => {
      document.head.removeChild(script)
      document.head.removeChild(script2)
    }
  }, [])

  return null
}
