/**
 * Shared institute landing page data.
 * All 4 templates pull from this single source of truth.
 * Each template can override messaging angles via the `messaging` field below.
 */

import {
  Briefcase,
  Users,
  Calendar,
  Search,
  MessageSquare,
  BarChart3,
  GraduationCap,
  Heart,
  TrendingUp,
  Shield,
  Zap,
  Globe,
  Award,
  Target,
  Rocket,
} from 'lucide-react'

// ─── Core Features ────────────────────────────────────────────────────────
export const features = [
  {
    icon: Briefcase,
    title: 'Jobs Portal',
    short: 'Education-matched job recommendations',
    description:
      'Education-matched job recommendations connect students with opportunities from alumni employers. Alumni post jobs directly; students get personalized recommendations based on degree and department. AI Career Fit analysis available on Enterprise plans.',
    details:
      'Our education-matching algorithm pairs students with jobs that fit their degree level and department — no setup required. Alumni can post jobs, students get personalized recommendations, and employers access pre-vetted talent from your institution.',
    gradient: 'from-teal-500 to-teal-600',
    stat: 'Education-matched',
  },
  {
    icon: Users,
    title: 'Mentorship Network',
    short: 'Structured mentor-mentee matching',
    description:
      'Connect mentors with mentees through a structured program with availability scheduling, goal tracking, and session notes.',
    details:
      'Mentors set availability, mentees book sessions, and the system tracks progress. Features include goal setting, session notes, and impact metrics. Perfect for career guidance, industry insights, and professional development.',
    gradient: 'from-teal-400 to-teal-600',
    stat: '1:1 matching',
  },
  {
    icon: Calendar,
    title: 'Events & Chapters',
    short: 'Regional chapter coordination',
    description:
      'Event management with real-time RSVP, automated reminders, and seamless organization for reunions, webinars, and meetups.',
    details:
      'Chapter leaders create and manage events, alumni RSVP with one click, and organizers get real-time attendance tracking. Supports webinars, reunions, networking sessions, and chapter meetups.',
    gradient: 'from-emerald-500 to-teal-600',
    stat: 'Live RSVP',
  },
  {
    icon: Search,
    title: 'Alumni Directory',
    short: 'Searchable verified profiles',
    description:
      'Searchable profiles with professional networking features — filter by batch, company, industry, location, and expertise.',
    details:
      'Advanced search filters allow users to find alumni by graduation year, company, industry, location, and expertise. Privacy controls let alumni choose what information to share.',
    gradient: 'from-violet-500 to-purple-600',
    stat: 'Smart filters',
  },
  {
    icon: MessageSquare,
    title: 'Real-Time Messaging',
    short: 'Thread-based conversations',
    description:
      'Connect instantly with thread-based conversations, file sharing, and group messaging for chapters and cohorts.',
    details:
      'Direct messaging between alumni, group chats for chapters and cohorts, and announcement channels for institutional updates. All conversations are searchable with read receipts.',
    gradient: 'from-amber-500 to-orange-600',
    stat: 'Instant',
  },
  {
    icon: BarChart3,
    title: 'Admin Dashboard',
    short: 'Engagement analytics & insights',
    description:
      'Full visibility into engagement metrics — track placements, mentorship sessions, event attendance, and donation trends.',
    details:
      'Comprehensive analytics on engagement rates, event attendance, mentorship sessions, job placements, and donation trends. Export reports, set custom KPIs, and get actionable insights.',
    gradient: 'from-rose-500 to-pink-600',
    stat: 'Real-time',
  },
] as const

// ─── Stats ────────────────────────────────────────────────────────────────
export const stats = [
  { value: 6, suffix: '', label: 'Core Modules', sublabel: 'Jobs, mentorship, events, directory, messaging, analytics' },
  { value: 15000, suffix: '+', label: 'Indian Institutions', sublabel: 'Potential reach across higher education' },
  { value: 5, suffix: ' min', label: 'Onboarding Time', sublabel: 'From sign-up to active profile' },
  { value: 24, suffix: ' hr', label: 'Support Response', sublabel: 'Direct founder access during pilot' },
] as const

