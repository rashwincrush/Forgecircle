import StickyNav from '@/components/StickyNav'
import ScrollProgress from '@/components/ScrollProgress'
import Hero from '@/components/sections/Hero'
import StakeholderSelector from '@/components/sections/StakeholderSelector'
import InstitutionTypeSelector from '@/components/sections/InstitutionTypeSelector'
import Problem from '@/components/sections/Problem'
import Solution from '@/components/sections/Solution'
import Comparison from '@/components/sections/Comparison'
import HowItWorks from '@/components/sections/HowItWorks'
import SandboxCTA from '@/components/sections/SandboxCTA'
import Pricing from '@/components/sections/Pricing'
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
        {/* 1. Hero — clear headline + dual CTA + dashboard preview */}
        <Hero />

        {/* 2. Stakeholder selector — "Who are you?" personalized value props */}
        <StakeholderSelector />

        {/* 3. Institution type selector — discipline-specific stats & features */}
        <InstitutionTypeSelector />

        {/* 4. Problem — story-driven pain points */}
        <div id="problem">
          <Problem />
        </div>

        {/* 5. Solution — story narrative + module grid */}
        <div id="solution">
          <Solution />
        </div>

        {/* 6. Comparison — ForgeCircle vs alternatives */}
        <Comparison />

        {/* 7. How it works — 3 simple steps */}
        <div id="how-it-works">
          <HowItWorks />
        </div>

        {/* 8. Sandbox CTA — "Explore in 15 minutes" */}
        <SandboxCTA />

        {/* 9. Pricing — 3 packages with monthly/annual toggle */}
        <Pricing />

        {/* 10. Technology — stack, security, compliance */}
        <div id="technology">
          <Technology />
        </div>

        {/* 11. FAQ — objection handling */}
        <FAQ />

        {/* 12. Final CTA */}
        <div id="cta" className="scroll-mt-20">
          <CTA />
        </div>
        <Footer />
      </main>
    </>
  )
}
