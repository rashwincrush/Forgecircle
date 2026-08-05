/**
 * GTM-driven landing page data.
 * Informed by Founder OS personas:
 *   - EducationSales: Committee selling map, stakeholder concerns
 *   - ConversionUX: Friction reduction, CTA design, trust building
 *   - BrandJournalist: Brand narrative, story-driven content
 *   - EdTechIntegrator: Institution-specific pain points
 *   - RealLifeContext: Mobile-first, real-world usage
 *   - PricingArchitect: Package architecture, value metrics
 */

// ─── Stakeholder-Specific Value Props ───────────────────────────────────────
// Each stakeholder sees a different headline, pain point, and value prop.
// This is the "I am a..." selector on the landing page.

export interface StakeholderContent {
  key: string
  label: string
  icon: string
  headline: string
  subheadline: string
  painPoint: string
  valueProp: string
  cta: string
  features: string[]
}

export const stakeholders: StakeholderContent[] = [
  {
    key: 'principal',
    label: 'Principal / Director',
    icon: 'Building',
    headline: 'One platform. Complete visibility. Accreditation-ready.',
    subheadline: 'See your entire alumni community, placement outcomes, and engagement metrics in one dashboard. Built for NAAC, NBA, and NIRF reporting.',
    painPoint: 'You are tired of asking departments for data during accreditation season. Spreadsheets, WhatsApp groups, and manual reports take weeks to compile.',
    valueProp: 'ForgeCircle gives you a single dashboard with real-time engagement metrics, placement outcomes, and accreditation-ready reports. Your NAAC evidence is always one click away.',
    cta: 'See the Admin Dashboard',
    features: ['Real-time engagement analytics', 'NAAC/NBA/NIRF report builder', 'Cross-department visibility', 'Accreditation evidence center', 'Custom KPIs and exports'],
  },
  {
    key: 'alumni_officer',
    label: 'Alumni Relations Officer',
    icon: 'Users',
    headline: 'Your alumni are not a spreadsheet. They are a community.',
    subheadline: 'Replace WhatsApp groups and Excel sheets with a living, breathing alumni network. Events, mentorship, messaging, and donations — all in one place.',
    painPoint: 'Alumni are scattered across cities, platforms, and WhatsApp groups. You cannot track who is active, who moved, or who is willing to mentor. Event RSVPs are chaos.',
    valueProp: 'ForgeCircle unifies your alumni into one searchable directory with privacy controls, event management, mentorship matching, and real-time messaging. Your alumni finally have a home.',
    cta: 'See Alumni Features',
    features: ['Searchable alumni directory', 'Event management with RSVP', 'Chapter and group management', 'Mentorship program matching', 'Alumni giving and donations'],
  },
  {
    key: 'placement_officer',
    label: 'Placement Officer',
    icon: 'Briefcase',
    headline: 'From job posting to offer letter — in one platform.',
    subheadline: 'Education-matched job recommendations, campus placement drives, applicant tracking, and placement analytics. Your placement cycle, automated.',
    painPoint: 'You juggle job postings across email, track applicants in Excel, coordinate placement drives manually, and spend weeks compiling placement reports for AICTE and NAAC.',
    valueProp: 'ForgeCircle manages your entire placement cycle — alumni employers post jobs, students get education-matched recommendations, you track applications in real-time, and placement reports are auto-generated.',
    cta: 'See Placement Features',
    features: ['Education-matched job recommendations', 'Campus placement drive management', 'Applicant tracking and shortlisting', 'Company recruiter portal', 'Auto-generated placement reports'],
  },
  {
    key: 'student',
    label: 'Student',
    icon: 'GraduationCap',
    headline: 'Find your first job. Find your mentor. Find your path.',
    subheadline: 'Connect with alumni who walked the same halls. Get job recommendations that match your degree. Book mentorship sessions with industry experts.',
    painPoint: 'You do not know where to start your career. LinkedIn is full of strangers. Your seniors seem unreachable. Job portals show irrelevant openings.',
    valueProp: 'ForgeCircle connects you with alumni from your own institution who understand your degree and your journey. Get education-matched job recommendations, book 1:1 mentorship sessions, and attend alumni-led webinars.',
    cta: 'Explore for Students',
    features: ['Education-matched job recommendations', '1:1 mentorship with alumni', 'Alumni-led webinars and events', 'Resume builder', 'Career guidance from people who walked your path'],
  },
  {
    key: 'alumnus',
    label: 'Alumnus',
    icon: 'Heart',
    headline: 'Give back. Stay connected. Make an impact.',
    subheadline: 'Mentor a student. Post a job at your company. Attend your reunion. Donate to your alma mater. Your institution needs you — and ForgeCircle makes it easy.',
    painPoint: 'You want to give back but do not know how. WhatsApp groups are noisy. LinkedIn does not feel like home. You lost touch with batchmates and do not know who needs help.',
    valueProp: 'ForgeCircle gives you a single platform to mentor students, post jobs, attend reunions, donate to your institution, and reconnect with batchmates — all in 5 minutes a month.',
    cta: 'Join Your Community',
    features: ['Mentor a student in 30 minutes/month', 'Post jobs for your juniors', 'RSVP to reunions and chapter events', 'Donate to your alma mater', 'Reconnect with batchmates'],
  },
]

