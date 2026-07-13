import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  EnvelopeIcon,
  PhoneIcon,
  ChatBubbleLeftRightIcon,
  PaperAirplaneIcon,
  ArrowLeftIcon
} from '@heroicons/react/24/outline';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import logger from '../utils/logger';

const FIELD_CLASS =
  'w-full rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-4 py-3 text-sm text-[var(--fc-text-heading)] placeholder-[var(--fc-text-light)] shadow-sm focus:border-[var(--fc-primary)] focus:outline-none focus:ring-4 focus:ring-[rgba(65,101,225,0.12)] min-h-[44px]';

const LABEL_CLASS = 'block text-sm font-semibold text-[var(--fc-text-body)] mb-1.5';
const ERROR_CLASS = 'mt-1.5 text-xs text-red-600';

const ContactUs = () => {
  const { user, profile } = useAuth();
  const [formValues, setFormValues] = useState({
    name: profile?.full_name || user?.user_metadata?.full_name || '',
    email: user?.email || '',
    role: 'placement_officer',
    subject: '',
    message: '',
  });
  const [errors, setErrors] = useState({});
  const [submitting, setSubmitting] = useState(false);
  const [submitted, setSubmitted] = useState(false);

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'auto' });
  }, []);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormValues((prev) => ({ ...prev, [name]: value }));
    setErrors((prev) => ({ ...prev, [name]: undefined }));
  };

  const validate = () => {
    const nextErrors = {};
    if (!formValues.name.trim()) nextErrors.name = 'Please enter your name.';
    if (!formValues.email.trim()) {
      nextErrors.email = 'Please enter your email address.';
    } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(formValues.email.trim())) {
      nextErrors.email = 'Please enter a valid email address.';
    }
    if (!formValues.subject.trim()) nextErrors.subject = 'Please add a short subject.';
    if (!formValues.message.trim()) nextErrors.message = 'Please tell us a bit more about your question.';
    return nextErrors;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSubmitted(false);
    setErrors({});
    const nextErrors = validate();
    if (Object.keys(nextErrors).length > 0) {
      setErrors(nextErrors);
      return;
    }

    setSubmitting(true);
    try {
      const { error: dbError } = await supabase.from('contact_submissions').insert({
        name: formValues.name.trim(),
        email: formValues.email.trim(),
        role: formValues.role || null,
        subject: formValues.subject.trim(),
        message: formValues.message.trim(),
      });

      if (dbError) throw dbError;
      setSubmitted(true);
      setFormValues((prev) => ({ ...prev, subject: '', message: '' }));
    } catch (err) {
      logger.error('Contact form submission failed:', err);
      setErrors({ submit: 'Failed to send your message. Please try again or email us directly.' });
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <main className="max-w-7xl mx-auto px-4 py-6" role="main">
      <div className="mb-6">
        <Link
          to="/help"
          className="inline-flex items-center gap-2 text-sm font-semibold text-[var(--fc-text-muted)] hover:text-[var(--fc-primary)] transition-colors"
        >
          <ArrowLeftIcon className="w-4 h-4" />
          Back to Help Center
        </Link>
      </div>

      <header className="mb-8">
        <p className="text-sm fc-muted mb-2">Support</p>
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">Contact Us</h1>
        <p className="text-base fc-body mt-2 max-w-2xl">
          Have questions about managing drives, applicants, or reports? Our team is here to help.
        </p>
      </header>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Form */}
        <div className="lg:col-span-2">
          <div className="fc-card p-6 md:p-8">
            {submitted ? (
              <div className="text-center py-12">
                <div className="mx-auto w-14 h-14 rounded-full bg-green-50 flex items-center justify-center mb-4">
                  <PaperAirplaneIcon className="w-7 h-7 text-green-600" />
                </div>
                <h2 className="text-xl font-bold fc-heading mb-2">Message received</h2>
                <p className="fc-body max-w-md mx-auto">
                  Thanks for reaching out. We&apos;ll get back to you at{' '}
                  <span className="font-medium text-[var(--fc-text-heading)]">{formValues.email}</span>{' '}
                  within 24 hours.
                </p>
                <button
                  onClick={() => setSubmitted(false)}
                  className="mt-6 fc-btn-primary px-5 py-2.5 text-sm min-h-[44px]"
                >
                  Send another message
                </button>
              </div>
            ) : (
              <form onSubmit={handleSubmit} className="space-y-5">
                <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
                  <div>
                    <label htmlFor="name" className={LABEL_CLASS}>Your name</label>
                    <input
                      id="name"
                      name="name"
                      type="text"
                      value={formValues.name}
                      onChange={handleChange}
                      className={FIELD_CLASS}
                      placeholder="Placement Officer"
                    />
                    {errors.name && <p className={ERROR_CLASS}>{errors.name}</p>}
                  </div>
                  <div>
                    <label htmlFor="email" className={LABEL_CLASS}>Email address</label>
                    <input
                      id="email"
                      name="email"
                      type="email"
                      autoComplete="email"
                      value={formValues.email}
                      onChange={handleChange}
                      className={FIELD_CLASS}
                      placeholder="you@institution.edu"
                    />
                    {errors.email && <p className={ERROR_CLASS}>{errors.email}</p>}
                  </div>
                </div>

                <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
                  <div>
                    <label htmlFor="role" className={LABEL_CLASS}>I am a</label>
                    <select
                      id="role"
                      name="role"
                      value={formValues.role}
                      onChange={handleChange}
                      className={FIELD_CLASS}
                    >
                      <option value="placement_officer">Placement Officer</option>
                      <option value="student">Student</option>
                      <option value="alumni">Alumni</option>
                      <option value="employer">Employer</option>
                      <option value="institution">Institution / Admin</option>
                      <option value="other">Other</option>
                    </select>
                  </div>
                  <div>
                    <label htmlFor="subject" className={LABEL_CLASS}>Subject</label>
                    <input
                      id="subject"
                      name="subject"
                      type="text"
                      value={formValues.subject}
                      onChange={handleChange}
                      className={FIELD_CLASS}
                      placeholder="e.g. Drive setup help"
                    />
                    {errors.subject && <p className={ERROR_CLASS}>{errors.subject}</p>}
                  </div>
                </div>

                <div>
                  <label htmlFor="message" className={LABEL_CLASS}>How can we help?</label>
                  <textarea
                    id="message"
                    name="message"
                    rows={5}
                    value={formValues.message}
                    onChange={handleChange}
                    className={`${FIELD_CLASS} resize-y min-h-[140px]`}
                    placeholder="Describe your question or issue..."
                  />
                  {errors.message && <p className={ERROR_CLASS}>{errors.message}</p>}
                </div>

                {errors.submit && (
                  <div className="rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-900">
                    {errors.submit}
                  </div>
                )}

                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 pt-2">
                  <p className="text-xs fc-muted max-w-sm">
                    We use your details only to follow up. Your message is stored securely and visible only to our admin team.
                  </p>
                  <button
                    type="submit"
                    disabled={submitting}
                    className="fc-btn-primary inline-flex items-center justify-center gap-2 px-6 py-2.5 text-sm min-h-[44px] disabled:opacity-60 disabled:cursor-not-allowed"
                  >
                    {submitting ? 'Sending…' : (
                      <>
                        Send message
                        <PaperAirplaneIcon className="w-4 h-4" />
                      </>
                    )}
                  </button>
                </div>
              </form>
            )}
          </div>
        </div>

        {/* Sidebar */}
        <aside className="space-y-5">
          <div className="fc-card p-6">
            <h2 className="text-lg font-bold fc-heading mb-4">Other ways to reach us</h2>
            <div className="space-y-4">
              <a
                href="mailto:connect@forgecircle.in"
                className="flex items-start gap-3 group"
              >
                <div className="w-10 h-10 rounded-xl bg-[var(--fc-primary-soft)] flex items-center justify-center flex-shrink-0">
                  <EnvelopeIcon className="w-5 h-5 text-[var(--fc-primary-text)]" />
                </div>
                <div>
                  <p className="text-sm font-semibold text-[var(--fc-text-heading)] group-hover:text-[var(--fc-primary)]">Email</p>
                  <p className="text-sm fc-muted">connect@forgecircle.in</p>
                </div>
              </a>
              <a
                href="tel:+916369126439"
                className="flex items-start gap-3 group"
              >
                <div className="w-10 h-10 rounded-xl bg-[var(--fc-primary-soft)] flex items-center justify-center flex-shrink-0">
                  <PhoneIcon className="w-5 h-5 text-[var(--fc-primary-text)]" />
                </div>
                <div>
                  <p className="text-sm font-semibold text-[var(--fc-text-heading)] group-hover:text-[var(--fc-primary)]">Phone</p>
                  <p className="text-sm fc-muted">Mon–Fri, 9am–5pm IST</p>
                  <p className="text-sm text-[var(--fc-text-body)]">+91 63691 26439</p>
                </div>
              </a>
              <Link
                to="/help"
                className="flex items-start gap-3 group"
              >
                <div className="w-10 h-10 rounded-xl bg-[var(--fc-primary-soft)] flex items-center justify-center flex-shrink-0">
                  <ChatBubbleLeftRightIcon className="w-5 h-5 text-[var(--fc-primary-text)]" />
                </div>
                <div>
                  <p className="text-sm font-semibold text-[var(--fc-text-heading)] group-hover:text-[var(--fc-primary)]">Help Center</p>
                  <p className="text-sm fc-muted">Browse PO-specific guides</p>
                </div>
              </Link>
            </div>
          </div>
        </aside>
      </div>
    </main>
  );
};

export default ContactUs;
