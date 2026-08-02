import React, { useState, useRef, useEffect } from 'react';
import { Link } from 'react-router-dom';
import {
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  ChatBubbleLeftRightIcon,
  UserGroupIcon,
  HeartIcon,
  ChartBarIcon,
  ArrowRightIcon,
  ArrowDownIcon,
  BuildingOfficeIcon,
  CheckIcon,
  ChevronDownIcon,
  ShieldCheckIcon,
  BellIcon,
  MagnifyingGlassIcon,
  DocumentTextIcon,
  RocketLaunchIcon,
  GlobeAltIcon,
  ShareIcon,
  FunnelIcon,
  ClipboardDocumentListIcon,
  EnvelopeIcon,
} from '@heroicons/react/24/outline';
import { COPYRIGHT_HOLDER, PRODUCT_NAME, PRODUCT_TAGLINE } from '../../constants/branding';
import Logo from '../common/Logo';

// ─────────────────────────────────────────────────────────────────────────────
// DATA
// ─────────────────────────────────────────────────────────────────────────────

const HERO_STATS = [
  { value: 'Pilot', label: 'Institutions' },
  { value: 'Integrated', label: 'Modules' },
  { value: '2–4', label: 'Week pilot setup' },
];

const FEATURES = [
  {
    icon: UsersIcon,
    title: 'Alumni Directory',
    description: 'A searchable, privacy-first directory that keeps every batch connected. Advanced filters, public profiles, and admin controls.',
    link: '/directory',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: BriefcaseIcon,
    title: 'Jobs Board',
    description: 'Education-matched job postings, application tracking, and employer dashboards. AI-assisted recommendations available on Enterprise plans. Turn alumni into your strongest hiring network.',
    link: '/jobs',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: AcademicCapIcon,
    title: 'Mentorship',
    description: 'Mentor-mentee matching, request workflows, and structured progress tracking. Connect seniors with the next generation.',
    link: '/mentorship',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: CalendarIcon,
    title: 'Events',
    description: 'Create, RSVP, and manage reunions, webinars, and campus events. Capacity limits, reminders, and feedback built-in.',
    link: '/events',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: UserGroupIcon,
    title: 'Groups & Communities',
    description: 'Interest-based chapters with posts, comments, documents, and moderation. Public or private — you control the gates.',
    link: '/groups',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: ChatBubbleLeftRightIcon,
    title: 'Messaging',
    description: 'Real-time direct messaging with attachment support. Private, secure, and tied to verified profiles.',
    link: '/messages',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: HeartIcon,
    title: 'Contributions',
    description: 'Crowdfunding for scholarships, infrastructure, and causes. Campaigns, recurring contributions, and impact leaderboards.',
    link: '/alumni-giving',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
  {
    icon: ChartBarIcon,
    title: 'Analytics & Admin',
    description: 'Institutional dashboards, approval workflows, CSV import/export, and audit logs. Measure engagement and prove ROI.',
    link: '/register',
    color: 'bg-ocean-700',
    light: 'bg-ocean-50',
  },
];

const MINI_FEATURES = [
  { icon: BellIcon, text: 'Real-time notifications' },
  { icon: ShieldCheckIcon, text: 'Role-based access control' },
  { icon: MagnifyingGlassIcon, text: 'Advanced search & filters' },
  { icon: DocumentTextIcon, text: 'CSV import & export' },
  { icon: GlobeAltIcon, text: 'Mobile-responsive design' },
  { icon: RocketLaunchIcon, text: 'Manual data migration (pilot)' },
];

const AUDIENCE_TABS = [
  {
    id: 'institution',
    label: 'Institutions',
    icon: BuildingOfficeIcon,
    headline: 'Own your alumni network',
    subheadline: 'Stop losing contact after graduation. Centralize data, measure engagement, and drive institutional outcomes.',
    benefits: [
      'Centralized alumni data with privacy controls',
      'NIRF and ranking impact reporting',
      'Giving, events, and mentorship in one place',
      'CSS branding available; custom domain on roadmap',
    ],
    cta: 'Request a Demo',
    ctaTo: '/contact',
  },
  {
    id: 'placement',
    label: 'Placement Officers',
    icon: BriefcaseIcon,
    headline: 'Turn alumni into placements',
    subheadline: 'A dedicated job portal with education-level matching, application tracking, and engagement analytics. Placement outcomes depend on adoption.',
    benefits: [
      'Education-matched job recommendations for students (AI-assisted on Enterprise plans)',
      'Alumni hiring network and referral tracking',
      'Automated application status workflows',
      'Placement reports and analytics',
    ],
    cta: 'See Job Portal',
    ctaTo: '/jobs',
  },
  {
    id: 'alumni',
    label: 'Alumni',
    icon: UsersIcon,
    headline: 'The network that never graduates',
    subheadline: 'Reconnect, mentor, hire, and give back — all in a private, verified community.',
    benefits: [
      'Find jobs matched to your education and experience',
      'Request mentorship or become a mentor',
      'Join groups and connect with batchmates',
      'Contribute to causes that matter to you',
    ],
    cta: 'Join Free',
    ctaTo: '/register',
  },
  {
    id: 'student',
    label: 'Students',
    icon: AcademicCapIcon,
    headline: 'Start your career before you graduate',
    subheadline: 'Access mentors, jobs, and career inspiration from the alumni who walked the same halls.',
    benefits: [
      'Connect with alumni mentors early',
      'See where graduates work and build your path',
      'Apply to jobs matched to your profile',
      'Build your professional network from campus',
    ],
    cta: 'Sign Up',
    ctaTo: '/register',
  },
];

const STEPS = [
  {
    num: '01',
    title: 'Pilot Setup & Migration',
    description: 'We configure your pilot portal, manually migrate existing data, and apply CSS branding. Custom domain and full white-label on roadmap.',
    duration: '2–4 weeks',
  },
  {
    num: '02',
    title: 'Invite & Onboard',
    description: 'Invite alumni, students, and employers. Set privacy rules and launch features.',
    duration: '1 week',
  },
  {
    num: '03',
    title: 'Launch & Grow',
    description: 'Go live with jobs, events, mentorship, and giving. Engagement grows organically.',
    duration: 'Ongoing',
  },
];

const FAQS = [
  {
    q: 'How long does it take to set up?',
    a: 'Pilot setup takes 2–4 weeks, including manual data migration, configuration, and team training. Timeline depends on data quality and institutional requirements.',
  },
  {
    q: 'Is data migration really free?',
    a: 'Manual data migration is included in pilot setup. We migrate alumni data from Excel, CSV, or your existing portal at no extra cost. Complex integrations or automated sync may be priced separately.',
  },
  {
    q: 'Can the platform match our college branding?',
    a: 'Growth and Enterprise plans include CSS branding (logo, colors). Custom domain and email-template white-label are on the roadmap. Starter uses ForgeCircle branding.',
  },
  {
    q: 'Is there a mobile app?',
    a: 'The platform is fully responsive and works on iOS, Android, and web. All core features are available on mobile browsers.',
  },
  {
    q: 'How do you protect alumni data?',
    a: 'We use role-based access control, RLS policies, encrypted storage and transit, daily backups, and approval workflows. Privacy settings are controlled by alumni and admins.',
  },
  {
    q: 'What support is included?',
    a: 'All plans include email support, platform updates, and security patches. Phone support and dedicated account management are available on higher tiers.',
  },
];

const TESTIMONIAL = {
  quote:
    'ForgeCircle gave us a single, structured platform for alumni engagement — from reunions and mentorship to jobs and giving. Our alumni network finally feels alive.',
  author: 'Launch Partner Institution',
  role: 'Multi-disciplinary University',
  results: ['Launch partner: 15,000+ verified alumni', 'Launch partner: 500+ annual placements', 'Active mentorship chapters'],
};

const PLACEMENT_FEATURES = [
  {
    icon: AcademicCapIcon,
    title: 'Placement Drives',
    description: 'Create structured recruitment campaigns by company, academic year, batch, and season.',
  },
  {
    icon: BuildingOfficeIcon,
    title: 'Company CRM',
    description: 'Manage employer relationships, contacts, and hiring history in one place.',
  },
  {
    icon: ClipboardDocumentListIcon,
    title: 'Applicant Pipeline',
    description: 'Track every candidate from applied → shortlisted → interviewed → offered → hired.',
  },
  {
    icon: FunnelIcon,
    title: 'Eligibility Rules',
    description: 'Auto-screen applicants by CGPA, backlog status, department, and batch.',
  },
  {
    icon: CalendarIcon,
    title: 'Interview Scheduling',
    description: 'Schedule interview rounds, record feedback, and manage panels efficiently.',
  },
  {
    icon: EnvelopeIcon,
    title: 'Digital Offer Letters',
    description: 'Send offers with CTC, role, and joining date. Students accept or decline in-app.',
  },
  {
    icon: ChartBarIcon,
    title: 'Placement Reports',
    description: 'Analyze outcomes by department, batch, company, offers, and unplaced students.',
  },
  {
    icon: ShareIcon,
    title: 'Alumni Referrals',
    description: 'Track which alumni referred jobs and measure referral-to-hire conversion.',
  },
];

const PIPELINE_STAGES = ['Applied', 'In Review', 'Shortlisted', 'Interviewed', 'Offered', 'Hired'];

// ─────────────────────────────────────────────────────────────────────────────
// COMPONENTS
// ─────────────────────────────────────────────────────────────────────────────

const SkipLink = () => (
  <a
    href="#main-content"
    className="sr-only focus:not-sr-only focus:absolute focus:top-4 focus:left-4 focus:z-[var(--fc-layer-skip-link)] focus:px-4 focus:py-2 focus:bg-ocean-600 focus:text-white focus:rounded-lg focus:shadow-lg focus:ring-2 focus:ring-ocean-500 focus:ring-offset-2"
  >
    Skip to main content
  </a>
);

const SectionHeading = ({ label, title, description, align = 'center' }) => {
  const alignClass = align === 'left' ? 'text-left' : 'text-center';
  return (
    <div className={`max-w-3xl ${align === 'center' ? 'mx-auto' : ''} mb-12 md:mb-16 ${alignClass}`}>
      {label && (
        <span className="inline-block px-3 py-1 text-sm font-semibold tracking-wide text-ocean-700 bg-ocean-50 rounded-full mb-4">
          {label}
        </span>
      )}
      <h2 className="text-3xl md:text-4xl lg:text-5xl font-bold text-gray-900 tracking-tight text-balance">
        {title}
      </h2>
      {description && (
        <p className="mt-4 text-lg md:text-xl text-gray-600 leading-relaxed text-balance">
          {description}
        </p>
      )}
    </div>
  );
};

const FAQItem = ({ item, isOpen, onToggle }) => (
  <div className="border-b border-gray-200 last:border-b-0">
    <button
      type="button"
      onClick={onToggle}
      className="w-full flex items-center justify-between py-5 text-left focus-ring rounded-lg"
      aria-expanded={isOpen}
    >
      <span className="text-lg font-semibold text-gray-900 pr-4">{item.q}</span>
      <ChevronDownIcon
        className={`w-5 h-5 text-gray-500 shrink-0 transition-transform duration-200 ${isOpen ? 'rotate-180' : ''}`}
      />
    </button>
    <div
      className={`overflow-hidden transition-all duration-200 ${isOpen ? 'max-h-96 pb-5' : 'max-h-0'}`}
    >
      <p className="text-gray-600 leading-relaxed">{item.a}</p>
    </div>
  </div>
);

const LandingPage = () => {
  const [activeTab, setActiveTab] = useState('institution');
  const [openFaq, setOpenFaq] = useState(0);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const ctaRef = useRef(null);

  useEffect(() => {
    if (openFaq === null) return;
  }, [openFaq]);

  const scrollToFeatures = () => {
    const el = document.getElementById('features');
    if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  const activeAudience = AUDIENCE_TABS.find((t) => t.id === activeTab);

  return (
    <div className="fc-landing min-h-screen bg-white">
      <SkipLink />

      {/* ─── Navigation ─── */}
      <header className="sticky top-0 z-40 bg-white/80 backdrop-blur-md border-b border-gray-100">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-16">
            <Link to="/" className="flex items-center gap-2 no-tap-target">
              <Logo className="h-8 w-8" alt={`${PRODUCT_NAME} logo`} />
              <span className="text-lg font-bold text-gray-900">{PRODUCT_NAME}</span>
            </Link>

            <nav className="hidden md:flex items-center gap-8">
              <a
                href="#features"
                onClick={(e) => {
                  e.preventDefault();
                  scrollToFeatures();
                }}
                className="text-sm font-medium text-gray-600 hover:text-gray-900 no-tap-target"
              >
                Features
              </a>
              <a
                href="#placement"
                onClick={(e) => {
                  e.preventDefault();
                  document.getElementById('placement')?.scrollIntoView({ behavior: 'smooth' });
                }}
                className="text-sm font-medium text-gray-600 hover:text-gray-900 no-tap-target"
              >
                Placements
              </a>
              <a
                href="#how-it-works"
                onClick={(e) => {
                  e.preventDefault();
                  document.getElementById('how-it-works')?.scrollIntoView({ behavior: 'smooth' });
                }}
                className="text-sm font-medium text-gray-600 hover:text-gray-900 no-tap-target"
              >
                How it works
              </a>
              <a
                href="#faq"
                onClick={(e) => {
                  e.preventDefault();
                  document.getElementById('faq')?.scrollIntoView({ behavior: 'smooth' });
                }}
                className="text-sm font-medium text-gray-600 hover:text-gray-900 no-tap-target"
              >
                FAQ
              </a>
              <Link
                to="/contact"
                className="text-sm font-medium text-gray-600 hover:text-gray-900 no-tap-target"
              >
                Contact
              </Link>
            </nav>

            <div className="hidden md:flex items-center gap-3">
              <Link
                to="/login"
                className="text-sm font-medium text-gray-700 hover:text-gray-900 px-3 py-2 no-tap-target"
              >
                Log in
              </Link>
              <Link
                to="/register"
                className="inline-flex items-center justify-center px-4 py-2 text-sm font-semibold text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 focus-ring transition-colors"
              >
                Join free
              </Link>
            </div>

            <button
              type="button"
              className="md:hidden p-2 text-gray-600 rounded-lg hover:bg-gray-100"
              onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
              aria-label={mobileMenuOpen ? 'Close menu' : 'Open menu'}
            >
              {mobileMenuOpen ? (
                <ArrowDownIcon className="w-6 h-6 rotate-180" />
              ) : (
                <ArrowDownIcon className="w-6 h-6" />
              )}
            </button>
          </div>
        </div>

        {/* Mobile menu */}
        {mobileMenuOpen && (
          <div className="md:hidden border-t border-gray-100 bg-white px-4 py-4 space-y-3">
            <a
              href="#features"
              onClick={(e) => {
                e.preventDefault();
                scrollToFeatures();
                setMobileMenuOpen(false);
              }}
              className="block text-base font-medium text-gray-700 py-2"
            >
              Features
            </a>
            <a
              href="#placement"
              onClick={(e) => {
                e.preventDefault();
                document.getElementById('placement')?.scrollIntoView({ behavior: 'smooth' });
                setMobileMenuOpen(false);
              }}
              className="block text-base font-medium text-gray-700 py-2"
            >
              Placements
            </a>
            <a
              href="#how-it-works"
              onClick={(e) => {
                e.preventDefault();
                document.getElementById('how-it-works')?.scrollIntoView({ behavior: 'smooth' });
                setMobileMenuOpen(false);
              }}
              className="block text-base font-medium text-gray-700 py-2"
            >
              How it works
            </a>
            <a
              href="#faq"
              onClick={(e) => {
                e.preventDefault();
                document.getElementById('faq')?.scrollIntoView({ behavior: 'smooth' });
                setMobileMenuOpen(false);
              }}
              className="block text-base font-medium text-gray-700 py-2"
            >
              FAQ
            </a>
            <Link
              to="/contact"
              onClick={() => setMobileMenuOpen(false)}
              className="block text-base font-medium text-gray-700 py-2"
            >
              Contact
            </Link>
            <div className="pt-3 border-t border-gray-100 flex flex-col gap-3">
              <Link
                to="/login"
                onClick={() => setMobileMenuOpen(false)}
                className="block text-center text-base font-medium text-gray-700 py-2"
              >
                Log in
              </Link>
              <Link
                to="/register"
                onClick={() => setMobileMenuOpen(false)}
                className="block text-center text-base font-semibold text-white bg-ocean-600 rounded-lg py-2"
              >
                Join free
              </Link>
            </div>
          </div>
        )}
      </header>

      <main id="main-content">
        {/* ─── Hero ─── */}
        <section className="relative overflow-hidden bg-ocean-50 pt-16 pb-24 lg:pt-24 lg:pb-32">
          <div className="absolute inset-0 pointer-events-none">
            <div className="absolute top-0 right-0 -translate-y-1/4 translate-x-1/4 w-[600px] h-[600px] bg-ocean-200/30 rounded-full blur-3xl" />
            <div className="absolute bottom-0 left-0 translate-y-1/4 -translate-x-1/4 w-[500px] h-[500px] bg-ocean-200/30 rounded-full blur-3xl" />
          </div>

          <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid lg:grid-cols-2 gap-12 lg:gap-16 items-center">
              <div className="text-center lg:text-left">
                <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white border border-ocean-100 shadow-sm text-ocean-700 text-sm font-medium mb-6">
                  <RocketLaunchIcon className="w-4 h-4" />
                  <span>Free pilot setup & manual data migration</span>
                </div>
                <h1 className="text-4xl md:text-5xl lg:text-6xl font-bold text-gray-900 tracking-tight text-balance leading-[1.1]">
                  The network that{' '}
                  <span className="text-ocean-600">never graduates</span>.
                </h1>
                <p className="mt-6 text-lg md:text-xl text-gray-600 leading-relaxed text-balance max-w-2xl mx-auto lg:mx-0">
                  {PRODUCT_TAGLINE} {PRODUCT_NAME} connects students, alumni, and institutions with
                  jobs, mentorship, events, groups, and giving — all in one verified community.
                </p>

                <div className="mt-8 flex flex-col sm:flex-row items-center justify-center lg:justify-start gap-4">
                  <Link
                    to="/register"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-ocean-600 rounded-xl hover:bg-ocean-700 shadow-lg shadow-ocean-600/20 focus-ring transition-all"
                  >
                    Join free
                    <ArrowRightIcon className="w-5 h-5" />
                  </Link>
                  <Link
                    to="/explore"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-gradient-to-r from-purple-600 to-blue-600 rounded-xl hover:from-purple-700 hover:to-blue-700 shadow-lg shadow-purple-600/20 focus-ring transition-all"
                  >
                    Explore ForgeCircle
                    <span className="text-xs bg-white/20 rounded-full px-2 py-0.5">15 min</span>
                  </Link>
                  <Link
                    to="/contact"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-gray-700 bg-white border border-gray-200 rounded-xl hover:bg-gray-50 hover:border-gray-300 focus-ring transition-all"
                  >
                    Request demo
                  </Link>
                </div>

                <div className="mt-10 grid grid-cols-3 gap-4 sm:gap-6 max-w-md mx-auto lg:mx-0">
                  {HERO_STATS.map((stat) => (
                    <div key={stat.label} className="text-center lg:text-left">
                      <div className="text-2xl md:text-3xl font-bold text-gray-900">{stat.value}</div>
                      <div className="text-sm text-gray-700 mt-1">{stat.label}</div>
                    </div>
                  ))}
                </div>
              </div>

              {/* Hero visual: abstract product card stack */}
              <div className="relative hidden lg:block">
                <div className="relative z-10 bg-white rounded-2xl shadow-2xl shadow-gray-900/10 border border-gray-100 p-6 overflow-hidden">
                  <div className="flex items-center gap-3 mb-6">
                    <div className="w-10 h-10 rounded-lg bg-ocean-100 flex items-center justify-center">
                      <UsersIcon className="w-6 h-6 text-ocean-600" />
                    </div>
                    <div>
                      <div className="text-sm font-semibold text-gray-900">Alumni Network</div>
                      <div className="text-xs text-gray-700">3 new connections this week</div>
                    </div>
                  </div>
                  <div className="space-y-4">
                    {[1, 2, 3].map((i) => (
                      <div
                        key={i}
                        className="flex items-center gap-4 p-3 rounded-xl bg-gray-50 border border-gray-100"
                      >
                        <div className="w-10 h-10 rounded-full bg-gradient-to-br from-ocean-300 to-ocean-500" />
                        <div className="flex-1">
                          <div className="h-3 w-24 bg-gray-300 rounded" />
                          <div className="h-2 w-36 bg-gray-200 rounded mt-2" />
                        </div>
                        <div className="px-2 py-1 text-xs font-medium text-ocean-700 bg-ocean-100 rounded-full">
                          Connected
                        </div>
                      </div>
                    ))}
                  </div>
                  <div className="mt-6 p-4 rounded-xl bg-ocean-50 border border-ocean-100">
                    <div className="flex items-center gap-3">
                      <div className="w-8 h-8 rounded-full bg-ocean-600 flex items-center justify-center">
                        <BriefcaseIcon className="w-4 h-4 text-white" />
                      </div>
                      <div className="text-sm font-medium text-ocean-900">
                        12 jobs match your profile
                      </div>
                    </div>
                  </div>
                </div>

                {/* Decorative cards behind */}
                <div className="absolute -top-6 -right-6 w-64 h-64 bg-ocean-100 rounded-2xl -z-10 rotate-6" />
                <div className="absolute -bottom-6 -left-6 w-64 h-64 bg-ocean-200/60 rounded-2xl -z-10 -rotate-6" />
              </div>
            </div>
          </div>

          <div className="absolute bottom-6 left-1/2 -translate-x-1/2 hidden lg:flex flex-col items-center text-gray-600">
            <button
              onClick={scrollToFeatures}
              className="p-2 rounded-full hover:bg-gray-100 focus-ring"
              aria-label="Scroll to features"
            >
              <ArrowDownIcon className="w-5 h-5 animate-bounce" />
            </button>
          </div>
        </section>

        {/* ─── Mini feature bar ─── */}
        <section className="border-y border-gray-100 bg-white">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-6">
              {MINI_FEATURES.map((f) => (
                <div key={f.text} className="flex items-center gap-3">
                  <div className="w-8 h-8 rounded-full bg-gray-100 flex items-center justify-center shrink-0">
                    <f.icon className="w-4 h-4 text-gray-600" />
                  </div>
                  <span className="text-sm font-medium text-gray-700">{f.text}</span>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Features ─── */}
        <section id="features" className="py-20 lg:py-28 bg-white">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading
              label="Platform"
              title="Everything your alumni community needs"
              description="One platform for directory, jobs, mentorship, events, groups, messaging, giving, and analytics — with privacy and controls built in."
            />

            <div className="grid md:grid-cols-2 lg:grid-cols-4 gap-6">
              {FEATURES.map((feature) => (
                <Link
                  key={feature.title}
                  to={feature.link}
                  className="group relative flex flex-col p-6 rounded-2xl border border-gray-100 bg-white hover:shadow-xl hover:border-gray-200 transition-all duration-300 focus-ring"
                >
                  <div
                    className={`w-12 h-12 rounded-xl ${feature.light} flex items-center justify-center mb-4 group-hover:scale-110 transition-transform duration-300`}
                  >
                    <feature.icon className={`w-6 h-6 ${feature.color.replace('bg-', 'text-')}`} />
                  </div>
                  <h3 className="text-lg font-bold text-gray-900 mb-2">{feature.title}</h3>
                  <p className="text-sm text-gray-600 leading-relaxed flex-1">{feature.description}</p>
                  <div className="mt-4 inline-flex items-center text-sm font-semibold text-ocean-600 group-hover:text-ocean-700">
                    Explore
                    <ArrowRightIcon className="w-4 h-4 ml-1 group-hover:translate-x-1 transition-transform" />
                  </div>
                </Link>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Placement Portal ─── */}
        <section id="placement" className="py-20 lg:py-28 bg-ocean-50 text-gray-900 border-y border-gray-100">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid lg:grid-cols-2 gap-12 lg:gap-16 items-start mb-16">
              <div>
                <span className="inline-block px-3 py-1 text-sm font-semibold tracking-wide text-ocean-700 bg-ocean-100 rounded-full mb-4">
                  Placement Portal
                </span>
                <h2 className="text-3xl md:text-4xl lg:text-5xl font-bold tracking-tight text-balance mb-6">
                  End-to-end campus placement management
                </h2>
                <p className="text-lg text-gray-600 leading-relaxed text-balance mb-8">
                  Go beyond a job board. Run placement drives, manage company relationships, track
                  applicants through every stage, and generate reports that prove placement outcomes.
                </p>
                <div className="flex flex-col sm:flex-row gap-4">
                  <Link
                    to="/jobs"
                    className="inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-white bg-ocean-700 rounded-xl hover:bg-ocean-800 focus-ring transition-colors"
                  >
                    Explore job portal
                    <ArrowRightIcon className="w-5 h-5" />
                  </Link>
                  <Link
                    to="/contact"
                    className="inline-flex items-center justify-center gap-2 px-6 py-3.5 text-base font-semibold text-gray-700 border border-gray-300 rounded-xl hover:bg-white focus-ring transition-colors"
                  >
                    Talk to placement sales
                  </Link>
                </div>
              </div>

              {/* Pipeline visual */}
              <div className="p-6 md:p-8 rounded-2xl bg-white border border-gray-200 shadow-sm">
                <h3 className="text-lg font-semibold text-gray-900 mb-6">Student journey</h3>
                <div className="relative">
                  <div className="absolute top-5 left-0 right-0 h-0.5 bg-gray-200 hidden md:block" />
                  <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-4">
                    {PIPELINE_STAGES.map((stage, index) => (
                      <div key={stage} className="relative z-10 flex flex-col items-center text-center">
                        <div className="w-10 h-10 rounded-full bg-ocean-700 text-white flex items-center justify-center text-sm font-bold mb-2">
                          {index + 1}
                        </div>
                        <span className="text-xs font-medium text-gray-600">{stage}</span>
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            </div>

            <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-6">
              {PLACEMENT_FEATURES.map((feature) => (
                <div
                  key={feature.title}
                  className="p-6 rounded-2xl bg-white border border-gray-200 hover:border-gray-300 hover:shadow-sm transition-all"
                >
                  <div className="w-10 h-10 rounded-lg bg-ocean-100 flex items-center justify-center mb-4">
                    <feature.icon className="w-5 h-5 text-ocean-700" />
                  </div>
                  <h3 className="text-lg font-semibold text-gray-900 mb-2">{feature.title}</h3>
                  <p className="text-sm text-gray-600 leading-relaxed">{feature.description}</p>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Audience tabs ─── */}
        <section className="py-20 lg:py-28 bg-gray-50/50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading
              label="Built for every stakeholder"
              title={`Who is ${PRODUCT_NAME} for?`}
              description="Whether you run an institution, manage placements, or are an alum or student — there is a place for you here."
            />

            <div className="flex flex-wrap justify-center gap-2 mb-12">
              {AUDIENCE_TABS.map((tab) => {
                const active = tab.id === activeTab;
                return (
                  <button
                    key={tab.id}
                    onClick={() => setActiveTab(tab.id)}
                    className={`inline-flex items-center gap-2 px-4 py-2.5 rounded-full text-sm font-semibold transition-all focus-ring ${
                      active
                        ? 'bg-ocean-600 text-white shadow-md'
                        : 'bg-white text-gray-700 border border-gray-200 hover:border-gray-300'
                    }`}
                    aria-pressed={active}
                  >
                    <tab.icon className="w-4 h-4" />
                    {tab.label}
                  </button>
                );
              })}
            </div>

            {activeAudience && (
              <div className="bg-white rounded-3xl border border-gray-100 shadow-xl shadow-gray-900/5 p-8 md:p-12 lg:p-16">
                <div className="grid lg:grid-cols-2 gap-12 items-center">
                  <div>
                    <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-gray-100 text-gray-700 text-sm font-medium mb-4">
                      <activeAudience.icon className="w-4 h-4" />
                      {activeAudience.label}
                    </div>
                    <h3 className="text-2xl md:text-3xl lg:text-4xl font-bold text-gray-900 text-balance mb-4">
                      {activeAudience.headline}
                    </h3>
                    <p className="text-lg text-gray-600 leading-relaxed mb-8">
                      {activeAudience.subheadline}
                    </p>
                    <ul className="space-y-4 mb-8">
                      {activeAudience.benefits.map((benefit) => (
                        <li key={benefit} className="flex items-start gap-3">
                          <div className="w-5 h-5 rounded-full bg-emerald-100 flex items-center justify-center shrink-0 mt-0.5">
                            <CheckIcon className="w-3 h-3 text-emerald-600" />
                          </div>
                          <span className="text-gray-700">{benefit}</span>
                        </li>
                      ))}
                    </ul>
                    <Link
                      to={activeAudience.ctaTo}
                      className="inline-flex items-center gap-2 px-6 py-3 text-base font-semibold text-white bg-ocean-600 rounded-xl hover:bg-ocean-700 focus-ring transition-colors"
                    >
                      {activeAudience.cta}
                      <ArrowRightIcon className="w-5 h-5" />
                    </Link>
                  </div>
                  <div className="relative hidden lg:block">
                    <div className="aspect-square rounded-2xl bg-ocean-100 border border-ocean-200 flex items-center justify-center">
                      <activeAudience.icon className="w-32 h-32 text-ocean-600/40" />
                    </div>
                  </div>
                </div>
              </div>
            )}
          </div>
        </section>

        {/* ─── How it works ─── */}
        <section id="how-it-works" className="py-20 lg:py-28 bg-white">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading
              label="Implementation"
              title="From data to live community in weeks"
              description="We handle the heavy lifting so you can focus on engagement."
            />

            <div className="grid md:grid-cols-3 gap-8 relative">
              {STEPS.map((step, index) => (
                <div key={step.num} className="relative">
                  {index < STEPS.length - 1 && (
                    <div className="hidden md:block absolute top-12 left-1/2 w-full h-0.5 bg-gray-100" />
                  )}
                  <div className="relative z-10 p-8 rounded-2xl bg-gray-50 border border-gray-100 h-full">
                    <div className="flex items-center justify-between mb-6">
                      <span className="text-4xl font-bold text-gray-500">{step.num}</span>
                      <span className="px-3 py-1 text-xs font-semibold text-gray-600 bg-white rounded-full border border-gray-200">
                        {step.duration}
                      </span>
                    </div>
                    <h3 className="text-xl font-bold text-gray-900 mb-3">{step.title}</h3>
                    <p className="text-gray-600 leading-relaxed">{step.description}</p>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ─── Testimonial ─── */}
        <section className="py-20 lg:py-28 bg-ocean-900 text-white">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid lg:grid-cols-2 gap-12 items-center">
              <div>
                <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-ocean-800 text-ocean-200 text-sm font-medium mb-6">
                  <BuildingOfficeIcon className="w-4 h-4" />
                  Customer story
                </div>
                <blockquote className="text-2xl md:text-3xl lg:text-4xl font-medium leading-relaxed text-balance mb-8">
                  “{TESTIMONIAL.quote}”
                </blockquote>
                <div className="flex items-center gap-4">
                  <div className="w-12 h-12 rounded-full bg-ocean-700 flex items-center justify-center text-lg font-bold">
                    {TESTIMONIAL.author[0]}
                  </div>
                  <div>
                    <div className="font-semibold text-white">{TESTIMONIAL.author}</div>
                    <div className="text-ocean-300 text-sm">{TESTIMONIAL.role}</div>
                  </div>
                </div>
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                {TESTIMONIAL.results.map((result) => (
                  <div
                    key={result}
                    className="p-6 rounded-2xl bg-ocean-800/50 border border-ocean-700 text-center"
                  >
                    <CheckIcon className="w-6 h-6 text-ocean-300 mx-auto mb-3" />
                    <div className="text-sm font-medium text-ocean-100">{result}</div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </section>

        {/* ─── FAQ ─── */}
        <section id="faq" className="py-20 lg:py-28 bg-white">
          <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading
              label="FAQ"
              title="Questions? Answered."
              description={`Everything you need to know about getting started with ${PRODUCT_NAME}.`}
            />
            <div className="bg-white rounded-2xl border border-gray-100 shadow-sm px-6 md:px-8">
              {FAQS.map((item, index) => (
                <FAQItem
                  key={item.q}
                  item={item}
                  isOpen={openFaq === index}
                  onToggle={() => setOpenFaq(openFaq === index ? null : index)}
                />
              ))}
            </div>
          </div>
        </section>

        {/* ─── Final CTA ─── */}
        <section ref={ctaRef} className="py-20 lg:py-28 bg-gray-50">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="relative overflow-hidden rounded-3xl bg-ocean-600 text-white p-10 md:p-16 text-center shadow-2xl shadow-ocean-900/20">
              <div className="absolute inset-0 pointer-events-none">
                <div className="absolute top-0 left-0 w-64 h-64 bg-white/10 rounded-full blur-3xl -translate-x-1/2 -translate-y-1/2" />
                <div className="absolute bottom-0 right-0 w-64 h-64 bg-ocean-400/20 rounded-full blur-3xl translate-x-1/2 translate-y-1/2" />
              </div>
              <div className="relative z-10">
                <h2 className="text-3xl md:text-4xl lg:text-5xl font-bold text-balance mb-4">
                  Ready to bring your alumni network back together?
                </h2>
                <p className="text-lg md:text-xl text-ocean-100 mb-10 max-w-2xl mx-auto">
                  Start free or request a personalized demo for your institution.
                </p>
                <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
                  <Link
                    to="/register"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-8 py-4 text-base font-semibold text-ocean-700 bg-white rounded-xl hover:bg-ocean-50 focus-ring transition-colors"
                  >
                    Join free
                    <ArrowRightIcon className="w-5 h-5" />
                  </Link>
                  <Link
                    to="/contact"
                    className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-8 py-4 text-base font-semibold text-white border-2 border-white/40 rounded-xl hover:bg-white/10 focus-ring transition-colors"
                  >
                    Request demo
                  </Link>
                </div>
              </div>
            </div>
          </div>
        </section>
      </main>

      {/* ─── Footer ─── */}
      <footer className="bg-white border-t border-gray-100 py-12">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex flex-col md:flex-row items-center justify-between gap-6">
            <div className="flex items-center gap-2">
              <Logo className="h-8 w-8" alt={`${PRODUCT_NAME} logo`} />
              <span className="text-lg font-bold text-gray-900">{PRODUCT_NAME}</span>
            </div>
            <div className="flex flex-wrap items-center justify-center gap-6 text-sm text-gray-600">
              <Link to="/about" className="hover:text-gray-900 no-tap-target">
                About
              </Link>
              <Link to="/contact" className="hover:text-gray-900 no-tap-target">
                Contact
              </Link>
              <Link to="/privacy-policy" className="hover:text-gray-900 no-tap-target">
                Privacy
              </Link>
              <Link to="/terms-of-service" className="hover:text-gray-900 no-tap-target">
                Terms
              </Link>
            </div>
            <div className="text-sm text-gray-700">
              © {new Date().getFullYear()} {COPYRIGHT_HOLDER}. All rights reserved.
            </div>
          </div>
        </div>
      </footer>
    </div>
  );
};

export default LandingPage;
