import StickyNav from '@/components/StickyNav'
import ScrollProgress from '@/components/ScrollProgress'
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
    <>
      <ScrollProgress />
      <StickyNav />
      <main className="min-h-screen">
        <Hero />
        <div id="problem">
          <Problem />
        </div>
        <div id="solution">
          <Solution />
        </div>
        <div id="case-study">
          <CaseStudy />
        </div>
        <WhyForgecircle />
        <div id="how-it-works">
          <HowItWorks />
        </div>
        <TrustedBy />
        <div id="technology">
          <Technology />
        </div>
        <div id="faq">
          <FAQ />
        </div>
        <div id="cta">
          <CTA />
        </div>
        <Footer />
      </main>
    </>
  )
}