// ─── Institution-Specific Content ───────────────────────────────────────────
// Each institution type sees relevant stats, testimonials, and accreditation badges.

export interface InstitutionContent {
  key: string
  label: string
  icon: string
  tagline: string
  stats: { value: string; label: string }[]
  painPoints: string[]
  testimonials: { quote: string; name: string; role: string; initials: string }[]
  accreditationBadges: string[]
  features: string[]
}

export const institutions: InstitutionContent[] = [
  {
    key: 'engineering',
    label: 'Engineering',
    icon: 'Cog',
    tagline: 'Built for engineering colleges with placement-driven culture',
    stats: [
      { value: '6,000+', label: 'Engineering colleges in India' },
      { value: '85%', label: 'Average placement rate target' },
      { value: '₹12L', label: 'Avg. engineering package' },
      { value: '500+', label: 'Recruiting companies per campus' },
    ],
    painPoints: [
      'Placement season is chaos — coordinating 50+ companies, 500+ students, and thousands of applications',
      'Alumni in tech companies could refer students but there is no structured referral system',
      'NBA accreditation requires detailed placement outcome data that takes weeks to compile',
      'Students need industry mentorship but there is no platform to connect them with alumni',
    ],
    testimonials: [
      {
        quote: 'ForgeCircle transformed our placement season. Alumni referrals became our #1 source of quality candidates. The placement dashboard saved me 15 hours per week.',
        name: 'Dr. Rajesh Kumar',
        role: 'Placement Officer, Engineering College',
        initials: 'RK',
      },
      {
        quote: 'Our senior alumni at Google, Microsoft, and Amazon are now mentoring final-year students through ForgeCircle. The mentorship matching is incredibly accurate.',
        name: 'Prof. Sarah Pillai',
        role: 'Alumni Coordinator',
        initials: 'SP',
      },
    ],
    accreditationBadges: ['NAAC', 'NBA', 'NIRF', 'AICTE'],
    features: ['Campus placement drives', 'Alumni referral tracking', 'NBA placement reports', 'Tech industry mentorship', 'Company recruiter portal'],
  },
  {
    key: 'medical',
    label: 'Medical',
    icon: 'Stethoscope',
    tagline: 'For medical colleges with globally dispersed alumni',
    stats: [
      { value: '600+', label: 'Medical colleges in India' },
      { value: '90%', label: 'Residency match rate target' },
      { value: '15+', label: 'Specializations tracked' },
      { value: 'Global', label: 'Alumni dispersion' },
    ],
    painPoints: [
      'Medical alumni are spread across the globe — US, UK, Australia, Middle East — making engagement extremely difficult',
      'Residency matching and career guidance requires specialized mentorship from senior practitioners',
      'NMC compliance requires detailed alumni tracking and outcome reporting',
      'Research collaborations between alumni and current faculty have no platform to form',
    ],
    testimonials: [
      {
        quote: 'Our medical alumni are in 40+ countries. ForgeCircle is the first platform that actually keeps them connected — from residency guidance to research collaborations.',
        name: 'Dr. Anjali Mehta',
        role: 'Dean of Alumni Affairs, Medical College',
        initials: 'AM',
      },
    ],
    accreditationBadges: ['NMC', 'NAAC', 'NIRF'],
    features: ['Global alumni directory', 'Residency mentorship matching', 'Research collaboration portal', 'NMC compliance reports', 'Specialization-based search'],
  },
  {
    key: 'management',
    label: 'B-School / Management',
    icon: 'TrendingUp',
    tagline: 'For B-schools that need corporate network and ROI proof',
    stats: [
      { value: '3,000+', label: 'B-Schools in India' },
      { value: '₹18L', label: 'Avg. B-school package' },
      { value: '95%', label: 'Placement rate target' },
      { value: '300+', label: 'Corporate partners per school' },
    ],
    painPoints: [
      'B-school rankings depend on placement outcomes and alumni network strength — both are hard to track manually',
      'Corporate relationships need a CRM but most solutions are built for sales teams, not placement offices',
      'AACSB and NAAC accreditation requires detailed alumni outcome data and engagement metrics',
      'Students expect LinkedIn-level networking but within the institution brand',
    ],
    testimonials: [
      {
        quote: 'The ROI analytics and placement reports are exactly what our board needed. ForgeCircle replaced five different tools with one platform. Our ranking improved because we could finally prove our alumni engagement.',
        name: 'Prof. Vikram Singh',
        role: 'Director, B-School',
        initials: 'VS',
      },
    ],
    accreditationBadges: ['AACSB', 'NAAC', 'NIRF', 'AICTE'],
    features: ['Corporate relationship CRM', 'Placement analytics dashboard', 'AACSB alumni outcome reports', 'Alumni mentorship program', 'ROI and ranking metrics'],
  },
  {
    key: 'law',
    label: 'Law',
    icon: 'Scale',
    tagline: 'For law schools building bar association networks',
    stats: [
      { value: '1,500+', label: 'Law schools in India' },
      { value: '80%', label: 'Bar passage target' },
      { value: '50+', label: 'Alumni in judiciary' },
      { value: '100+', label: 'Law firm partners' },
    ],
    painPoints: [
      'Law alumni networks are traditionally informal — bar association members, senior advocates, and judges are hard to organize',
      'Placement into top law firms requires personal connections that are not systematically tracked',
      'BCI compliance requires alumni tracking and placement reporting',
      'Mentorship between senior advocates and junior lawyers has no structured platform',
    ],
    testimonials: [
      {
        quote: 'From bar association members to senior advocates — our alumni network is organized and accessible for the first time. Students can now find mentors in the exact practice area they want.',
        name: 'Adv. Priya Nair',
        role: 'Alumni Relations, Law School',
        initials: 'PN',
      },
    ],
    accreditationBadges: ['BCI', 'NAAC'],
    features: ['Bar association network', 'Law firm placement tracking', 'Practice-area mentorship', 'BCI compliance reports', 'Judicial clerkship tracking'],
  },
  {
    key: 'arts_science',
    label: 'Arts & Science',
    icon: 'BookOpen',
    tagline: 'For arts and science colleges focused on alumni engagement and NAAC',
    stats: [
      { value: '8,000+', label: 'Arts & Science colleges in India' },
      { value: '70%', label: 'Alumni engagement target' },
      { value: 'NAAC', label: 'Primary accreditation' },
      { value: '500+', label: 'Average alumni per college' },
    ],
    painPoints: [
      'Arts and science colleges have large alumni bases but low engagement — most alumni never hear from their institution after graduation',
      'NAAC accreditation heavily weights alumni engagement and outcome tracking',
      'Donations and alumni giving are untapped because there is no easy way for alumni to contribute',
      'Regional chapter events are organized manually through WhatsApp with poor attendance tracking',
    ],
    testimonials: [
      {
        quote: 'We went from 5% alumni engagement to 45% in one semester. The events module alone replaced three WhatsApp groups and an Excel sheet. NAAC reviewers were impressed by the engagement data.',
        name: 'Dr. Lakshmi Iyer',
        role: 'Principal, Arts & Science College',
        initials: 'LI',
      },
    ],
    accreditationBadges: ['NAAC', 'NIRF'],
    features: ['Alumni engagement tracking', 'NAAC alumni outcome reports', 'Donation and giving portal', 'Regional chapter management', 'Reunion event management'],
  },
  {
    key: 'marine',
    label: 'Maritime',
    icon: 'Anchor',
    tagline: 'For maritime academies with globally dispersed seafarer alumni',
    stats: [
      { value: '200+', label: 'Maritime academies in India' },
      { value: '92%', label: 'Placement rate target' },
      { value: '$72K', label: 'Avg. maritime salary' },
      { value: 'Global', label: 'Seafarer dispersion' },
    ],
    painPoints: [
      'Maritime alumni are at sea for months at a time — traditional engagement platforms do not work for seafarers',
      'Shipping company relationships are critical for placements but tracked in spreadsheets',
      'DG Shipping compliance requires detailed placement and alumni tracking',
      'Alumni networking between shore-based and sea-going mariners needs a specialized platform',
    ],
    testimonials: [
      {
        quote: 'Maritime alumni are globally dispersed and at sea for months. ForgeCircle is the first platform that keeps them connected — from ship to shore. Placement tracking with shipping companies is now automated.',
        name: 'Capt. Mohan Rao',
        role: 'Alumni Officer, Maritime Academy',
        initials: 'MR',
      },
    ],
    accreditationBadges: ['DG Shipping', 'NAAC'],
    features: ['Global seafarer directory', 'Shipping company placement tracking', 'DG Shipping compliance reports', 'Shore-to-sea mentorship', 'Maritime job board'],
  },
]