// ─── Problem Points ───────────────────────────────────────────────────────
export const problems = [
  'Alumni scattered across different cities, platforms, and time zones',
  'No unified platform to connect students with alumni mentors',
  'Missed job opportunities from alumni employers',
  'Fragmented event management across regional chapters',
  'Lost donation potential due to lack of engagement',
  'Manual spreadsheets and WhatsApp groups instead of real infrastructure',
] as const

export const impacts = [
  'Students miss out on mentorship from successful alumni',
  'Placement rates suffer without alumni referrals',
  'Regional chapters operate in silos, reducing impact',
  'Institution loses connection with its most valuable asset',
  'Research collaborations and networking opportunities are lost',
  'NAAC accreditation reporting becomes a manual nightmare',
] as const

// ─── How It Works Steps ───────────────────────────────────────────────────
export const steps = [
  {
    icon: GraduationCap,
    title: 'Alumni Sign Up & Create Profile',
    description: 'One login for all features. Alumni create searchable profiles in under 5 minutes.',
    details:
      'Simple onboarding takes less than 5 minutes. Alumni add graduation year, current company, skills, and expertise. Privacy controls let them choose what to share publicly.',
  },
  {
    icon: Users,
    title: 'Connect & Engage',
    description: 'Find mentors, mentees, jobs, events, and build your network with real-time notifications.',
    details:
      'Search for mentors in your industry, discover job opportunities from alumni employers, RSVP to chapter events, and connect with fellow alumni across India. The platform suggests relevant connections based on your profile.',
  },
  {
    icon: TrendingUp,
    title: 'Drive Impact',
    description: 'Track jobs placed, mentorship relationships, events attended, and alumni giving — all in one dashboard.',
    details:
      'Track your contributions: mentorship sessions completed, jobs posted, events attended, and donations made. See the collective impact of your alumni community on student success and institutional growth.',
  },
] as const

// ─── Testimonials ─────────────────────────────────────────────────────────
export const testimonials = [
  {
    quote:
      'Forgecircle unified what used to be five different tools — our alumni directory, job board, mentorship program, event RSVPs, and messaging. One platform, one login, one community.',
    name: 'Pilot Institution Partner',
    role: 'Alumni Relations Officer',
    initials: 'PI',
  },
  {
    quote:
      'The education-matched job portal is a game changer. Students get recommendations that actually fit their degree, and alumni employers get pre-vetted talent from their own institution.',
    name: 'Placement Coordinator',
    role: 'Career Services',
    initials: 'PC',
  },
  {
    quote:
      'We went from WhatsApp groups and Excel sheets to a real platform with analytics. The admin dashboard alone saved us 10+ hours per week of manual reporting.',
    name: 'Admin User',
    role: 'Alumni Office',
    initials: 'AU',
  },
] as const

// ─── Comparison Data ──────────────────────────────────────────────────────
export const comparisons = [
  { feature: 'Purpose-built for universities', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'One unified platform', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Real-time engagement tracking', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Admin tools included', forgecircle: true, linkedin: false, facebook: false, manual: true },
  { feature: 'India-specific features', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Pilot deployment with launch partner', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Direct founder support', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Job portal with education-matched recommendations', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'AI Career Fit analysis (Enterprise)', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Mentorship program management', forgecircle: true, linkedin: false, facebook: false, manual: false },
  { feature: 'Event & chapter coordination', forgecircle: true, linkedin: false, facebook: true, manual: false },
] as const

// ─── Advantages ───────────────────────────────────────────────────────────
export const advantages = [
  {
    icon: Shield,
    title: 'Institution-Focused',
    description:
      "Unlike LinkedIn which is individual-focused, Forgecircle is built around your institution's brand and community identity.",
  },
  {
    icon: Globe,
    title: 'Unified Ecosystem',
    description:
      'One platform for jobs, mentorship, events, directory, and messaging. No more juggling multiple tools and systems.',
  },
  {
    icon: BarChart3,
    title: 'Admin Control',
    description:
      'Full visibility and control over your alumni community. Track engagement, manage content, and measure impact.',
  },
  {
    icon: Target,
    title: 'India-Ready',
    description:
      'Designed for Indian universities with regional chapters, local compliance, and India-based support.',
  },
  {
    icon: Rocket,
    title: 'Pilot Stage',
    description:
      'Currently piloting with a launch partner institution. Early partners get hands-on implementation support and shape the product roadmap.',
  },
  {
    icon: Heart,
    title: 'Direct Support',
    description:
      'Personalized onboarding with direct founder access. Email and phone support during pilot stage, with response within 24 hours.',
  },
] as const

