'use client'

import { useState, useEffect } from 'react'
import { X, ArrowRight } from 'lucide-react'
import { contactInfo } from '@/lib/institute-data'
import FadeIn from '@/components/FadeIn'

type FormType = 'demo' | 'casestudy' | 'contact' | null

export default function CTAModal({
  activeForm,
  onClose,
}: {
  activeForm: FormType
  onClose: () => void
}) {
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'submitting' | 'success' | 'error'>('idle')

  useEffect(() => {
    if (!activeForm) return
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose()
    }
    document.addEventListener('keydown', handleEsc)
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', handleEsc)
      document.body.style.overflow = ''
    }
  }, [activeForm, onClose])

  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const form = e.currentTarget
    const formData = new FormData(form)
    const data = {
      name: formData.get('name') || '',
      email: formData.get('email') || '',
      institution: formData.get('institution') || '',
      role: formData.get('role') || '',
      message: formData.get('message') || '',
    }

    setSubmitStatus('submitting')
    try {
      const subject = encodeURIComponent(
        activeForm === 'demo'
          ? 'Demo Request — Forgecircle'
          : activeForm === 'casestudy'
            ? 'Case Study Request — Forgecircle'
            : 'Contact — Forgecircle'
      )
      const body = encodeURIComponent(
        `Name: ${data.name}\nEmail: ${data.email}\nInstitution: ${data.institution}\nRole: ${data.role}\n\nMessage:\n${data.message}`
      )
      window.location.href = `mailto:${contactInfo.email}?subject=${subject}&body=${body}`
      setSubmitStatus('success')
      form.reset()
    } catch {
      setSubmitStatus('error')
    }
  }

  if (!activeForm) return null

  return (
    <div
      className="fixed inset-0 bg-black/60 backdrop-blur-sm flex items-center justify-center z-[100] p-4"
      onClick={onClose}
    >
      <FadeIn animation="scaleIn" duration={400}>
        <div
          className="bg-white rounded-2xl p-8 max-w-md w-full shadow-2xl relative"
          onClick={(e) => e.stopPropagation()}
        >
          <button
            onClick={onClose}
            aria-label="Close"
            className="absolute top-4 right-4 w-8 h-8 rounded-full bg-gray-100 hover:bg-gray-200 flex items-center justify-center text-gray-500 hover:text-gray-700 transition-colors"
          >
            <X className="w-5 h-5" />
          </button>
          <h3 className="text-2xl font-bold text-gray-900 mb-2">
            {activeForm === 'demo' && 'Schedule Your Demo'}
            {activeForm === 'casestudy' && 'Download Case Study'}
            {activeForm === 'contact' && 'Contact Our Team'}
          </h3>
          <p className="text-gray-600 mb-6">
            {activeForm === 'demo' && 'Book a 20-minute walkthrough of the Forgecircle platform.'}
            {activeForm === 'casestudy' && 'Enter your email to receive the launch partner case study.'}
            {activeForm === 'contact' && "Tell us about your needs and we'll get back to you."}
          </p>
          <form className="space-y-4" onSubmit={handleSubmit}>
            {submitStatus === 'success' && (
              <div className="bg-green-50 border border-green-200 text-green-800 text-sm rounded-lg p-3">
                Your email client has been opened. Please send the email to complete your request.
              </div>
            )}
            {submitStatus === 'error' && (
              <div className="bg-red-50 border border-red-200 text-red-800 text-sm rounded-lg p-3">
                Something went wrong. Please email us directly at {contactInfo.email}
              </div>
            )}
            <input
              type="text"
              name="name"
              placeholder="Your Name"
              required
              className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
            />
            <input
              type="email"
              name="email"
              placeholder="Email Address"
              required
              className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
            />
            <input
              type="text"
              name="institution"
              placeholder="Institution Name"
              className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none"
            />
            <select
              name="role"
              className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none bg-white"
            >
              <option value="">Select Your Role</option>
              <option value="provost">Provost</option>
              <option value="director">Director</option>
              <option value="dean">Dean</option>
              <option value="alumni-officer">Alumni Relations Officer</option>
              <option value="placement-officer">Placement Officer</option>
              <option value="it-head">IT Head</option>
              <option value="other">Other</option>
            </select>
            {activeForm === 'contact' && (
              <textarea
                name="message"
                placeholder="Tell us about your needs..."
                rows={3}
                className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-teal-500 focus:border-transparent transition-all outline-none resize-none"
              />
            )}
            <button
              type="submit"
              disabled={submitStatus === 'submitting'}
              className="w-full px-6 py-4 bg-teal-700 text-white font-bold rounded-xl hover:bg-teal-800 transition-all shadow-lg hover:shadow-xl disabled:opacity-50 flex items-center justify-center gap-2"
            >
              {submitStatus === 'submitting' ? 'Sending...' : 'Submit'}
              {submitStatus !== 'submitting' && <ArrowRight className="w-5 h-5" />}
            </button>
          </form>
        </div>
      </FadeIn>
    </div>
  )
}