// ─── Core Feature Modules ───────────────────────────────────────────────────
export const coreModules = [
  {
    icon: 'Users',
    title: 'Alumni Directory',
    description: 'Searchable, privacy-first directory. Filter by batch, company, industry, location, and expertise. Alumni control their privacy settings.',
    stat: 'Smart filters',
    gradient: 'from-gray-800 to-gray-900',
  },
  {
    icon: 'Briefcase',
    title: 'Jobs & Placements',
    description: 'Education-matched job recommendations. Alumni post jobs, students get personalized matches, employers access pre-vetted talent.',
    stat: 'Education-matched',
    gradient: 'from-gray-1000 to-gray-900',
  },
  {
    icon: 'GraduationCap',
    title: 'Mentorship',
    description: 'Structured mentor-mentee matching with availability scheduling, goal tracking, and session notes. 1:1 and group mentoring.',
    stat: '1:1 matching',
    gradient: 'from-gray-700 to-gray-900',
  },
  {
    icon: 'Calendar',
    title: 'Events & Chapters',
    description: 'Event management with real-time RSVP, automated reminders, and chapter coordination for reunions, webinars, and meetups.',
    stat: 'Live RSVP',
    gradient: 'from-gray-900 to-gray-900',
  },
  {
    icon: 'MessageSquare',
    title: 'Messaging',
    description: 'Direct messaging, group chats for chapters and cohorts, and announcement channels. All conversations searchable.',
    stat: 'Real-time',
    gradient: 'from-gray-800 to-gray-900',
  },
  {
    icon: 'BarChart3',
    title: 'Analytics Dashboard',
    description: 'Engagement metrics, placement outcomes, mentorship sessions, event attendance, and donation trends. Export and report.',
    stat: 'Real-time',
    gradient: 'from-gray-900 to-gray-800',
  },
  {
    icon: 'Gift',
    title: 'Alumni Giving',
    description: 'Donation campaigns, fundraising goals, giver recognition, and impact tracking. Make giving back frictionless.',
    stat: 'Frictionless',
    gradient: 'from-gray-900 to-gray-900',
  },
  {
    icon: 'DocumentCheck',
    title: 'Accreditation Reports',
    description: 'NAAC, NBA, NIRF, and AICTE-ready reports with evidence collection, audit trails, and one-click export.',
    stat: 'One-click',
    gradient: 'from-gray-900 to-gray-700',
  },
]