// ─── FAQ ──────────────────────────────────────────────────────────────────
export const faqs = [
  {
    question: 'What is Forgecircle?',
    answer:
      'Forgecircle is a unified alumni engagement platform built specifically for Indian universities. It combines a jobs portal, mentorship network, events management, alumni directory, real-time messaging, and admin analytics into one platform.',
  },
  {
    question: 'How is Forgecircle different from LinkedIn?',
    answer:
      'LinkedIn is individual-focused and generic. Forgecircle is institution-focused and purpose-built for universities. Your alumni community lives under your brand, with admin controls, education-matched job recommendations, and structured mentorship — none of which LinkedIn offers.',
  },
  {
    question: 'How long does it take to set up?',
    answer:
      'Alumni can create profiles in under 5 minutes. Institutional setup is handled by our team with direct founder support during the pilot program. Most institutions are fully onboarded within 1-2 weeks.',
  },
  {
    question: 'Is Forgecircle free?',
    answer:
      'The core platform — alumni directory, messaging, events, and job portal with education-matched recommendations — is available during the pilot program. AI Career Fit analysis and advanced analytics are available on Enterprise plans.',
  },
  {
    question: 'Can alumni control their privacy?',
    answer:
      'Yes. Alumni have granular privacy controls — they choose what information is public, what is visible to their institution, and what is private. Profiles can be as detailed or as minimal as they prefer.',
  },
  {
    question: 'Do you support regional chapters?',
    answer:
      'Yes. Forgecircle has built-in chapter management with event coordination, RSVP tracking, and chapter-specific messaging. Perfect for institutions with alumni across multiple cities and countries.',
  },
  {
    question: 'How do I get started?',
    answer:
      'Schedule a 20-minute demo with our team. We will walk you through the platform, discuss your institution\u2019s needs, and set up a pilot deployment with direct founder support.',
  },
] as const

// ─── CTA Options ──────────────────────────────────────────────────────────
export const ctaOptions = [
  {
    id: 'demo' as const,
    icon: Calendar,
    title: 'Schedule Demo',
    desc: "20-minute walkthrough. See a launch partner's implementation. Ask questions.",
    gradient: 'from-teal-500 to-teal-600',
  },
  {
    id: 'casestudy' as const,
    icon: GraduationCap,
    title: 'Download Case Study',
    desc: 'Full case study PDF. Metrics and results. Stakeholder quotes.',
    gradient: 'from-teal-400 to-teal-600',
  },
  {
    id: 'contact' as const,
    icon: MessageSquare,
    title: 'Talk to Our Team',
    desc: 'No commitment. Understand your needs. Custom implementation discussion.',
    gradient: 'from-emerald-500 to-teal-600',
  },
] as const

// ─── Template Metadata ────────────────────────────────────────────────────
export interface TemplateMeta {
  slug: string
  name: string
  tagline: string
  description: string
  messaging: {
    heroHeadline: string
    heroHighlight: string
    heroSub: string
    angle: string
  }
  accent: string
  preview: {
    bg: string
    card: string
    text: string
  }
}

