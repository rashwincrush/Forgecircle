import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ChevronRightIcon,
  ChevronDownIcon,
  MagnifyingGlassIcon,
  EnvelopeIcon,
  DocumentTextIcon,
  UsersIcon,
  BriefcaseIcon,
  ShieldCheckIcon
} from '@heroicons/react/24/outline';

const FAQItem = ({ question, children, defaultOpen = false }) => {
  const [open, setOpen] = useState(defaultOpen);
  return (
    <div className="fc-card p-0 overflow-hidden">
      <button
        type="button"
        onClick={() => setOpen(!open)}
        className="w-full flex items-center justify-between p-5 text-left focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
        aria-expanded={open}
      >
        <span className="font-semibold text-[var(--fc-text-heading)] text-base">{question}</span>
        {open ? (
          <ChevronDownIcon className="w-5 h-5 text-[var(--fc-text-muted)] flex-shrink-0" />
        ) : (
          <ChevronRightIcon className="w-5 h-5 text-[var(--fc-text-muted)] flex-shrink-0" />
        )}
      </button>
      {open && (
        <div className="px-5 pb-5 text-sm fc-body leading-relaxed border-t border-[var(--fc-divider)] pt-4">
          {children}
        </div>
      )}
    </div>
  );
};

const TopicCard = ({ icon: Icon, title, description, to }) => (
  <Link
    to={to}
    className="fc-card p-5 block hover:shadow-md transition-shadow focus:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-primary)]"
  >
    <div className="w-10 h-10 rounded-xl bg-[var(--fc-primary-soft)] flex items-center justify-center mb-3">
      <Icon className="w-5 h-5 text-[var(--fc-primary-text)]" />
    </div>
    <h3 className="text-base font-bold fc-heading mb-1">{title}</h3>
    <p className="text-sm fc-body">{description}</p>
  </Link>
);

const HelpCenter = () => {
  const [search, setSearch] = useState('');

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'auto' });
  }, []);

  return (
    <main className="max-w-7xl mx-auto px-4 py-6" role="main">
      <header className="mb-8">
        <p className="text-sm fc-muted mb-2">Support</p>
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">Help Center</h1>
        <p className="text-base fc-body mt-2 max-w-2xl">
          Find answers to common questions about the Placement Officer workspace.
        </p>
      </header>

      {/* Search */}
      <div className="fc-card p-6 mb-6">
        <label htmlFor="help-search" className="sr-only">Search help articles</label>
        <div className="relative">
          <MagnifyingGlassIcon className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-[var(--fc-text-muted)]" />
          <input
            id="help-search"
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search help articles..."
            className="w-full pl-11 pr-4 py-3 rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] text-sm text-[var(--fc-text-heading)] placeholder-[var(--fc-text-light)] focus:border-[var(--fc-primary)] focus:outline-none focus:ring-4 focus:ring-[rgba(65,101,225,0.12)] min-h-[44px]"
          />
        </div>
      </div>

      {/* Topic cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5 mb-8">
        <TopicCard
          icon={BriefcaseIcon}
          title="Placement Drives"
          description="Create, publish, and manage campus placement drives."
          to="/admin/placement/drives"
        />
        <TopicCard
          icon={UsersIcon}
          title="Applicants"
          description="Track student applications, interviews, and offers."
          to="/admin/placement/drives"
        />
        <TopicCard
          icon={ShieldCheckIcon}
          title="Account Security"
          description="Password, security question, and data export."
          to="/profile/security"
        />
        <TopicCard
          icon={DocumentTextIcon}
          title="Reports"
          description="View placement outcomes and drive analytics."
          to="/admin/placement/reports"
        />
      </div>

      {/* FAQs */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 space-y-4">
          <h2 className="text-xl font-bold fc-heading mb-4">Frequently Asked Questions</h2>
          <FAQItem question="How do I create a placement drive?" defaultOpen>
            <p>
              Go to <Link to="/admin/placement/drives" className="text-[var(--fc-primary)] hover:underline">Drives</Link>{' '}
              and click <strong>New Drive</strong>. Fill in the drive details, link eligible jobs, set the application window, and publish when ready.
            </p>
          </FAQItem>
          <FAQItem question="How do I review and shortlist applicants?">
            <p>
              Open a drive and select the <strong>Applicants</strong> tab. You can filter by status, view resumes, and move candidates through stages like shortlisted, interviewing, and offered.
            </p>
          </FAQItem>
          <FAQItem question="How do I schedule interviews?">
            <p>
              From the Applicants tab, select candidates and update their status to <strong>Interviewing</strong>. You can also add interview notes and feedback as the process continues.
            </p>
          </FAQItem>
          <FAQItem question="How do I manage company and job listings?">
            <p>
              Use the <Link to="/admin/placement/companies" className="text-[var(--fc-primary)] hover:underline">Companies</Link>{' '}
              page to add employers and the <strong>Jobs</strong> page to create roles. Once approved, link them to a drive.
            </p>
          </FAQItem>
          <FAQItem question="Where can I view placement outcomes?">
            <p>
              Visit the <Link to="/admin/placement/reports" className="text-[var(--fc-primary)] hover:underline">Reports</Link>{' '}
              section to see drive-level statistics, applicant funnel, and offer conversion summaries.
            </p>
          </FAQItem>
          <FAQItem question="I forgot my password.">
            <p>
              Use the <Link to="/forgot-password" className="text-[var(--fc-primary)] hover:underline">Forgot Password</Link>{' '}
              page, or change your password directly from{' '}
              <Link to="/profile/security" className="text-[var(--fc-primary)] hover:underline">Security & Privacy</Link>.
            </p>
          </FAQItem>
        </div>

        {/* Contact CTA */}
        <aside className="lg:col-span-1">
          <div className="fc-card p-6 sticky top-6">
            <div className="w-12 h-12 rounded-2xl bg-[var(--fc-primary-soft)] flex items-center justify-center mb-4">
              <EnvelopeIcon className="w-6 h-6 text-[var(--fc-primary-text)]" />
            </div>
            <h2 className="text-lg font-bold fc-heading mb-2">Still need help?</h2>
            <p className="text-sm fc-body mb-5">
              Can&apos;t find what you&apos;re looking for? Send us a message and we&apos;ll get back to you within 24 hours.
            </p>
            <Link
              to="/contact"
              className="fc-btn-primary inline-flex items-center justify-center w-full px-5 py-2.5 text-sm min-h-[44px]"
            >
              Contact Support
            </Link>
          </div>
        </aside>
      </div>
    </main>
  );
};

export default HelpCenter;