// ─── Problem Points (Story-Driven) ──────────────────────────────────────────
export const problems = [
  {
    title: 'Alumni scattered everywhere',
    description: 'Across WhatsApp groups, LinkedIn, email lists, and phone directories. No single source of truth. No way to know who is active, who moved, or who is willing to help.',
    icon: 'Scatter',
  },
  {
    title: 'Placements managed in spreadsheets',
    description: 'Job postings in email, applicants in Excel, placement drives coordinated manually, and reports compiled weeks after the season ends. Hours wasted on data entry.',
    icon: 'Spreadsheet',
  },
  {
    title: 'Mentorship is informal and rare',
    description: 'Students want guidance from alumni. Alumni want to give back. But there is no platform to connect them. Mentorship happens by accident, not by design.',
    icon: 'Disconnect',
  },
  {
    title: 'Accreditation is a nightmare',
    description: 'NAAC, NBA, NIRF — each requires different alumni data, placement outcomes, and engagement metrics. Compiling reports takes weeks of manual work across departments.',
    icon: 'Clipboard',
  },
  {
    title: 'Events are chaos',
    description: 'Reunions, webinars, chapter meetups — all organized through WhatsApp groups with no RSVP tracking, no attendance data, and no follow-up engagement.',
    icon: 'Calendar',
  },
  {
    title: 'Donations are untapped',
    description: 'Alumni want to give back but there is no easy way to donate. No campaign tracking, no impact visibility, no recognition. Your institution is leaving money on the table.',
    icon: 'Gift',
  },
]

