import React, { useState, useRef, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { COPYRIGHT_HOLDER, PRODUCT_TAGLINE } from '../../constants/branding';
import usePublicJobs from '../../hooks/usePublicJobs';
import usePublicEvents from '../../hooks/usePublicEvents';
import {
  UsersIcon, CalendarIcon, BriefcaseIcon, AcademicCapIcon,
  ArrowRightIcon, ChatBubbleLeftRightIcon, Bars3Icon, XMarkIcon,
  MapPinIcon, ClockIcon, HeartIcon, ChartBarIcon, BuildingOfficeIcon,
  CheckIcon, ChevronDownIcon, RocketLaunchIcon,
} from '@heroicons/react/24/outline';

// ─── DATA ────────────────────────────────────────────────────────────────────

const FEATURES = [
  { icon: UsersIcon, title: 'Alumni Directory', description: 'Centralized database with advanced search and privacy controls.', bg: 'bg-blue-50', color: 'text-blue-600', to: '/directory' },
  { icon: BriefcaseIcon, title: 'Jobs Board', description: 'Job posting with education-level matching and application tracking.', bg: 'bg-green-50', color: 'text-green-600', to: '/jobs' },
  { icon: AcademicCapIcon, title: 'Mentorship', description: 'Mentor-mentee matching with structured tracking and progress monitoring.', bg: 'bg-purple-50', color: 'text-purple-600', to: '/mentorship' },
  { icon: CalendarIcon, title: 'Events', description: 'Event creation, RSVP, attendance tracking, and feedback collection.', bg: 'bg-orange-50', color: 'text-orange-600', to: '/events' },
  { icon: ChatBubbleLeftRightIcon, title: 'Groups', description: 'Interest-based communities with moderation and communication.', bg: 'bg-red-50', color: 'text-red-600', to: '/register' },
  { icon: ChatBubbleLeftRightIcon, title: 'Messaging', description: 'Real-time messaging between alumni and within groups.', bg: 'bg-sky-50', color: 'text-sky-600', to: '/register' },
  { icon: HeartIcon, title: 'Alumni Giving', description: 'Community contribution system for institutional support.', bg: 'bg-pink-50', color: 'text-pink-600', to: '/register' },
  { icon: ChartBarIcon, title: 'Analytics', description: 'Real-time institutional analytics and engagement reporting.', bg: 'bg-gray-50', color: 'text-gray-600', to: '/register' },
];

const WHO_TABS = [
  {
    id: 'institution', label: 'Institutions', icon: BuildingOfficeIcon,
    headline: 'For College Leadership',
    pain: 'Most colleges lose 80% alumni contact within 2 years.',
    benefits: ['Centralize alumni data — goodbye Excel spreadsheets', 'Measure alumni impact on NIRF/rankings', 'Enable institutional giving (scholarships, infrastructure)', '2–4 week pilot setup; CSS branding available, custom domain on roadmap'],
    cta: 'Request Demo', ctaTo: '/contact',
  },
  {
    id: 'placement', label: 'Placement Officers', icon: BriefcaseIcon,
    headline: 'For Career Services',
    pain: 'Pilot partners report improved placement coordination with ForgeCircle.',
    benefits: ['Job board with education-matched recommendations', 'Alumni hiring network — who\'s hiring where', 'Automated placement tracking and reporting', 'Measurable engagement metrics (outcomes depend on adoption)'],
    cta: 'Request Case Study', ctaTo: '/contact',
  },
  {
    id: 'alumni', label: 'Alumni', icon: UsersIcon,
    headline: 'For Alumni Like You',
    pain: 'Free to join. No credit card required.',
    benefits: ['Find jobs matched to your education', 'Get mentorship from experienced alumni', 'Reconnect with batchmates and friends', 'Give back to your college (optional)'],
    cta: 'Join Free', ctaTo: '/register',
  },
  {
    id: 'student', label: 'Students', icon: AcademicCapIcon,
    headline: 'For Current Students',
    pain: 'Your college community. Always there.',
    benefits: ['Access alumni mentors before you graduate', 'See where graduates work — career inspiration', 'Get ahead on job search', 'Build your network early'],
    cta: 'Sign Up', ctaTo: '/register',
  },
];

const STEPS = [
  { num: '01', title: 'Signup & Setup', desc: 'Complete setup in 2–4 weeks. We handle data migration, configuration, and team training.', badge: '2–4 weeks', icon: RocketLaunchIcon },
  { num: '02', title: 'Invite & Configure', desc: 'Invite alumni to join. Customise branding. Set privacy settings. Configure features for your college.', badge: '1 week', icon: UsersIcon },
  { num: '03', title: 'Launch & Grow', desc: 'Go live. Alumni discover each other. Jobs, mentorship, and engagement grow organically.', badge: 'Ongoing', icon: ChartBarIcon },
];


const USE_CASES = [
  {
    college: 'Launch Partner Institution', type: 'Multi-disciplinary University',
    challenge: 'A structured approach to alumni engagement was needed beyond fragmented messaging groups and spreadsheets — spanning diverse career ecosystems from maritime and engineering to management and technology.',
    results: ['Launch partner: 15,000+ verified alumni profiles across multiple countries', 'Launch partner: 500+ job placements annually through the alumni network', 'Active mentorship connecting seniors with juniors', 'Unified platform for events, jobs, groups, and institutional engagement'],
  },
];

const FAQS = [
  { cat: 'Getting Started', q: 'How long does implementation take?', a: '2–4 weeks for standard setup. We handle data migration, configuration, and team training. Enterprise setups may take 4–6 weeks.' },
  { cat: 'Getting Started', q: 'Do you provide data migration from our current system?', a: 'Yes, completely free. We migrate from Excel, CSV, old portals, or any system. You provide the data — we ensure clean migration.' },
  { cat: 'Getting Started', q: 'What is the onboarding process like?', a: 'Sales call → Contract + setup → Configuration → Migration → Training → Go-live. Each step guided by our team.' },
  { cat: 'Getting Started', q: 'Can I start small and upgrade later?', a: 'Absolutely. Start with core features and expand as your engagement grows. We\'ll create a custom upgrade path based on your institution\'s evolving needs.' },
  { cat: 'Features', q: 'Can I customise the platform to my college\'s branding?', a: 'Yes, on Growth and Enterprise plans — custom domain, logo, colors, email templates. Starter uses ForgeCircle branding.' },
  { cat: 'Features', q: 'Can alumni access the platform on mobile?', a: 'Yes, fully responsive. Works on iOS, Android, and web. All features available on mobile.' },
  { cat: 'Features', q: 'What happens if an alumnus wants to delete their profile?', a: 'Alumni can deactivate anytime. Full deletion available on request. Data retained for institutional records (anonymised in public views).' },
  { cat: 'Data & Security', q: 'Where is our data stored? Is it secure?', a: 'Data is hosted on Supabase cloud infrastructure. We follow standard security practices including encryption at rest and in transit, automated daily backups, and access controls. SOC 2 and other compliance specifics are available upon request once verified.' },
  { cat: 'Data & Security', q: 'Is ForgeCircle GDPR compliant?', a: 'We are not yet GDPR compliant. We are building GDPR technical readiness and the privacy policy is under legal review. Until legal approval is complete, do not use the platform for regulated personal data. Alumni can request data export, deletion, or correction through the Profile Security page.' },
  { cat: 'Data & Security', q: 'Do you comply with India\'s DPDP Act?', a: 'We are not yet DPDP compliant. We are working toward DPDP readiness and have built technical scaffolding for consent management, data minimisation, retention policies, and deletion requests. Final legal review and policy approval are pending.' },
  { cat: 'Pricing', q: 'What is included in the setup fee?', a: 'Setup is FREE — not a separate cost. Includes data migration, configuration, branding, team training, and go-live support.' },
  { cat: 'Pricing', q: 'What does ongoing support include?', a: 'All plans include platform updates, security patches, and email support. Custom support packages available based on your institution\'s requirements. Contact us for detailed support options.' },
  { cat: 'Pricing', q: 'Do you offer a pilot program?', a: 'Yes — we offer a free 14-day pilot with full platform access, no credit card required. This lets you test the platform with your team before making any commitment.' },
  { cat: 'Support', q: 'What support do you provide?', a: 'All institutions receive email support with guaranteed response times. Phone support and dedicated account management available based on your plan. We also provide comprehensive documentation and training resources.' },
  { cat: 'Support', q: 'Can we request custom features?', a: 'Yes, especially on Growth and Enterprise plans. Custom features are priced separately and added to the roadmap.' },
  { cat: 'Support', q: 'What is your uptime SLA?', a: 'Standard: 99.5% uptime. Enterprise: 99.9% uptime with SLA credits if we miss targets.' },
];

const PRICING_FEATURES = [
  ['Alumni Directory', true, true, true],
  ['Jobs Board', true, true, true],
  ['Mentorship Program', true, true, true],
  ['Events Management', true, true, true],
  ['Groups & Communities', true, true, true],
  ['Messaging', true, true, true],
  ['Alumni Giving', true, true, true],
  ['Analytics', 'Basic', 'Advanced', 'Custom'],
  ['White-Label', false, true, true],
  ['Custom Domain', false, true, true],
  ['Dedicated Account Manager', false, false, true],
  ['On-Premise Option', false, false, true],
];

const BLOG_POSTS = [
  { title: 'How to Rebuild Your Alumni Network in 90 Days', cat: 'Guide', mins: 8, excerpt: 'Your alumni are scattered. Excel sheets don\'t cut it. Here\'s the strategic playbook to centralise, engage, and activate your alumni community.' },
  { title: '5 Ways Mentorship Improves Placement Rates', cat: 'Case Study', mins: 6, excerpt: 'Structured mentorship increased placements by 67% for our launch partner. Here\'s how — and how your institution can replicate it.' },
  { title: 'Alumni Giving: The Complete Playbook', cat: 'Strategy', mins: 12, excerpt: 'How to convert alumni from passive observers to active contributors — messaging, timing, transparency, impact reporting.' },
  { title: 'Why Your Excel Sheet Isn\'t Enough for Alumni Management', cat: 'Opinion', mins: 5, excerpt: 'You\'re losing data. Missing relationships. Wasting time on manual work. Here\'s why you need a proper alumni platform.' },
  { title: 'International Alumni: Best Practices for Global Engagement', cat: 'Guide', mins: 10, excerpt: '40% of your alumni live abroad — but you\'re not engaging them. Here\'s how to maintain connections across timezones.' },
];

// ─── SMALL COMPONENTS ────────────────────────────────────────────────────────

function SectionHeading({ id, title, sub, light = false }) {
  return (
    <div className="text-center mb-12">
      <h2 id={id} className={`text-2xl sm:text-3xl font-bold ${light ? 'text-white' : 'text-gray-900'}`}>{title}</h2>
      {sub && <p className={`mt-3 text-base sm:text-lg max-w-2xl mx-auto ${light ? 'text-blue-100' : 'text-gray-500'}`}>{sub}</p>}
    </div>
  );
}

function Pill({ children, color = 'bg-blue-100 text-blue-700' }) {
  return <span className={`inline-block text-xs font-semibold px-2.5 py-0.5 rounded-full ${color}`}>{children}</span>;
}

function CheckRow({ text }) {
  return (
    <li className="flex items-start gap-2 text-sm text-gray-700">
      <CheckIcon className="w-4 h-4 text-green-500 mt-0.5 shrink-0" aria-hidden="true" />
      {text}
    </li>
  );
}

function XRow({ text }) {
  return (
    <li className="flex items-start gap-2 text-sm text-gray-400">
      <span className="w-4 h-4 mt-0.5 shrink-0 flex items-center justify-center text-gray-300 font-bold" aria-hidden="true">✗</span>
      {text}
    </li>
  );
}

function JobCardSkeleton() {
  return (
    <div className="bg-white border border-gray-200 rounded-xl p-5 animate-pulse" aria-hidden="true">
      <div className="h-5 bg-gray-200 rounded w-3/4 mb-2" />
      <div className="h-4 bg-gray-200 rounded w-1/2 mb-1" />
      <div className="h-4 bg-gray-200 rounded w-2/5" />
    </div>
  );
}

function EventCardSkeleton() {
  return (
    <div className="bg-white border border-gray-200 rounded-xl p-5 animate-pulse" aria-hidden="true">
      <div className="h-5 bg-gray-200 rounded w-3/4 mb-2" />
      <div className="h-4 bg-gray-200 rounded w-1/2" />
    </div>
  );
}

function timeAgo(iso) {
  if (!iso) return '';
  const diff = Math.floor((Date.now() - new Date(iso)) / 60000);
  if (diff < 60) return `${diff}m ago`;
  if (diff < 1440) return `${Math.floor(diff / 60)}h ago`;
  return `${Math.floor(diff / 1440)}d ago`;
}

function fmtDate(iso) {
  if (!iso) return '';
  return new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' });
}

// ─── MAIN COMPONENT ──────────────────────────────────────────────────────────

const HomePage = () => {
  const [mobileOpen, setMobileOpen] = useState(false);
  const [productOpen, setProductOpen] = useState(false);
  const [whoTab, setWhoTab] = useState('institution');
  const [openFaq, setOpenFaq] = useState(null);
  const [faqCat, setFaqCat] = useState('Getting Started');
  const [tableOpen, setTableOpen] = useState(false);
  const menuRef = useRef(null);
  const prodRef = useRef(null);

  const { jobs, loading: jobsLoading } = usePublicJobs({ limit: 3 });
  const { events, loading: eventsLoading } = usePublicEvents({ limit: 3 });

  useEffect(() => {
    if (!mobileOpen) return;
    const onKey = (e) => { if (e.key === 'Escape') setMobileOpen(false); };
    const onOut = (e) => { if (menuRef.current && !menuRef.current.contains(e.target)) setMobileOpen(false); };
    document.addEventListener('keydown', onKey);
    document.addEventListener('mousedown', onOut);
    return () => { document.removeEventListener('keydown', onKey); document.removeEventListener('mousedown', onOut); };
  }, [mobileOpen]);

  useEffect(() => {
    if (!productOpen) return;
    const onOut = (e) => { if (prodRef.current && !prodRef.current.contains(e.target)) setProductOpen(false); };
    document.addEventListener('mousedown', onOut);
    return () => document.removeEventListener('mousedown', onOut);
  }, [productOpen]);

  const faqCategories = [...new Set(FAQS.map(f => f.cat))];
  const filteredFaqs = FAQS.filter(f => f.cat === faqCat);

  return (
    <div className="min-h-screen bg-white font-sans">
      <a href="#main-content" data-testid="home-skip-link" className="sr-only focus:not-sr-only focus:fixed focus:top-4 focus:left-4 focus:z-[var(--fc-layer-skip-link)] focus:bg-white focus:px-4 focus:py-2 focus:rounded focus:shadow-lg focus:text-blue-700 focus:font-semibold">Skip to main content</a>

      {/* ── STICKY NAV ── */}
      <header className="sticky top-0 z-40 bg-white/95 backdrop-blur border-b border-gray-200 shadow-sm" role="banner" data-testid="home-header">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-20">
            <Link to="/" data-testid="home-nav-logo" className="flex items-center gap-2 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded" aria-label="ForgeCircle home">
              <img src="/Forgecircle logo.png" alt="ForgeCircle logo" className="h-16 w-auto object-contain" />
            </Link>

            {/* Desktop nav */}
            <nav className="hidden lg:flex items-center gap-1" aria-label="Main navigation">
              {/* Product dropdown */}
              <div className="relative" ref={prodRef}>
                <button
                  onClick={() => setProductOpen(v => !v)}
                  data-testid="home-nav-product-button"
                  className="flex items-center gap-1 px-3 py-2 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-100 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500"
                  aria-expanded={productOpen}
                  aria-haspopup="true"
                >
                  Product <ChevronDownIcon className={`w-4 h-4 transition-transform ${productOpen ? 'rotate-180' : ''}`} aria-hidden="true" />
                </button>
                {productOpen && (
                  <div className="absolute top-full left-0 mt-1 w-52 bg-white rounded-xl shadow-lg border border-gray-200 py-2 z-50" role="menu">
                    {[['#how-it-works','How it Works'],['#demo','Product Demo'],['#use-cases','Use Cases'],['#features','Features']].map(([href, label]) => (
                      <a key={href} href={href} role="menuitem" onClick={() => setProductOpen(false)}
                        data-testid={`home-nav-product-${label.toLowerCase().replace(/\s+/g, '-')}`}
                        className="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-50 hover:text-blue-700 transition-colors focus-visible:outline-none focus-visible:bg-gray-50">
                        {label}
                      </a>
                    ))}
                  </div>
                )}
              </div>
              {[['#features','Features'],['#pricing','Pricing'],['#blog','Resources']].map(([href, label]) => (
                <a key={href} href={href} data-testid={`home-nav-${label.toLowerCase().replace(/\s+/g, '-')}`} className="px-3 py-2 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-100 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">{label}</a>
              ))}
            </nav>

            <div className="hidden lg:flex items-center gap-3">
              <Link to="/login" data-testid="home-nav-sign-in" className="px-4 py-2 text-sm font-medium text-gray-700 hover:text-gray-900 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded-lg">Sign In</Link>
              <Link to="/register" data-testid="home-nav-get-started" className="px-4 py-2 bg-blue-700 hover:bg-blue-800 text-white text-sm font-semibold rounded-xl transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 focus-visible:ring-offset-2">Get Started</Link>
            </div>

            {/* Mobile hamburger */}
            <button
              className="lg:hidden p-2 rounded-lg text-gray-700 hover:bg-gray-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500"
              onClick={() => setMobileOpen(v => !v)}
              aria-expanded={mobileOpen}
              aria-label={mobileOpen ? 'Close menu' : 'Open menu'}
              data-testid="home-mobile-menu-button"
            >
              {mobileOpen ? <XMarkIcon className="w-6 h-6" /> : <Bars3Icon className="w-6 h-6" />}
            </button>
          </div>
        </div>

        {/* Mobile menu */}
        {mobileOpen && (
          <div ref={menuRef} className="lg:hidden border-t border-gray-200 bg-white px-4 pb-4 pt-2 space-y-1" role="dialog" aria-label="Mobile navigation">
            {[['#how-it-works','How it Works'],['#features','Features'],['#pricing','Pricing'],['#faq','FAQ'],['#blog','Resources']].map(([href, label]) => (
              <a key={href} href={href} onClick={() => setMobileOpen(false)}
                data-testid={`home-mobile-nav-${label.toLowerCase().replace(/\s+/g, '-')}`}
                className="block px-3 py-2.5 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-50">
                {label}
              </a>
            ))}
            <div className="pt-3 flex flex-col gap-2 border-t border-gray-100">
              <Link to="/login" onClick={() => setMobileOpen(false)} data-testid="home-mobile-nav-sign-in" className="px-3 py-2.5 text-sm font-medium text-gray-700 hover:bg-gray-50 rounded-lg">Sign In</Link>
              <Link to="/register" onClick={() => setMobileOpen(false)} data-testid="home-mobile-nav-get-started" className="px-3 py-2.5 bg-blue-700 text-white text-sm font-semibold rounded-xl text-center">Get Started Free</Link>
            </div>
          </div>
        )}
      </header>

      <main id="main-content" tabIndex={-1}>

        {/* ── HERO ── */}
        <section className="relative bg-gradient-to-br from-[#1e3a5f] via-[#1a3356] to-[#142338] text-white py-20 sm:py-28 overflow-hidden" aria-label="Hero">
          <div className="absolute inset-0 opacity-10 bg-[radial-gradient(ellipse_at_top_right,_#c9a227_0%,_transparent_60%)]" aria-hidden="true" />
          <div className="relative max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
            <div className="inline-flex items-center gap-2 bg-white/10 border border-white/20 rounded-full px-4 py-1.5 text-sm font-medium text-blue-100 mb-6">
              <span className="w-2 h-2 bg-green-400 rounded-full animate-pulse" aria-hidden="true" /> Now open for controlled pilot programs
            </div>
            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-extrabold leading-tight tracking-tight">
              {PRODUCT_TAGLINE}
            </h1>
            <p className="mt-5 text-lg sm:text-xl text-blue-100 max-w-2xl mx-auto leading-relaxed">
              The alumni engagement platform for institutions that think in decades. Connect alumni, power careers, enable giving — in one place.
            </p>
            <div className="mt-8 flex flex-wrap justify-center gap-4">
              <Link to="/register" data-testid="home-hero-get-started" className="inline-flex items-center gap-2 bg-[#c9a227] hover:bg-yellow-500 text-gray-900 font-bold px-8 py-3.5 rounded-xl text-base transition-colors min-h-[48px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-yellow-400 focus-visible:ring-offset-2 focus-visible:ring-offset-blue-900">
                Get Started Free <ArrowRightIcon className="w-5 h-5" aria-hidden="true" />
              </Link>
              <Link to="/contact" data-testid="home-hero-request-demo" className="inline-flex items-center gap-2 border-2 border-white/40 hover:bg-white/10 text-white font-semibold px-8 py-3.5 rounded-xl text-base transition-colors min-h-[48px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white">
                Request Demo
              </Link>
            </div>
            {/* Trust badges */}
            <div className="mt-10 flex flex-wrap justify-center gap-x-6 gap-y-2 text-sm text-blue-200">
              {['Built for pilot institutions', '8 integrated modules', 'Controlled pilot/demo-ready platform'].map(t => (
                <span key={t} className="flex items-center gap-1.5"><CheckIcon className="w-4 h-4 text-green-400" aria-hidden="true" />{t}</span>
              ))}
            </div>
          </div>
        </section>

        {/* ── VISION ── */}
        <section className="relative bg-gradient-to-br from-[#1e3a5f] via-[#1a3356] to-[#0f1f33] text-white py-20 sm:py-28 overflow-hidden" aria-label="Vision">
          <div className="absolute inset-0 opacity-20 bg-[radial-gradient(ellipse_at_top,_#c9a227_0%,_transparent_50%)]" aria-hidden="true" />
          <div className="relative max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
            <p className="text-sm font-semibold text-[#c9a227] tracking-widest uppercase mb-4">
              The Future We're Building
            </p>
            <h2 className="text-4xl sm:text-5xl lg:text-6xl font-extrabold leading-tight tracking-tight mb-6">
              Built for One. Designed for 500.
            </h2>
            <p className="text-lg sm:text-xl text-blue-100/70 max-w-2xl mx-auto leading-relaxed mb-8">
              Built for institutions that invest in their alumni. The platform is architected for scale. Every college and university that empowers its alumni today sets the benchmark for tomorrow.
            </p>
            <p className="text-5xl sm:text-6xl lg:text-7xl font-extrabold text-[#c9a227] tracking-tight mb-4">
              1 live. 499 more to welcome.
            </p>
            <p className="text-sm text-blue-100/50">
              We are actively onboarding institutions for 2026–27.
            </p>
          </div>
        </section>

        {/* ── TRUSTED BY ── */}
        <section aria-label="Trusted by" className="bg-white border-b border-gray-100 py-8">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <p className="text-center text-xs font-semibold text-gray-400 uppercase tracking-widest mb-6">Trusted by</p>
            <div className="flex flex-wrap items-center justify-center gap-10">
              <span className="text-sm text-gray-500 font-medium">
                Trusted by institutions worldwide
              </span>
            </div>
          </div>
        </section>

        {/* ── WHAT IS FORGECIRCLE? ── */}
        <section id="explainer" aria-labelledby="explainer-heading" className="py-16 sm:py-20 bg-gray-50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="explainer-heading" title="All-in-One Alumni Engagement Platform"
              sub="Connect institutions with their alumni. Build lifelong relationships. Create career opportunities. Empower giving." />
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-8">
              {[
                { icon: UsersIcon, color: 'text-blue-600', bg: 'bg-blue-50', title: 'Keep Alumni Connected', desc: 'Search alumni by batch, location, company. Message, share, reunite. Never lose touch again.' },
                { icon: AcademicCapIcon, color: 'text-purple-600', bg: 'bg-purple-50', title: 'Enable Mentorship', desc: 'Structured mentor-mentee matching. Track progress. Build careers. Create impact.' },
                { icon: HeartIcon, color: 'text-pink-600', bg: 'bg-pink-50', title: 'Community Campaigns', desc: 'Group-based campaigns for community support and engagement.' },
              ].map(({ icon: Icon, color, bg, title, desc }) => (
                <div key={title} className="bg-white rounded-2xl p-8 shadow-sm border border-gray-100 text-center hover:shadow-md transition-shadow">
                  <div className={`${bg} ${color} w-14 h-14 rounded-2xl flex items-center justify-center mx-auto mb-5`}>
                    <Icon className="w-7 h-7" aria-hidden="true" />
                  </div>
                  <h3 className="text-lg font-bold text-gray-900 mb-2">{title}</h3>
                  <p className="text-gray-500 text-sm leading-relaxed">{desc}</p>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ── WHO IS IT FOR? ── */}
        <section id="who" aria-labelledby="who-heading" className="py-16 sm:py-20 bg-white">
          <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="who-heading" title="Built for Everyone in the Alumni Ecosystem" />
            {/* Tab bar */}
            <div className="flex flex-wrap justify-center gap-2 mb-10" role="tablist" aria-label="User types">
              {WHO_TABS.map(t => {
                const Icon = t.icon;
                return (
                  <button key={t.id} role="tab" aria-selected={whoTab === t.id} aria-controls={`who-panel-${t.id}`}
                    onClick={() => setWhoTab(t.id)}
                    data-testid={`home-who-tab-${t.id}`}
                    className={`flex items-center gap-2 px-4 py-2.5 rounded-xl text-sm font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 ${whoTab === t.id ? 'bg-blue-700 text-white shadow' : 'bg-gray-100 text-gray-600 hover:bg-gray-200'}`}>
                    <Icon className="w-4 h-4" aria-hidden="true" /> {t.label}
                  </button>
                );
              })}
            </div>
            {WHO_TABS.map(t => {
              const Icon = t.icon;
              return (
                <div key={t.id} id={`who-panel-${t.id}`} role="tabpanel" aria-labelledby={`tab-${t.id}`}
                  hidden={whoTab !== t.id}
                  className="bg-gradient-to-br from-blue-50 to-white rounded-3xl p-8 sm:p-10 border border-blue-100">
                  <div className="grid sm:grid-cols-2 gap-8 items-center">
                    <div>
                      <div className="flex items-center gap-3 mb-4">
                        <div className="bg-blue-700 text-white w-12 h-12 rounded-xl flex items-center justify-center">
                          <Icon className="w-6 h-6" aria-hidden="true" />
                        </div>
                        <h3 className="text-xl font-bold text-gray-900">{t.headline}</h3>
                      </div>
                      <div className="inline-block bg-blue-100 text-blue-700 text-xs font-semibold px-3 py-1 rounded-full mb-5">{t.pain}</div>
                      <ul className="space-y-3 mb-8">
                        {t.benefits.map(b => <CheckRow key={b} text={b} />)}
                      </ul>
                      <Link to={t.ctaTo} className="inline-flex items-center gap-2 bg-blue-700 hover:bg-blue-800 text-white font-semibold px-6 py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 focus-visible:ring-offset-2">
                        {t.cta} <ArrowRightIcon className="w-4 h-4" aria-hidden="true" />
                      </Link>
                    </div>
                    <div className="hidden sm:flex items-center justify-center">
                      <div className="w-48 h-48 rounded-full bg-blue-700/10 flex items-center justify-center">
                        <Icon className="w-24 h-24 text-blue-700 opacity-20" aria-hidden="true" />
                      </div>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </section>

        {/* ── CORE FEATURES ── */}
        <section id="features" aria-labelledby="features-heading" className="py-16 sm:py-20 bg-gray-50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="features-heading" title="Everything You Need for Alumni Success"
              sub="8 integrated modules, one platform. Manage alumni, careers, mentorship, events, groups, messaging, campaigns, and analytics." />
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
              {FEATURES.map(f => {
                const Icon = f.icon;
                return (
                  <Link key={f.title} to={f.to}
                    className="group bg-white rounded-2xl p-6 border border-gray-100 shadow-sm hover:shadow-md hover:-translate-y-0.5 transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">
                    <div className={`${f.bg} ${f.color} w-12 h-12 rounded-xl flex items-center justify-center mb-4`}>
                      <Icon className="w-6 h-6" aria-hidden="true" />
                    </div>
                    <h3 className="font-bold text-gray-900 mb-1.5">{f.title}</h3>
                    <p className="text-sm text-gray-500 leading-relaxed mb-3">{f.description}</p>
                    <span className={`${f.color} text-xs font-semibold flex items-center gap-1 group-hover:gap-2 transition-all`}>
                      Learn more <ArrowRightIcon className="w-3 h-3" aria-hidden="true" />
                    </span>
                  </Link>
                );
              })}
            </div>
          </div>
        </section>

        {/* ── HOW IT WORKS ── */}
        <section id="how-it-works" aria-labelledby="hiw-heading" className="py-16 sm:py-20 bg-white">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="hiw-heading" title="Get Started in 3 Simple Steps" />
            <div className="relative">
              <div className="hidden sm:block absolute top-10 left-0 right-0 h-0.5 bg-blue-100 mx-32" aria-hidden="true" />
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-10 relative">
                {STEPS.map((s, i) => {
                  const Icon = s.icon;
                  return (
                    <div key={s.num} className="text-center relative">
                      <div className="relative inline-flex">
                        <div className="w-20 h-20 bg-blue-700 text-white rounded-2xl flex items-center justify-center mx-auto mb-5 shadow-md">
                          <Icon className="w-9 h-9" aria-hidden="true" />
                        </div>
                        <span className="absolute -top-2 -right-2 bg-[#c9a227] text-gray-900 text-xs font-black w-6 h-6 rounded-full flex items-center justify-center" aria-hidden="true">{i + 1}</span>
                      </div>
                      <div className="inline-block bg-green-100 text-green-700 text-xs font-semibold px-3 py-1 rounded-full mb-3">{s.badge}</div>
                      <h3 className="font-bold text-gray-900 mb-2">{s.title}</h3>
                      <p className="text-sm text-gray-500 leading-relaxed">{s.desc}</p>
                    </div>
                  );
                })}
              </div>
            </div>
            <div className="text-center mt-12">
              <a href="#use-cases" className="inline-flex items-center gap-2 text-blue-700 font-semibold hover:underline text-sm focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded">
                See real results from institutions using ForgeCircle <ArrowRightIcon className="w-4 h-4" aria-hidden="true" />
              </a>
            </div>
          </div>
        </section>

        {/* ── LIVE JOBS + EVENTS ── */}
        <section aria-labelledby="live-heading" className="py-16 sm:py-20 bg-gray-50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="live-heading" title="Live on the Platform Right Now"
              sub="Real jobs and events — updated in real time from our network." />
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-10">
              {/* Jobs */}
              <div>
                <h3 className="text-lg font-bold text-gray-900 mb-4 flex items-center gap-2">
                  <BriefcaseIcon className="w-5 h-5 text-green-600" aria-hidden="true" /> Latest Jobs
                </h3>
                <div className="space-y-3">
                  {jobsLoading ? [1,2,3].map(k => <JobCardSkeleton key={k} />) :
                   jobs?.length ? jobs.map(j => (
                    <div key={j.id} className="bg-white rounded-xl border border-gray-200 p-5 hover:shadow-sm transition-shadow">
                      <p className="font-semibold text-gray-900 truncate">{j.title}</p>
                      <p className="text-sm text-gray-500 mt-0.5">{j.company_name || j.company}</p>
                      <div className="flex items-center gap-3 mt-2 text-xs text-gray-400">
                        {j.location && <span className="flex items-center gap-1"><MapPinIcon className="w-3 h-3" aria-hidden="true" />{j.location}</span>}
                        {j.created_at && <span className="flex items-center gap-1"><ClockIcon className="w-3 h-3" aria-hidden="true" />{timeAgo(j.created_at)}</span>}
                      </div>
                    </div>
                  )) : (
                    <p className="text-sm text-gray-400 bg-white rounded-xl border border-gray-100 p-5">Sign in to view all active jobs.</p>
                  )}
                </div>
                <Link to="/login" className="mt-4 inline-flex items-center gap-1 text-sm text-blue-700 font-semibold hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded">
                  View all jobs <ArrowRightIcon className="w-4 h-4" aria-hidden="true" />
                </Link>
              </div>
              {/* Events */}
              <div>
                <h3 className="text-lg font-bold text-gray-900 mb-4 flex items-center gap-2">
                  <CalendarIcon className="w-5 h-5 text-orange-500" aria-hidden="true" /> Upcoming Events
                </h3>
                <div className="space-y-3">
                  {eventsLoading ? [1,2,3].map(k => <EventCardSkeleton key={k} />) :
                   events?.length ? events.map(ev => (
                    <div key={ev.id} className="bg-white rounded-xl border border-gray-200 p-5 hover:shadow-sm transition-shadow">
                      <p className="font-semibold text-gray-900 truncate">{ev.title}</p>
                      <div className="flex items-center gap-3 mt-2 text-xs text-gray-400">
                        {ev.start_date && <span className="flex items-center gap-1"><CalendarIcon className="w-3 h-3" aria-hidden="true" />{fmtDate(ev.start_date)}</span>}
                        {ev.location && <span className="flex items-center gap-1"><MapPinIcon className="w-3 h-3" aria-hidden="true" />{ev.location}</span>}
                      </div>
                    </div>
                  )) : (
                    <p className="text-sm text-gray-400 bg-white rounded-xl border border-gray-100 p-5">Sign in to view all upcoming events.</p>
                  )}
                </div>
                <Link to="/login" className="mt-4 inline-flex items-center gap-1 text-sm text-orange-600 font-semibold hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-orange-500 rounded">
                  View all events <ArrowRightIcon className="w-4 h-4" aria-hidden="true" />
                </Link>
              </div>
            </div>
          </div>
        </section>

        {/* ── USE CASE: LAUNCH PARTNER ── */}
        <section id="use-cases" aria-labelledby="uc-heading" className="py-16 sm:py-20 bg-white">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="uc-heading" title="Powering Institutional Alumni Networks"
              sub="A digital bridge between students, alumni, employers, and the university — connecting diverse career ecosystems from maritime and engineering to management and technology." />

            <div className="bg-gradient-to-br from-blue-50 via-white to-blue-50 rounded-3xl border-2 border-blue-100 p-8 sm:p-10 shadow-lg">
              <div className="flex items-center gap-3 mb-5">
                <div className="h-16 w-16 rounded-xl bg-gradient-to-br from-blue-600 to-blue-800 flex items-center justify-center text-white text-2xl font-bold">
                  LP
                </div>
                <div>
                  <h3 className="text-xl font-bold text-gray-900">Launch Partner Institution</h3>
                  <Pill color="bg-blue-100 text-blue-700">Maritime, Engineering & Management</Pill>
                </div>
              </div>

              <div className="bg-white rounded-2xl border border-blue-100 p-6 mb-6">
                <p className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-2">The Challenge</p>
                <p className="text-gray-700 leading-relaxed italic">
                  "{USE_CASES[0].challenge}"
                </p>
              </div>

              <div className="mb-6">
                <p className="text-sm font-semibold text-gray-900 uppercase tracking-wide mb-4">The Results</p>
                <div className="grid sm:grid-cols-2 gap-3">
                  {USE_CASES[0].results.map(r => (
                    <div key={r} className="flex items-start gap-2 bg-white rounded-xl border border-blue-100 p-4">
                      <CheckIcon className="w-5 h-5 text-green-500 mt-0.5 shrink-0" aria-hidden="true" />
                      <p className="text-sm text-gray-700 font-medium">{r}</p>
                    </div>
                  ))}
                </div>
              </div>

              <div className="bg-gradient-to-r from-blue-700 to-blue-600 rounded-2xl p-6 text-white text-center">
                <p className="text-sm font-semibold mb-2">The Outcome</p>
                <p className="text-lg font-bold leading-relaxed">
                  "Our launch partner converted its alumni base from 'past students' into an active network for jobs, mentorship, events, industry connections, institutional reputation, and long-term university growth."
                </p>
              </div>
            </div>

            <div className="mt-10 text-center flex flex-wrap gap-4 justify-center">
              <a href="#pricing" className="inline-flex items-center gap-2 bg-blue-700 hover:bg-blue-800 text-white font-semibold px-6 py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">
                See our plans
              </a>
              <Link to="/contact" className="inline-flex items-center gap-2 border border-gray-300 hover:bg-gray-50 text-gray-700 font-semibold px-6 py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-400">
                Contact sales
              </Link>
            </div>
          </div>
        </section>

        {/* ── PRICING ── */}
        <section id="pricing" aria-labelledby="pricing-heading" className="py-16 sm:py-20 bg-white">
          <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="pricing-heading" title="Customized Investment for Your Institution"
              sub="Every alumni network has different goals, scale, and requirements. We provide tailored proposals based on your institution's specific needs." />

            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 items-start">
              {/* Starter */}
              <div className="rounded-2xl border border-gray-200 p-7">
                <p className="text-xs font-semibold text-gray-400 uppercase tracking-widest mb-2">Starter</p>
                <p className="text-3xl font-extrabold text-gray-900 mb-2">Contact Sales</p>
                <p className="text-sm text-gray-500 mb-5">Best for colleges with up to 2,000 alumni</p>
                <ul className="space-y-2.5 mb-6 text-sm">
                  {['All 8 modules', 'Unlimited alumni profiles', 'Mobile-responsive access', 'Free data migration', 'Team training (4 hrs)', '1-year bug support'].map(f => <CheckRow key={f} text={f} />)}
                  {['White-label', 'Custom domain', 'Dedicated account manager'].map(f => <XRow key={f} text={f} />)}
                </ul>
                <Link to="/contact" className="block text-center bg-gray-100 hover:bg-gray-200 text-gray-800 font-semibold py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-400">
                  Contact Sales
                </Link>
              </div>

              {/* Growth — highlighted */}
              <div className="rounded-2xl border-2 border-blue-700 p-7 relative shadow-lg">
                <div className="absolute -top-3.5 left-1/2 -translate-x-1/2">
                  <span className="bg-blue-700 text-white text-xs font-bold px-4 py-1 rounded-full">Most Popular</span>
                </div>
                <p className="text-xs font-semibold text-blue-700 uppercase tracking-widest mb-2">Growth</p>
                <p className="text-3xl font-extrabold text-gray-900 mb-2">Contact Sales</p>
                <p className="text-sm text-gray-500 mb-5">Best for colleges with 2,000–10,000 alumni</p>
                <ul className="space-y-2.5 mb-6 text-sm">
                  {['Everything in Starter', 'White-label (custom domain, logo, colours)', 'Advanced analytics & custom reports', '2-year full support (updates included)'].map(f => <CheckRow key={f} text={f} />)}
                  {['Dedicated account manager'].map(f => <XRow key={f} text={f} />)}
                </ul>
                <Link to="/contact" className="block text-center bg-blue-700 hover:bg-blue-800 text-white font-semibold py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">
                  Contact Sales
                </Link>
              </div>

              {/* Enterprise */}
              <div className="rounded-2xl border border-gray-200 p-7 bg-gray-50">
                <p className="text-xs font-semibold text-gray-400 uppercase tracking-widest mb-2">Enterprise</p>
                <p className="text-3xl font-extrabold text-gray-900 mb-2">Contact Sales</p>
                <p className="text-sm text-gray-500 mb-5">Best for large institutions (10,000+ alumni)</p>
                <ul className="space-y-2.5 mb-6 text-sm">
                  {['Everything in Growth', 'Dedicated account manager', 'Custom features on request', 'On-premise deployment option', '99.9% uptime SLA', 'Priority 2-hour support', 'Quarterly business reviews'].map(f => <CheckRow key={f} text={f} />)}
                </ul>
                <Link to="/contact" className="block text-center border border-blue-700 hover:bg-blue-50 text-blue-700 font-semibold py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">
                  Contact Sales
                </Link>
              </div>
            </div>

            {/* Feature comparison table toggle */}
            <div className="mt-8 text-center">
              <button onClick={() => setTableOpen(v => !v)}
                className="inline-flex items-center gap-1.5 text-sm text-blue-700 font-semibold hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded">
                {tableOpen ? 'Hide' : 'Compare'} full feature table
                <ChevronDownIcon className={`w-4 h-4 transition-transform ${tableOpen ? 'rotate-180' : ''}`} aria-hidden="true" />
              </button>
            </div>
            {tableOpen && (
              <div className="mt-6 overflow-x-auto rounded-xl border border-gray-200">
                <table className="w-full text-sm">
                  <thead>
                    <tr className="bg-gray-50 border-b border-gray-200">
                      <th className="text-left px-5 py-3 font-semibold text-gray-700">Feature</th>
                      {['Starter','Growth','Enterprise'].map(h => <th key={h} className="text-center px-5 py-3 font-semibold text-gray-700">{h}</th>)}
                    </tr>
                  </thead>
                  <tbody>
                    {PRICING_FEATURES.map(([feat, s, g, e], i) => (
                      <tr key={feat} className={i % 2 === 0 ? 'bg-white' : 'bg-gray-50'}>
                        <td className="px-5 py-3 text-gray-700">{feat}</td>
                        {[s, g, e].map((v, j) => (
                          <td key={j} className="px-5 py-3 text-center text-gray-600">
                            {v === true ? <CheckIcon className="w-4 h-4 text-green-500 mx-auto" aria-label="Included" /> :
                             v === false ? <span className="text-gray-300 font-bold" aria-label="Not included">✗</span> :
                             <span className="text-xs font-medium text-blue-700">{v}</span>}
                          </td>
                        ))}
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}

            {/* Pilot note */}
            <div className="mt-10 text-center">
              <p className="text-sm text-gray-500 mb-3">Not ready to commit? Try us out first.</p>
              <p className="text-sm font-semibold text-blue-700">Free 14-day pilot available • No credit card required • Implementation timeline included</p>
            </div>
          </div>
        </section>

        {/* ── LAUNCH PARTNER ── */}
        <section id="testimonials" aria-labelledby="partner-heading" className="py-16 sm:py-20 bg-gradient-to-br from-[#1e3a5f] to-[#142338]">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="partner-heading" title="Launch Partner" light />

            <div className="bg-white/10 border border-white/20 rounded-2xl p-8 sm:p-10 text-center">
              <div className="flex items-center justify-center gap-4 mb-6">
                <div className="h-16 w-16 rounded-xl bg-gradient-to-br from-blue-400 to-blue-600 flex items-center justify-center text-white text-3xl font-bold">
                  LP
                </div>
              </div>
              <h3 className="text-2xl sm:text-3xl font-bold text-white mb-2">Launch Partner</h3>
              <p className="text-blue-200 text-lg mb-6">Multi-disciplinary Institution</p>

              <div className="grid grid-cols-2 sm:grid-cols-4 gap-6">
                {[['400+','Active Alumni Profiles'],['80–120','Monthly Active Users'],['8','Integrated Modules'],['2025','Platform Live Since']].map(([val, lbl]) => (
                  <div key={lbl} className="text-center">
                    <p className="text-2xl sm:text-3xl font-extrabold text-[#c9a227]">{val}</p>
                    <p className="text-blue-200 text-sm mt-1">{lbl}</p>
                  </div>
                ))}
              </div>
            </div>

            <div className="mt-8 text-center">
              <p className="text-blue-200 text-sm">One launch partner is just the beginning. Explore ForgeCircle's full capabilities.</p>
            </div>
          </div>
        </section>

        {/* ── FAQ ── */}
        <section id="faq" aria-labelledby="faq-heading" className="py-16 sm:py-20 bg-white">
          <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="faq-heading" title="Frequently Asked Questions" />
            {/* Category pills */}
            <div className="flex flex-wrap gap-2 justify-center mb-8" role="tablist" aria-label="FAQ categories">
              {faqCategories.map(cat => (
                <button key={cat} role="tab" aria-selected={faqCat === cat}
                  onClick={() => { setFaqCat(cat); setOpenFaq(null); }}
                  data-testid={`home-faq-category-${cat.toLowerCase().replace(/\s+/g, '-')}`}
                  className={`px-4 py-1.5 rounded-full text-sm font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 ${faqCat === cat ? 'bg-blue-700 text-white' : 'bg-gray-100 text-gray-600 hover:bg-gray-200'}`}>
                  {cat}
                </button>
              ))}
            </div>
            <dl className="space-y-3">
              {filteredFaqs.map((faq, i) => (
                <div key={i} className="border border-gray-200 rounded-xl overflow-hidden">
                  <dt>
                    <button
                      onClick={() => setOpenFaq(openFaq === i ? null : i)}
                      aria-expanded={openFaq === i}
                      data-testid={`home-faq-question-${faqCat.toLowerCase().replace(/\s+/g, '-')}-${i}`}
                      className="w-full flex items-center justify-between px-5 py-4 text-left text-sm font-semibold text-gray-900 hover:bg-gray-50 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 focus-visible:ring-inset">
                      {faq.q}
                      <ChevronDownIcon className={`w-5 h-5 text-gray-400 shrink-0 ml-3 transition-transform ${openFaq === i ? 'rotate-180' : ''}`} aria-hidden="true" />
                    </button>
                  </dt>
                  {openFaq === i && (
                    <dd className="px-5 pb-4 text-sm text-gray-600 leading-relaxed border-t border-gray-100 pt-3">
                      {faq.a}
                    </dd>
                  )}
                </div>
              ))}
            </dl>
            <div className="mt-8 text-center">
              <p className="text-gray-500 text-sm mb-3">Still have questions?</p>
              <Link to="/contact" data-testid="home-faq-chat-with-us" className="inline-flex items-center gap-2 bg-blue-700 hover:bg-blue-800 text-white font-semibold px-6 py-3 rounded-xl text-sm transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">
                Chat with us
              </Link>
            </div>
          </div>
        </section>

        {/* ── BLOG ── */}
        <section id="blog" aria-labelledby="blog-heading" className="py-16 sm:py-20 bg-gray-50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <SectionHeading id="blog-heading" title="Learn & Grow"
              sub="Insights, guides, and stories to help you build a thriving alumni community." />
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
              {BLOG_POSTS.map((post, i) => (
                <article key={post.title} className={`bg-white rounded-2xl border border-gray-200 p-6 hover:shadow-md transition-shadow flex flex-col ${i === 0 ? 'lg:col-span-2 sm:col-span-2' : ''}`}>
                  {i === 0 && <Pill color="bg-yellow-100 text-yellow-700">Featured</Pill>}
                  {i !== 0 && <Pill color="bg-blue-50 text-blue-700">{post.cat}</Pill>}
                  <h3 className="text-base font-bold text-gray-900 mt-3 mb-2">{post.title}</h3>
                  <p className="text-sm text-gray-500 leading-relaxed flex-1 mb-4">{post.excerpt}</p>
                  <div className="flex items-center justify-between text-xs text-gray-400">
                    <span>{post.mins} min read</span>
                    <a href="#blog" className="text-blue-700 font-semibold hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500 rounded">Read article →</a>
                  </div>
                </article>
              ))}
            </div>
          </div>
        </section>

        {/* ── FINAL CTA BAND ── */}
        <section aria-label="Call to action" className="py-16 bg-gradient-to-br from-[#1e3a5f] via-[#1a3356] to-[#0f1f33]">
          <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
            <h2 className="text-2xl sm:text-3xl font-extrabold text-white mb-3">Your Alumni Network Deserves a Platform That Scales.</h2>
            <p className="text-blue-100 text-base mb-8 max-w-xl mx-auto">Institutions worldwide are investing in their alumni. The platform is ready.</p>
            <div className="flex flex-wrap justify-center gap-4">
              <Link to="/contact" data-testid="home-final-cta-request-demo" className="inline-flex items-center gap-2 bg-[#c9a227] hover:bg-yellow-500 text-gray-900 font-bold px-8 py-3.5 rounded-xl text-base transition-colors min-h-[48px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-yellow-400 focus-visible:ring-offset-2 focus-visible:ring-offset-blue-900">
                Request Demo
              </Link>
              <Link to="/register" data-testid="home-final-cta-get-started" className="inline-flex items-center gap-2 border-2 border-white/40 hover:bg-white/10 text-white font-semibold px-8 py-3.5 rounded-xl text-base transition-colors min-h-[48px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white">
                Get Started Free
              </Link>
            </div>
            <p className="mt-6 text-sm text-blue-200">Free 14-day pilot. No credit card required.</p>
          </div>
        </section>

      </main>

      {/* ── FOOTER ── */}
      <footer className="bg-gray-900 text-gray-400 pt-14 pb-8" role="contentinfo">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-10 mb-10">
            {/* Brand column */}
            <div className="lg:col-span-2">
              <Link to="/" data-testid="home-footer-logo" className="inline-block focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-400 rounded" aria-label="ForgeCircle home">
                <img src="/Forgecircle logo.png" alt="ForgeCircle logo" className="h-12 w-auto object-contain mb-3" />
              </Link>
              <p className="text-sm text-gray-300 font-medium mb-1">Alumni Networks, Built to Last.</p>
              <p className="text-xs leading-relaxed mb-5">The alumni engagement platform for institutions that think in decades.</p>
              {/* Newsletter */}
              <p className="text-xs font-semibold text-gray-300 mb-2">Get monthly alumni insights</p>
              <form onSubmit={e => e.preventDefault()} className="flex gap-2">
                <label htmlFor="footer-email" className="sr-only">Email address</label>
                <input id="footer-email" type="email" placeholder="you@college.edu" required
                  data-testid="home-footer-newsletter-input"
                  className="flex-1 bg-gray-800 border border-gray-700 text-white text-xs rounded-lg px-3 py-2 placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-blue-500" />
                <button type="submit" data-testid="home-footer-subscribe-button" className="bg-blue-700 hover:bg-blue-800 text-white text-xs font-semibold px-3 py-2 rounded-lg transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500">Subscribe</button>
              </form>
              {/* Social */}
              <div className="flex gap-3 mt-5">
                {[
                  { href: 'https://linkedin.com', label: 'LinkedIn', icon: 'in' },
                  { href: 'https://twitter.com', label: 'Twitter / X', icon: '𝕏' },
                  { href: 'https://instagram.com', label: 'Instagram', icon: '◻' },
                ].map(s => (
                  <a key={s.label} href={s.href} target="_blank" rel="noopener noreferrer"
                    aria-label={`ForgeCircle on ${s.label}`}
                    data-testid={`home-footer-social-${s.label.toLowerCase().replace(/\s+/g, '-').replace(/[^a-z0-9-]/g, '')}`}
                    className="w-8 h-8 bg-gray-800 hover:bg-gray-700 rounded-lg flex items-center justify-center text-xs font-bold text-gray-300 hover:text-white transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-400">
                    {s.icon}
                  </a>
                ))}
              </div>
            </div>

            {/* Product */}
            <nav aria-label="Footer product links">
              <h3 className="text-white text-xs font-semibold uppercase tracking-widest mb-4">Product</h3>
              <ul className="space-y-2.5 text-sm">
                {[['#features','Features'],['#how-it-works','How It Works'],['#pricing','Pricing']].map(([href, label]) => (
                  <li key={href}><a href={href} data-testid={`home-footer-product-${label.toLowerCase().replace(/\s+/g, '-')}`} className="hover:text-white transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-400 rounded">{label}</a></li>
                ))}
              </ul>
            </nav>

            {/* Company */}
            <nav aria-label="Footer company links">
              <h3 className="text-white text-xs font-semibold uppercase tracking-widest mb-4">Company</h3>
              <ul className="space-y-2.5 text-sm">
                {[['/about','About Us'],['#blog','Blog'],['/contact','Contact'],['/contact','Careers']].map(([href, label]) => (
                  <li key={label}>
                    {href.startsWith('/') ? <Link to={href} data-testid={`home-footer-company-${label.toLowerCase().replace(/\s+/g, '-')}`} className="hover:text-white transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-400 rounded">{label}</Link>
                      : <a href={href} data-testid={`home-footer-company-${label.toLowerCase().replace(/\s+/g, '-')}`} className="hover:text-white transition-colors">{label}</a>}
                  </li>
                ))}
              </ul>
            </nav>

            {/* Legal */}
            <nav aria-label="Footer legal links">
              <h3 className="text-white text-xs font-semibold uppercase tracking-widest mb-4">Legal</h3>
              <ul className="space-y-2.5 text-sm">
                {[['/privacy-policy','Privacy Policy'],['/terms-of-service','Terms of Service'],['/help','Help Center'],['/contact','Contact Support']].map(([href, label]) => (
                  <li key={href}><Link to={href} data-testid={`home-footer-legal-${label.toLowerCase().replace(/\s+/g, '-')}`} className="hover:text-white transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-400 rounded">{label}</Link></li>
                ))}
              </ul>
            </nav>
          </div>

          <div className="border-t border-gray-800 pt-6 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs">
            <p>&copy; {new Date().getFullYear()} {COPYRIGHT_HOLDER}. All rights reserved.</p>
            <p className="text-gray-500 italic">{PRODUCT_TAGLINE} · Made with ❤️ in Chennai, India.</p>
          </div>
        </div>
      </footer>
    </div>
  );
};

export default HomePage;
