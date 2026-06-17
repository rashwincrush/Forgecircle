'use client'

import { useState } from 'react'
import { ChevronDown, ChevronUp } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const faqs = [
  {
    question: 'How long does it take to launch?',
    answer: 'Typically 2-3 weeks from sign-up to go-live. We handle the entire onboarding process including data migration, user training, and custom configuration based on your institution\'s specific needs.',
  },
  {
    question: 'Is my alumni data secure?',
    answer: 'Absolutely. We implement enterprise-grade security with 100+ row-level security policies, encrypted data at rest and in transit, role-based access control, and regular security audits. We are fully GDPR compliant and follow India data protection regulations.',
  },
  {
    question: 'Can we customize it for our institution?',
    answer: 'Yes, Forgecircle is highly customizable. We tailor the platform based on your specific needs including custom branding, institutional workflows, regional chapter structures, and integration with your existing systems.',
  },
  {
    question: 'What if we have chapters across different countries?',
    answer: 'Forgecircle is designed for distributed networks. Our launch partner has alumni across 8 countries on the platform. Features include multi-language support, regional chapter management, timezone-aware scheduling, and localized content.',
  },
  {
    question: 'Do you offer support during implementation?',
    answer: 'Yes, we provide white-glove onboarding with a dedicated success manager. This includes data migration assistance, admin training, user onboarding materials, and ongoing technical support throughout the implementation phase.',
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
    answer: 'We are fully GDPR compliant and follow India\'s data protection regulations. Data is hosted in secure regions, with clear data ownership policies. Alumni have full control over their privacy settings and can request data deletion at any time.',
  },
  {
    question: 'What happens to our existing alumni data?',
    answer: 'We handle secure data migration from your existing systems (spreadsheets, databases, CRMs). Our team ensures data integrity, de-duplicates records, and maps fields to the new system. Your data remains yours throughout the process.',
  },
  {
    question: 'Can we integrate with our existing systems?',
    answer: 'Yes, we offer integrations with common university systems including SIS (Student Information Systems), CRM platforms, and authentication providers. We also provide API access for custom integrations.',
  },
  {
    question: 'How do you measure success?',
    answer: 'We provide comprehensive analytics including engagement rates, event attendance, mentorship sessions, job placements, donation trends, and user activity. We also work with you to define custom KPIs based on your institutional goals.',
  },
  {
    question: 'What training do you provide?',
    answer: 'We provide comprehensive training for admins, chapter leaders, and end users. This includes video tutorials, documentation, live training sessions, and ongoing webinars. We also provide user guides and best practice resources.',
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
    answer: 'Forgecircle is built to scale. Our infrastructure can handle from 1,000 to 1,000,000+ alumni without performance degradation. As you grow, we ensure consistent performance and feature availability.',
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
                  className="w-full px-6 py-5 text-left flex items-center justify-between hover:bg-gray-50/50 transition-colors group"
                >
                  <span className="font-semibold text-gray-900 group-hover:text-blue-700 transition-colors pr-4">{faq.question}</span>
                  <div className={`flex-shrink-0 w-8 h-8 rounded-full flex items-center justify-center transition-all ${
                    openIndex === index ? 'bg-blue-100 text-blue-600 rotate-180' : 'bg-gray-100 text-gray-500'
                  }`}>
                    <ChevronDown className="w-5 h-5" />
                  </div>
                </button>
                <div className={`faq-content ${openIndex === index ? 'open' : ''}`}>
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