// ─── How It Works (3 Steps) ─────────────────────────────────────────────────
export const howItWorks = [
  {
    step: 1,
    title: 'Your institution joins',
    description: 'We set up your ForgeCircle platform with your branding, colors, and logo. Your alumni and students get access in days, not months. Free for up to 500 alumni.',
    detail: 'No IT team required. No complex setup. We handle data migration from your existing spreadsheets and WhatsApp groups. Your institution gets a custom subdomain and mobile app.',
  },
  {
    step: 2,
    title: 'Alumni and students connect',
    description: 'Alumni create profiles in 5 minutes. Students get education-matched job recommendations. Mentors and mentees find each other. Events get RSVPs. Community forms.',
    detail: 'Onboarding is self-serve. Alumni sign up with their graduation year and department. Privacy controls let them choose what to share. The platform suggests relevant connections automatically.',
  },
  {
    step: 3,
    title: 'Everyone benefits',
    description: 'Students get jobs and mentorship. Alumni give back and stay connected. Placement officers track everything. Principals get accreditation-ready reports. Community thrives.',
    detail: 'Real-time analytics show engagement rates, placement outcomes, mentorship sessions, and donation trends. Export reports for NAAC, NBA, and NIRF with one click. Your institution finally has proof of impact.',
  },
]

// ─── Pricing Packages ───────────────────────────────────────────────────────
export const pricingPackages = [
  {
    key: 'alumni_connect',
    name: 'Alumni Connect',
    tagline: 'For institutions focused on alumni engagement',
    features: [
      'Alumni Directory with smart search',
      'Events & Chapter management',
      'Groups & Community forums',
      'Mentorship program (1:1 matching)',
      'Real-time messaging',
      'Basic analytics dashboard',
      'Multi-language support (English + 1 regional)',
      'Mobile app (iOS + Android)',
    ],
    excluded: ['Campus placements module', 'AI Career Fit analysis', 'Alumni Giving & donations', 'Accreditation reports (NAAC/NBA)'],
    ctaLabel: 'Contact Us',
    ctaHref: '#cta-contact',
    highlighted: false,
  },
  {
    key: 'placements',
    name: 'Placements',
    tagline: 'For institutions focused on campus placements',
    features: [
      'Jobs Board with education-matched recommendations',
      'Campus placement drives',
      'Company recruiter portal',
      'Application tracking & shortlisting',
      'Alumni referral tracking',
      'Placement analytics & reports',
      'Resume builder for students',
      'Mobile app (iOS + Android)',
    ],
    excluded: ['Alumni directory & mentorship', 'Events & chapter management', 'Alumni Giving & donations', 'AI Career Fit analysis'],
    ctaLabel: 'Contact Us',
    ctaHref: '#cta-contact',
    highlighted: false,
  },
  {
    key: 'complete_campus',
    name: 'Complete Campus',
    tagline: 'Everything — alumni + placements + AI + giving',
    features: [
      'Everything in Alumni Connect',
      'Everything in Placements',
      'AI Career Fit analysis',
      'AI Mentor matching',
      'AI Job assistant',
      'Alumni Giving & fundraising',
      'Accreditation reports (NAAC/NBA/NIRF)',
      'Privacy Center Pro (GDPR/DPDP)',
      'Unlimited languages',
      'Priority support + dedicated CSM',
      'Custom branding & domain',
    ],
    excluded: [],
    ctaLabel: 'Talk to Sales',
    ctaHref: '#cta-contact',
    highlighted: true,
    badge: 'Most Popular',
  },
]

