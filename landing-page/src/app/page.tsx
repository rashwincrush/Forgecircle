import Hero from '@/components/sections/Hero'
import Problem from '@/components/sections/Problem'
import Solution from '@/components/sections/Solution'
import CaseStudy from '@/components/sections/CaseStudy'
import WhyForgecircle from '@/components/sections/WhyForgecircle'
import HowItWorks from '@/components/sections/HowItWorks'
import TrustedBy from '@/components/sections/TrustedBy'
import Technology from '@/components/sections/Technology'
import FAQ from '@/components/sections/FAQ'
import CTA from '@/components/sections/CTA'
import Footer from '@/components/sections/Footer'

export default function Home() {
  return (
    <div className="min-h-screen">
      <Hero />
      <Problem />
      <Solution />
      <CaseStudy />
      <WhyForgecircle />
      <HowItWorks />
      <TrustedBy />
      <Technology />
      <FAQ />
      <CTA />
      <Footer />
    </div>
  )
}
