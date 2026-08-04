import React, { useEffect, useState, useMemo } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import {
  ChevronRightIcon,
  ChevronDownIcon,
  MagnifyingGlassIcon,
  EnvelopeIcon,
  DocumentTextIcon,
  UsersIcon,
  BriefcaseIcon,
  ShieldCheckIcon,
  BuildingOffice2Icon,
  PlusCircleIcon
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

// ─── Employer FAQs ───
const employerFAQs = [
  {
    question: 'How do I post a job?',
    answer: (
      <p>
        Go to <Link to="/jobs/post" className="text-[var(--fc-primary)] hover:underline">Post a Job</Link>{' '}
        and choose between <strong>Fill Out Form Manually</strong> (full 3-step wizard) or{' '}
        <strong>Post with a Link</strong> (quick external job URL). Fill in the job details, description,
        and contact info, then publish. You can also save as draft and come back later.
      </p>
    ),
  },
  {
    question: 'How do I review and manage applicants?',
    answer: (
      <p>
        Visit the <Link to="/jobs/applicants" className="text-[var(--fc-primary)] hover:underline">Candidate Pipeline</Link>{' '}
        to see all applicants across your jobs in a Kanban board. You can move candidates between stages
        (New, Under Review, Shortlisted, Interview, Offer, Hired, Rejected, Withdrawn). For a specific job,
        use <strong>Manage Postings</strong> → <strong>View Applications</strong> to see applicant details,
        download resumes, send offers, and bulk-update statuses.
      </p>
    ),
  },
  {
    question: 'How do I move candidates through the pipeline?',
    answer: (
      <p>
        In the <Link to="/jobs/applicants" className="text-[var(--fc-primary)] hover:underline">Candidate Pipeline</Link>,
        use the arrow buttons (← →) on each candidate card to move them between stages. You can also
        open a specific job's applications and use the status dropdown to change individual or bulk statuses.
      </p>
    ),
  },
  {
    question: 'How do I send an offer to a candidate?',
    answer: (
      <p>
        Open the job's application management page, find the candidate, and click <strong>Send Offer</strong>.
        Upload the offer letter PDF and add any notes. The candidate will be notified and can accept or decline
        from their application tracking page.
      </p>
    ),
  },
  {
    question: 'How do I update my company profile?',
    answer: (
      <p>
        Go to <Link to="/company" className="text-[var(--fc-primary)] hover:underline">Company Profile</Link>{' '}
        and click <strong>Edit Profile</strong>. You can update your company name, logo, industry, website,
        location, and description. You can also preview how your profile appears to candidates.
      </p>
    ),
  },
  {
    question: 'How do I add team members to my company?',
    answer: (
      <p>
        Go to <Link to="/company" className="text-[var(--fc-primary)] hover:underline">Company Details</Link>{' '}
        and click <strong>Add Member</strong>. Enter their email and select a role (Admin, Member, or Viewer).
        Team members can collaborate on job postings and applicant management based on their permissions.
      </p>
    ),
  },
  {
    question: 'How do I create a recruitment event or webinar?',
    answer: (
      <p>
        Go to <Link to="/events/hosted" className="text-[var(--fc-primary)] hover:underline">Hosted Events</Link>{' '}
        and click <strong>Create Event</strong>. Fill in the event details (title, date, location, capacity),
        and publish when ready. You can track RSVPs and attendees from the hosted events page.
      </p>
    ),
  },
  {
    question: 'How do I message a candidate?',
    answer: (
      <p>
        Visit <Link to="/messages" className="text-[var(--fc-primary)] hover:underline">Messages</Link>{' '}
        to start a conversation. You can also request a connection from a candidate's profile or application
        page. Once connected, you can send direct messages.
      </p>
    ),
  },
  {
    question: 'I forgot my password.',
    answer: (
      <p>
        Use the <Link to="/forgot-password" className="text-[var(--fc-primary)] hover:underline">Forgot Password</Link>{' '}
        page, or change your password directly from{' '}
        <Link to="/profile/security" className="text-[var(--fc-primary)] hover:underline">Security & Privacy</Link>.
      </p>
    ),
  },
];

// ─── Placement Officer FAQs (original) ───
const placementFAQs = [
  {
    question: 'How do I create a placement drive?',
    answer: (
      <p>
        Go to <Link to="/placement-staff/drives" className="text-[var(--fc-primary)] hover:underline">Drives</Link>{' '}
        and click <strong>New Drive</strong>. Fill in the drive details, link eligible jobs, set the application window, and publish when ready.
      </p>
    ),
  },
  {
    question: 'How do I review and shortlist applicants?',
    answer: (
      <p>
        Open a drive and select the <strong>Applicants</strong> tab. You can filter by status, view resumes, and move candidates through stages like shortlisted, interviewing, and offered.
      </p>
    ),
  },
  {
    question: 'How do I schedule interviews?',
    answer: (
      <p>
        From the Applicants tab, select candidates and update their status to <strong>Interviewing</strong>. You can also add interview notes and feedback as the process continues.
      </p>
    ),
  },
  {
    question: 'How do I manage company and job listings?',
    answer: (
      <p>
        Use the <Link to="/placement-staff/companies" className="text-[var(--fc-primary)] hover:underline">Companies</Link>{' '}
        page to add employers and the <strong>Jobs</strong> page to create roles. Once approved, link them to a drive.
      </p>
    ),
  },
  {
    question: 'Where can I view placement outcomes?',
    answer: (
      <p>
        Visit the <Link to="/placement-staff/outcomes" className="text-[var(--fc-primary)] hover:underline">Reports</Link>{' '}
        section to see drive-level statistics, applicant funnel, and offer conversion summaries.
      </p>
    ),
  },
  {
    question: 'I forgot my password.',
    answer: (
      <p>
        Use the <Link to="/forgot-password" className="text-[var(--fc-primary)] hover:underline">Forgot Password</Link>{' '}
        page, or change your password directly from{' '}
        <Link to="/profile/security" className="text-[var(--fc-primary)] hover:underline">Security & Privacy</Link>.
      </p>
    ),
  },
];

const HelpCenter = () => {
  const [search, setSearch] = useState('');
  const { userRole } = useAuth();
  const isEmployer = userRole === 'employer';

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'auto' });
  }, []);

  // Filter FAQ items by search
  const faqItems = useMemo(() => {
    const items = isEmployer ? employerFAQs : placementFAQs;
    if (!search.trim()) return items;
    const q = search.toLowerCase();
    return items.filter(item =>
      item.question.toLowerCase().includes(q) ||
      (typeof item.answer === 'string' && item.answer.toLowerCase().includes(q))
    );
  }, [search, isEmployer]);

  return (
    <main className="max-w-7xl mx-auto px-4 py-6" role="main">
      <header className="mb-8">
        <p className="text-sm fc-muted mb-2">Support</p>
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">Help Center</h1>
        <p className="text-base fc-body mt-2 max-w-2xl">
          {isEmployer
            ? 'Find answers to common questions about posting jobs, managing applicants, and your company profile.'
            : 'Find answers to common questions about the Placement Officer workspace.'}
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
        {isEmployer ? (
          <>
            <TopicCard
              icon={PlusCircleIcon}
              title="Post a Job"
              description="Create job postings with full details or quick links."
              to="/jobs/post"
            />
            <TopicCard
              icon={UsersIcon}
              title="Manage Applicants"
              description="Track candidates through your hiring pipeline."
              to="/jobs/applicants"
            />
            <TopicCard
              icon={BuildingOffice2Icon}
              title="Company Profile"
              description="Update your company details and hiring team."
              to="/company"
            />
            <TopicCard
              icon={ShieldCheckIcon}
              title="Account Security"
              description="Password, sessions, and security settings."
              to="/profile/security"
            />
          </>
        ) : (
          <>
            <TopicCard
              icon={BriefcaseIcon}
              title="Placement Drives"
              description="Create, publish, and manage campus placement drives."
              to="/placement-staff/drives"
            />
            <TopicCard
              icon={UsersIcon}
              title="Applicants"
              description="Track student applications, interviews, and offers."
              to="/placement-staff/drives"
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
              to="/placement-staff/outcomes"
            />
          </>
        )}
      </div>

      {/* FAQs */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 space-y-4">
          <h2 className="text-xl font-bold fc-heading mb-4">Frequently Asked Questions</h2>
          {faqItems.length === 0 ? (
            <p className="text-sm fc-muted">No articles match your search. Try a different term or contact support.</p>
          ) : (
            faqItems.map((item, idx) => (
              <FAQItem key={idx} question={item.question} defaultOpen={idx === 0}>
                {item.answer}
              </FAQItem>
            ))
          )}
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
