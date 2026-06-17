'use client'

import { useEffect, useRef, useState, type ReactNode } from 'react'

type AnimationType = 'fadeUp' | 'fadeIn' | 'fadeLeft' | 'fadeRight' | 'scaleIn'

interface FadeInProps {
  children: ReactNode
  delay?: number
  duration?: number
  className?: string
  animation?: AnimationType
  threshold?: number
  once?: boolean
}

const animationMap: Record<AnimationType, string> = {
  fadeUp: 'translate-y-8 opacity-0',
  fadeIn: 'opacity-0',
  fadeLeft: '-translate-x-8 opacity-0',
  fadeRight: 'translate-x-8 opacity-0',
  scaleIn: 'scale-95 opacity-0',
}

export default function FadeIn({
  children,
  delay = 0,
  duration = 700,
  className = '',
  animation = 'fadeUp',
  threshold = 0.15,
  once = true,
}: FadeInProps) {
  const ref = useRef<HTMLDivElement>(null)
  const [isVisible, setIsVisible] = useState(false)

  useEffect(() => {
    const el = ref.current
    if (!el) return

    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          setIsVisible(true)
          if (once) observer.unobserve(el)
        } else if (!once) {
          setIsVisible(false)
        }
      },
      { threshold }
    )

    observer.observe(el)
    return () => observer.disconnect()
  }, [once, threshold])

  const baseClass = animationMap[animation]
  const visibleClass = 'translate-x-0 translate-y-0 scale-100 opacity-100'

  return (
    <div
      ref={ref}
      className={`transition-all ease-out ${isVisible ? visibleClass : baseClass} ${className}`}
      style={{
        transitionDuration: `${duration}ms`,
        transitionDelay: `${delay}ms`,
      }}
    >
      {children}
    </div>
  )
}