export const templates: TemplateMeta[] = [
  {
    slug: 'corporate',
    name: 'Corporate Trust',
    tagline: 'Data-driven. Professional. Credible.',
    description:
      'Clean, professional design with large stats, comparison tables, and accreditation-style trust signals. Best for conservative institutions who need to see proof before committing.',
    messaging: {
      heroHeadline: 'Measure What Matters.',
      heroHighlight: 'Proven ROI for Alumni Engagement.',
      heroSub:
        'Every feature tracked. Every metric reported. Forgecircle gives your institution the data to prove alumni engagement impact — from placement rates to mentorship hours.',
      angle: 'ROI & metrics focus',
    },
    accent: '#0D9488',
    preview: { bg: '#ffffff', card: '#f0fdfa', text: '#0f766e' },
  },
  {
    slug: 'storytelling',
    name: 'Emotional Storytelling',
    tagline: 'Warm. Narrative. Human.',
    description:
      'Narrative-driven design with scroll-driven campus journey, full-bleed sections, and testimonials front and center. Best for institutions that sell on community and belonging.',
    messaging: {
      heroHeadline: 'Every Alumnus Has a Story.',
      heroHighlight: 'Yours Starts Here.',
      heroSub:
        'From first day to first job to giving back — Forgecircle weaves your alumni into a single, living community. Because alumni are not data points. They are people who came home.',
      angle: 'Community & belonging focus',
    },
    accent: '#F59E0B',
    preview: { bg: '#fef3c7', card: '#fffbeb', text: '#92400e' },
  },
  {
    slug: 'modern-saas',
    name: 'Modern SaaS',
    tagline: 'Product-focused. Interactive. Bold.',
    description:
      'Dark hero with product mockups, interactive feature cards, and tier comparison. Best for tech-forward institutions who want to see the product before they commit.',
    messaging: {
      heroHeadline: 'The Alumni Platform.',
      heroHighlight: 'Built Like the Best SaaS.',
      heroSub:
        'Six modules. One login. Zero spreadsheets. Forgecircle is the product your alumni office has been waiting for — designed, engineered, and supported like a modern SaaS company.',
      angle: 'Product & features focus',
    },
    accent: '#14B8A6',
    preview: { bg: '#111B2E', card: '#1e293b', text: '#14B8A6' },
  },
  {
    slug: 'immersive',
    name: 'Bold Immersive',
    tagline: 'Full-screen. Animated. Unforgettable.',
    description:
      'Full-screen visuals with bold typography, animated counters, parallax scrolling, and an immersive experience. Best for institutions that want to stand out and appeal to younger audiences.',
    messaging: {
      heroHeadline: 'The Future of Alumni.',
      heroHighlight: 'Is Here.',
      heroSub:
        'Bold. Immersive. Alive. Forgecircle reimagines what an alumni community can be — not a database, but a living, breathing network that moves at the speed of your ambition.',
      angle: 'Future & innovation focus',
    },
    accent: '#6366F1',
    preview: { bg: '#0f0a1e', card: '#1e1b4b', text: '#818cf8' },
  },
]

// ─── Trust Badges ─────────────────────────────────────────────────────────
export const trustBadges = [
  { icon: Shield, label: 'Institution-owned data' },
  { icon: Zap, label: '5-minute onboarding' },
  { icon: Award, label: 'Pilot-tested' },
  { icon: Heart, label: 'Direct founder support' },
] as const

// ─── Pricing Packages ─────────────────────────────────────────────────────
export interface PricingPackage {
  key: string
  name: string
  tagline: string
  features: string[]
  excluded: string[]
  ctaLabel: string
  ctaHref: string
  highlighted: boolean
  badge?: string
}

export const pricingPackages: PricingPackage[] = [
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
    excluded: [
      'Campus placements module',
      'AI Career Fit analysis',
      'Alumni Giving & donations',
      'Accreditation reports (NAAC/NBA)',
    ],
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
    excluded: [
      'Alumni directory & mentorship',
      'Events & chapter management',
      'Alumni Giving & donations',
      'AI Career Fit analysis',
    ],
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
      'Accreditation reports (NAAC/NBA)',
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

// ─── Add-on Packages ───────────────────────────────────────────────────────
export const addOns = [
  { name: 'AI Features', desc: 'AI Career Fit, mentor match, job assistant' },
  { name: 'Languages', desc: 'Multi-language support for platform UI' },
  { name: 'Alumni Giving', desc: 'Donation campaigns, fundraising, giver recognition' },
  { name: 'Accreditation', desc: 'NAAC/NBA compliance reports & evidence collection' },
  { name: 'Privacy Center Pro', desc: 'GDPR/DPDP breach workflow & advanced privacy controls' },
]

// ─── Contact Info ─────────────────────────────────────────────────────────
export const contactInfo = {
  email: 'connect@forgecircle.in',
  phone: '+91-63691-26439',
  ctaEmailSubject: 'Demo Request — Forgecircle',
} as const