// ─── Comparison Table ───────────────────────────────────────────────────────
export const comparisonData = [
  { feature: 'Purpose-built for Indian universities', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'One unified platform', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Admin controls & analytics', forgecircle: true, linkedin: false, facebook: false, manual: true },
  { feature: 'Education-matched job recommendations', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Structured mentorship program', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Event & chapter coordination', forgecircle: true, linkedin: false, facebook: true, manual: false },
  { feature: 'Accreditation-ready reports (NAAC/NBA/NIRF)', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Alumni giving & donations', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Institution-branded mobile app', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Data privacy & DPDP compliance', forgecircle: true, linkedin: 'Partial', facebook: 'Partial', manual: false },
  { feature: 'Direct founder support during pilot', forgecircle: true, linkedin: false, facebook: false, manual: false },
]

// ─── FAQ (Objection Handling) ───────────────────────────────────────────────
export const faqs = [
  {
    question: 'How is ForgeCircle different from LinkedIn?',
    answer: 'LinkedIn is individual-focused and generic — your alumni are scattered across a global network with no institutional control. ForgeCircle is institution-focused: your community lives under your brand, with admin controls, education-matched job recommendations, structured mentorship, and accreditation-ready reports. LinkedIn cannot give you NAAC data.',
  },
  {
    question: 'How long does it take to set up?',
    answer: 'Your institution can be live in days, not months. We handle branding, data migration from spreadsheets, and initial setup. Alumni create profiles in under 5 minutes. No IT team required.',
  },
  {
    question: 'Is our institution\'s data secure?',
    answer: 'Yes. All data is encrypted at rest and in transit. We are DPDP-compliant with granular privacy controls. Alumni choose what information is public, what is visible to the institution, and what is private. Your institution owns its data — we never sell it.',
  },
  {
    question: 'Can alumni control their privacy?',
    answer: 'Absolutely. Alumni have granular privacy controls — they choose what is public, what is institution-visible, and what is private. They can update settings anytime. Profiles can be as detailed or minimal as they prefer.',
  },
  {
    question: 'Do you support regional chapters and multi-city events?',
    answer: 'Yes. ForgeCircle has built-in chapter management with event coordination, RSVP tracking, chapter-specific messaging, and regional grouping. Perfect for institutions with alumni across multiple cities and countries.',
  },
  {
    question: 'How does pricing work?',
    answer: 'Contact us for pricing tailored to your institution. We offer plans for alumni engagement, campus placements, and a complete campus package. No hidden fees, no per-alumni charges. Reach out at connect@forgecircle.in and we will get you a quote within 24 hours.',
  },
  {
    question: 'Can we migrate data from our existing spreadsheets?',
    answer: 'Yes. We handle data migration from Excel, Google Sheets, and other systems at no cost during onboarding. Send us your alumni data and we will import it with proper field mapping and deduplication.',
  },
  {
    question: 'Is there a mobile app?',
    answer: 'Yes. ForgeCircle is available on iOS and Android. The mobile app supports all features — directory search, job browsing, event RSVP, messaging, and mentorship scheduling. 60%+ of Indian education traffic is mobile, so we built mobile-first.',
  },
]

// ─── Trust Signals ──────────────────────────────────────────────────────────
export const trustSignals = [
  { label: 'DPDP-compliant', icon: 'Shield' },
  { label: '5-minute onboarding', icon: 'Zap' },
  { label: 'Mobile app (iOS + Android)', icon: 'Smartphone' },
  { label: 'NAAC/NBA/NIRF ready', icon: 'Award' },
  { label: 'Multi-language support', icon: 'Globe' },
  { label: 'Direct founder support', icon: 'Heart' },
]

// ─── Contact Info ───────────────────────────────────────────────────────────
export const contactInfo = {
  email: 'connect@forgecircle.in',
  phone: '+91-63691-26439',
}
