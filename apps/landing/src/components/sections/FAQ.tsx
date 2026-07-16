'use client'

import { useState } from 'react'
import { ChevronDown, ChevronUp } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const faqs = [
  {
    question: 'How long does it take to launch?',
    answer: 'Typically 2-3 weeks from sign-up to go-live for core features. This includes data migration, user training, and configuration based on your institution\'s needs. Education-matched job recommendations work out of the box with no setup. Some integrations (email delivery, Google Calendar, AI Career Fit analysis) require additional provider configuration and may take longer.',
  },
  {
    question: 'Is my alumni data secure?',
    answer: 'We take security seriously with 100+ row-level security policies, encrypted data at rest and in transit, and role-based access control. We have implemented a GDPR/DPDP compliance framework including data subject request workflows, consent management, and privacy center. Full compliance certification and DPA are in progress.',
  },
  {
    question: 'Can we customize it for our institution?',
    answer: 'Yes, Forgecircle is highly customizable. We tailor the platform based on your specific needs including custom branding, institutional workflows, regional chapter structures, and integration with your existing systems.',
  },
  {
    question: 'What if we have chapters across different countries?',
    answer: 'Forgecircle is designed for distributed networks. Features include regional chapter management, timezone-aware scheduling, and localized content. Multi-language support is on our roadmap and will be added in a future release.',
  },
  {
    question: 'Do you offer support during implementation?',
    answer: 'Yes, we provide personalized onboarding with direct founder support. This includes data migration assistance, admin training, user onboarding materials, and technical support throughout the implementation phase.',
  },
  {
    question: 'How is it different from LinkedIn?',
    answer: 'LinkedIn is a general professional networking platform. Forgecircle is purpose-built for universities, focused on your institution\'s alumni community. It includes features like mentorship programs, alumni-specific job portals, chapter management, and institutional analytics that LinkedIn doesn\'t offer.',
  },
  {
    question: 'Can students and alumni both use it?',
    answer: 'Yes, with role-based access controls. Students can access mentorship, job opportunities, and networking features. Alumni get full access to all features including job posting, mentorship, and directory. Admins have complete control over permissions.',
  },
  {
    question: 'How do you handle data privacy for Indian institutions?',
    answer: 'We have implemented a GDPR/DPDP compliance framework including data export, deletion, consent management, and a privacy center for data subject requests. Data is hosted on Supabase infrastructure. Alumni have control over their privacy settings and can request data deletion. Full compliance certification and DPA documentation are in progress.',
  },
  {
    question: 'What happens to our existing alumni data?',
    answer: 'We handle secure data migration from your existing systems (spreadsheets, databases, CRMs). Our team ensures data integrity, de-duplicates records, and maps fields to the new system. Your data remains yours throughout the process.',
  },
  {
    question: 'Can we integrate with our existing systems?',
    answer: 'We offer integrations with common university systems and provide API access for custom integrations. API documentation and an integration catalog are on our roadmap. Contact us to discuss your specific integration needs.',
  },
  {
    question: 'How do you measure success?',
    answer: 'We provide comprehensive analytics including engagement rates, event attendance, mentorship sessions, job placements, donation trends, and user activity. We also work with you to define custom KPIs based on your institutional goals.',
  },
  {
    question: 'What training do you provide?',
    answer: 'We provide personalized onboarding for admins, chapter leaders, and end users. This includes live training sessions, documentation, and user guides. Video tutorials and ongoing webinars are being developed.',
  },
  {
    question: 'How do you handle software updates?',
    answer: 'Updates are deployed automatically with no downtime. New features are rolled out regularly based on customer feedback. We maintain backward compatibility and provide advance notice of significant changes.',
  },
  {
    question: 'Can alumni opt out of communications?',
    answer: 'Yes, alumni have full control over their communication preferences. They can opt out of specific types of communications (events, jobs, newsletters) while staying connected to the platform. We comply with all unsubscribe regulations.',
  },
  {
    question: 'What if we need to scale?',
    answer: 'Forgecircle is built on Supabase infrastructure with automated backups and point-in-time recovery. The platform is designed to scale with your institution. We are currently in pilot stage and will publish performance benchmarks and uptime data as we scale.',
  },
]

export default function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(null)

  return (
    <section className="py-24 bg-white relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-amber-50 text-amber-700 text-sm font-semibold mb-4 border border-amber-100">
              FAQ
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Frequently Asked Questions
            </h2>
            <p className="text-xl text-gray-600">
              Everything you need to know about Forgecircle for Indian universities.
            </p>
          </div>
        </FadeIn>

        <div className="space-y-3">
          {faqs.map((faq, index) => (
            <FadeIn key={index} delay={Math.min(index * 30, 300)} animation="fadeUp">
              <div className="border border-gray-200 rounded-xl overflow-hidden hover:border-gray-300 transition-colors bg-white">
                <button
                  onClick={() => setOpenIndex(openIndex === index ? null : index)}
                  aria-expanded={openIndex === index}
                  aria-controls={`faq-panel-${index}`}
                  id={`faq-button-${index}`}
                  className="w-full px-6 py-5 text-left flex items-center justify-between hover:bg-gray-50/50 transition-colors group"
                >
                  <span className="font-semibold text-gray-900 group-hover:text-teal-700 transition-colors pr-4">{faq.question}</span>
                  <div className={`flex-shrink-0 w-8 h-8 rounded-full flex items-center justify-center transition-all ${
                    openIndex === index ? 'bg-teal-100 text-teal-600 rotate-180' : 'bg-gray-100 text-gray-500'
                  }`}>
                    <ChevronDown className="w-5 h-5" />
                  </div>
                </button>
                <div
                  id={`faq-panel-${index}`}
                  role="region"
                  aria-labelledby={`faq-button-${index}`}
                  className={`faq-content ${openIndex === index ? 'open' : ''}`}
                >
                  <div>
                    <div className="px-6 pb-5 text-gray-700 leading-relaxed border-t border-gray-100 pt-4">
                      {faq.answer}
                    </div>
                  </div>
                </div>
              </div>
            </FadeIn>
          ))}
        </div>
      </div>
    </section>
  )
}
