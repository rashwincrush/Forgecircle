/**
 * Institute landing page data — maps packages to feature sections.
 * Used by InstituteLandingPage to dynamically render feature sections
 * based on the institute's active package.
 */

import {
  UserGroupIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  CalendarIcon,
  ChatBubbleLeftRightIcon,
  ChartBarIcon,
  HeartIcon,
  ShieldCheckIcon,
  SparklesIcon,
  NewspaperIcon,
  BuildingOffice2Icon,
  GiftIcon,
  DocumentCheckIcon,
  GlobeAltIcon,
} from '@heroicons/react/24/outline';

// ─── Feature section definitions ────────────────────────────────────────────
// Each section maps to a feature_key from package_features.
// Only sections whose feature_key is in the institute's package will render.

export const FEATURE_SECTIONS = [
  {
    featureKey: 'directory_enabled',
    icon: UserGroupIcon,
    title: 'Alumni Directory',
    description: 'A searchable, privacy-first directory that keeps every batch connected. Filter by graduation year, company, industry, location, and expertise.',
    gradient: 'from-violet-500 to-purple-600',
    module: 'directory',
  },
  {
    featureKey: 'jobs_enabled',
    icon: BriefcaseIcon,
    title: 'Jobs & Opportunities',
    description: 'Education-matched job recommendations connect students with opportunities from alumni employers. Alumni post jobs; students get personalized recommendations.',
    gradient: 'from-teal-500 to-teal-600',
    module: 'jobs',
  },
  {
    featureKey: 'mentorship_enabled',
    icon: AcademicCapIcon,
    title: 'Mentorship Program',
    description: 'Structured mentor-mentee matching with availability scheduling, goal tracking, and session notes. Perfect for career guidance and professional development.',
    gradient: 'from-teal-400 to-teal-600',
    module: 'mentorship',
  },
  {
    featureKey: 'events_enabled',
    icon: CalendarIcon,
    title: 'Events & Chapters',
    description: 'Event management with real-time RSVP, automated reminders, and seamless organization for reunions, webinars, and regional chapter meetups.',
    gradient: 'from-emerald-500 to-teal-600',
    module: 'events',
  },
  {
    featureKey: 'groups_enabled',
    icon: UserGroupIcon,
    title: 'Groups & Communities',
    description: 'Create groups for batches, departments, special interest communities, and regional chapters. Threaded discussions with moderation tools.',
    gradient: 'from-blue-500 to-indigo-600',
    module: 'groups',
  },
  {
    featureKey: 'messaging_enabled',
    icon: ChatBubbleLeftRightIcon,
    title: 'Real-Time Messaging',
    description: 'Direct messaging, group chats for chapters and cohorts, and announcement channels. All conversations are searchable with read receipts.',
    gradient: 'from-slate-500 to-slate-600',
    module: 'messaging',
  },
  {
    featureKey: 'news_enabled',
    icon: NewspaperIcon,
    title: 'News & Updates',
    description: 'Institution-wide news feed with announcements, achievements, and stories. Keep your community informed about campus developments and alumni successes.',
    gradient: 'from-rose-500 to-pink-600',
    module: 'news',
  },
  {
    featureKey: 'companies_enabled',
    icon: BuildingOffice2Icon,
    title: 'Company Portal',
    description: 'Dedicated portal for recruiters and companies to post jobs, track applications, and manage campus engagement. Build lasting industry partnerships.',
    gradient: 'from-slate-500 to-gray-700',
    module: 'companies',
  },
  {
    featureKey: 'placements_enabled',
    icon: ChartBarIcon,
    title: 'Campus Placements',
    description: 'End-to-end placement management — drive scheduling, applicant tracking, offer management, and placement analytics with NAAC/NIRF-ready reports.',
    gradient: 'from-teal-600 to-emerald-700',
    module: 'placement',
  },
  {
    featureKey: 'outcome_evidence_center_enabled',
    icon: DocumentCheckIcon,
    title: 'Outcome Evidence Center',
    description: 'Collect, verify, and showcase placement outcomes and alumni achievements. NAAC/NBA accreditation-ready evidence with audit trails.',
    gradient: 'from-indigo-500 to-blue-700',
    module: 'outcome_evidence',
  },
  {
    featureKey: 'privacy_center_enabled',
    icon: ShieldCheckIcon,
    title: 'Privacy Center',
    description: 'GDPR/DPDP-compliant privacy controls. Data export, deletion requests, consent management, and breach response workflow.',
    gradient: 'from-gray-600 to-slate-800',
    module: 'privacy_center',
  },
];

// ─── Package display configs ────────────────────────────────────────────────
export const PACKAGE_CONFIG = {
  alumni_connect: {
    name: 'Alumni Connect',
    tagline: 'Alumni Engagement Platform',
    heroHeadline: 'Your Alumni Community, Unified.',
    heroSub: 'Connect your alumni with a purpose-built platform for mentorship, events, networking, and engagement.',
    accentColor: '#475569',
  },
  placements: {
    name: 'Placements',
    tagline: 'Campus Placement Platform',
    heroHeadline: 'Placements, Reimagined.',
    heroSub: 'From job postings to offer letters — manage your entire placement cycle with education-matched recommendations and real-time analytics.',
    accentColor: '#0f172a',
  },
  complete_campus: {
    name: 'Complete Campus',
    tagline: 'Alumni + Placements + AI',
    heroHeadline: 'One Platform. Complete Campus.',
    heroSub: 'Everything your institution needs — alumni engagement, campus placements, mentorship, AI-powered career guidance, and accreditation-ready analytics.',
    accentColor: '#475569',
  },
};

// ─── Discipline content overrides ───────────────────────────────────────────
// Template pack discipline → discipline-specific content for the landing page.

export const DISCIPLINE_CONTENT = {
  engineering: {
    heroBadge: 'Engineering Alumni Network',
    heroMessage: 'Engineering Excellence, Global Innovation',
    stats: [
      { value: '10K+', label: 'Engineering Alumni' },
      { value: '500+', label: 'Recruiting Companies' },
      { value: '85%', label: 'Placement Rate' },
      { value: '₹12L', label: 'Avg. Package' },
    ],
    testimonials: [
      {
        quote: 'ForgeCircle transformed how we connect with our engineering alumni. Job referrals from alumni have become our #1 placement source.',
        name: 'Dr. Rajesh Kumar',
        role: 'Placement Officer, Engineering College',
        initials: 'RK',
      },
      {
        quote: 'The mentorship matching is incredible. Our senior alumni in tech companies are now guiding students through their final-year projects.',
        name: 'Prof. Sarah Pillai',
        role: 'Alumni Coordinator',
        initials: 'SP',
      },
    ],
    accreditationBadges: ['NAAC', 'NBA', 'NIRF'],
  },
  medical: {
    heroBadge: 'Medical Alumni Network',
    heroMessage: 'Healing Hands, Global Impact',
    stats: [
      { value: '5K+', label: 'Medical Alumni' },
      { value: '200+', label: 'Hospital Partners' },
      { value: '90%', label: 'Residency Match' },
      { value: '15+', label: 'Specializations' },
    ],
    testimonials: [
      {
        quote: 'Our medical alumni are spread across the globe. ForgeCircle helps us maintain that connection — from residency matching to research collaborations.',
        name: 'Dr. Anjali Mehta',
        role: 'Dean of Alumni Affairs, Medical College',
        initials: 'AM',
      },
    ],
    accreditationBadges: ['NMC', 'NAAC', 'NIRF'],
  },
  management: {
    heroBadge: 'Management Alumni Network',
    heroMessage: 'Building Leaders, Shaping Futures',
    stats: [
      { value: '8K+', label: 'B-School Alumni' },
      { value: '300+', label: 'Corporate Partners' },
      { value: '₹18L', label: 'Avg. Package' },
      { value: '95%', label: 'Placement Rate' },
    ],
    testimonials: [
      {
        quote: 'The ROI analytics and placement reports are exactly what our board needed. ForgeCircle replaced five different tools with one platform.',
        name: 'Prof. Vikram Singh',
        role: 'Director, B-School',
        initials: 'VS',
      },
    ],
    accreditationBadges: ['AACSB', 'NAAC', 'NIRF'],
  },
  law: {
    heroBadge: 'Law Alumni Network',
    heroMessage: 'Justice, Leadership, Legacy',
    stats: [
      { value: '3K+', label: 'Law Alumni' },
      { value: '100+', label: 'Law Firms' },
      { value: '80%', label: 'Bar Passage' },
      { value: '50+', label: 'Judges' },
    ],
    testimonials: [
      {
        quote: 'From bar association members to senior advocates — our alumni network is now organized and accessible for the first time.',
        name: 'Adv. Priya Nair',
        role: 'Alumni Relations, Law School',
        initials: 'PN',
      },
    ],
    accreditationBadges: ['BCI', 'NAAC'],
  },
  marine: {
    heroBadge: 'Maritime Alumni Network',
    heroMessage: 'Navigating Excellence, Global Maritime',
    stats: [
      { value: '2K+', label: 'Maritime Alumni' },
      { value: '80+', label: 'Shipping Companies' },
      { value: '92%', label: 'Placement Rate' },
      { value: '$72K', label: 'Avg. Salary' },
    ],
    testimonials: [
      {
        quote: 'Maritime alumni are globally dispersed. ForgeCircle keeps our sea-going and shore-based alumni connected like never before.',
        name: 'Capt. Mohan Rao',
        role: 'Alumni Officer, Maritime Academy',
        initials: 'MR',
      },
    ],
    accreditationBadges: ['DG Shipping', 'NAAC'],
  },
  generic: {
    heroBadge: 'Alumni Network',
    heroMessage: 'A Legacy of Learning',
    stats: [
      { value: '5K+', label: 'Alumni' },
      { value: '200+', label: 'Recruiting Partners' },
      { value: '85%', label: 'Engagement Rate' },
      { value: '24h', label: 'Support Response' },
    ],
    testimonials: [
      {
        quote: 'ForgeCircle replaced our spreadsheets and WhatsApp groups with a real platform. The analytics alone saved us 10+ hours per week.',
        name: 'Alumni Relations Officer',
        role: 'Pilot Institution Partner',
        initials: 'AO',
      },
    ],
    accreditationBadges: ['NAAC'],
  },
};

// ─── Helper: get features for a package ─────────────────────────────────────
/**
 * Given a set of feature keys (from the institute's package),
 * returns the matching feature sections to display on the landing page.
 */
export function getFeatureSections(activeFeatureKeys) {
  if (!activeFeatureKeys || activeFeatureKeys.length === 0) {
    // Default: show all sections (for preview/demo)
    return FEATURE_SECTIONS;
  }
  return FEATURE_SECTIONS.filter((section) =>
    activeFeatureKeys.includes(section.featureKey)
  );
}

// ─── Helper: get discipline content ─────────────────────────────────────────
export function getDisciplineContent(discipline) {
  return DISCIPLINE_CONTENT[discipline] || DISCIPLINE_CONTENT.generic;
}

// ─── Helper: get package config ─────────────────────────────────────────────
export function getPackageConfig(packageKey) {
  return PACKAGE_CONFIG[packageKey] || PACKAGE_CONFIG.alumni_connect;
}

// ─── Landing page story → feature key mapping ──────────────────────────────
// Maps base_story from tenant_landing_pages to the feature keys that should render.
export const LANDING_PAGE_STORY_FEATURES = {
  alumni_connect: [
    'directory_enabled',
    'mentorship_enabled',
    'events_enabled',
    'groups_enabled',
    'messaging_enabled',
    'news_enabled',
  ],
  placements: [
    'jobs_enabled',
    'companies_enabled',
    'placements_enabled',
    'outcome_evidence_center_enabled',
    'messaging_enabled',
    'news_enabled',
  ],
  complete_campus: [
    'directory_enabled',
    'jobs_enabled',
    'mentorship_enabled',
    'events_enabled',
    'groups_enabled',
    'messaging_enabled',
    'news_enabled',
    'companies_enabled',
    'placements_enabled',
    'outcome_evidence_center_enabled',
    'privacy_center_enabled',
  ],
};

// ─── Landing page industry → discipline content key ─────────────────────────
// Maps industry from tenant_landing_pages to the discipline content key used
// by getDisciplineContent(). 'university' maps to 'generic'.
export const LANDING_PAGE_INDUSTRY_TO_DISCIPLINE = {
  medical: 'medical',
  engineering: 'engineering',
  management: 'management',
  law: 'law',
  design: 'design',
  maritime: 'marine',
  marine: 'marine',
  university: 'generic',
  generic: 'generic',
};

// ─── Landing page visual style → theme config ───────────────────────────────
export const LANDING_PAGE_VISUAL_STYLES = {
  clean_clinical: { theme: 'light', bgClass: 'bg-white', textClass: 'text-gray-900' },
  warm_narrative: { theme: 'light', bgClass: 'bg-amber-50', textClass: 'text-gray-900' },
  modern_tech: { theme: 'dark', bgClass: 'bg-slate-900', textClass: 'text-white' },
  bold_immersive: { theme: 'dark', bgClass: 'bg-indigo-950', textClass: 'text-white' },
  sophisticated_corporate: { theme: 'light', bgClass: 'bg-slate-50', textClass: 'text-gray-900' },
  formal_classic: { theme: 'light', bgClass: 'bg-stone-50', textClass: 'text-gray-900' },
};

// ─── Helper: get story feature keys ─────────────────────────────────────────
export function getStoryFeatureKeys(baseStory) {
  return LANDING_PAGE_STORY_FEATURES[baseStory] || LANDING_PAGE_STORY_FEATURES.alumni_connect;
}

// ─── Helper: get industry discipline ────────────────────────────────────────
export function getIndustryDiscipline(industry) {
  return LANDING_PAGE_INDUSTRY_TO_DISCIPLINE[industry] || 'generic';
}

// ─── Helper: get visual style config ────────────────────────────────────────
export function getVisualStyleConfig(visualStyle) {
  return LANDING_PAGE_VISUAL_STYLES[visualStyle] || LANDING_PAGE_VISUAL_STYLES.warm_narrative;
}

// ─── Section name → feature key mapping ────────────────────────────────────
// Maps landing page section names (from section_config in DB) to the feature keys
// that should render when the section is enabled.
// Sections not in this map are structural (hero, footer, stats) and always render.
export const SECTION_TO_FEATURE_KEYS = {
  directory: ['directory_enabled'],
  mentorship: ['mentorship_enabled'],
  events: ['events_enabled'],
  groups: ['groups_enabled'],
  messaging: ['messaging_enabled'],
  news: ['news_enabled'],
  jobs: ['jobs_enabled'],
  companies: ['companies_enabled'],
  placements: ['placements_enabled'],
  placement_highlights: ['placements_enabled'],
  outcome_evidence: ['outcome_evidence_center_enabled'],
  privacy_center: ['privacy_center_enabled'],
  alumni_student_mentorship: ['mentorship_enabled'],
  for_recruiters: ['jobs_enabled', 'companies_enabled'],
  industry_partnerships: ['companies_enabled'],
  active_jobs: ['jobs_enabled'],
  for_students: ['jobs_enabled', 'placements_enabled'],
  top_recruiters: ['companies_enabled'],
  placement_stats: ['placements_enabled'],
  placement_process: ['placements_enabled'],
  placement_reports: ['placements_enabled', 'outcome_evidence_center_enabled'],
  sector_breakdown: ['placements_enabled'],
  success_stories: ['outcome_evidence_center_enabled'],
  dual_registration: ['directory_enabled'],
  institution_overview: [],
  chapters: ['groups_enabled'],
  giving_back: [],
  accreditation: [],
  distinguished_alumni: ['directory_enabled'],
  alumni_stories: ['directory_enabled'],
};

// ─── Helper: filter feature keys by section_config ─────────────────────────
// Given a base story's feature keys and a section_config map (section → boolean),
// returns only the feature keys whose corresponding section is enabled.
// If section_config is empty/missing, returns the original feature keys unchanged.
// If a feature key's section is NOT in section_config at all, it is kept by default
// (backward compatible — only explicitly disabled sections filter out features).
export function filterFeatureKeysBySectionConfig(featureKeys, sectionConfig) {
  if (!sectionConfig || Object.keys(sectionConfig).length === 0) {
    return featureKeys;
  }

  // Build a set of feature keys that are explicitly disabled by section_config.
  // A section disables a feature key only when it's set to false.
  const disabledFeatureKeys = new Set();

  Object.entries(sectionConfig).forEach(([section, enabled]) => {
    if (enabled === false || enabled === 'false') {
      const keys = SECTION_TO_FEATURE_KEYS[section];
      if (keys && keys.length > 0) {
        keys.forEach((k) => disabledFeatureKeys.add(k));
      }
    }
  });

  // If no sections are explicitly disabled, return original keys unchanged
  if (disabledFeatureKeys.size === 0) {
    return featureKeys;
  }

  // Filter out only explicitly disabled feature keys
  return featureKeys.filter((k) => !disabledFeatureKeys.has(k));
}

// ─── Helper: check if a section should render ───────────────────────────────
// Returns true if section_config is missing (legacy mode) or if the section
// is explicitly enabled in section_config.
export function shouldRenderSection(sectionConfig, sectionName) {
  if (!sectionConfig || Object.keys(sectionConfig).length === 0) return true;
  const val = sectionConfig[sectionName];
  return val === true || val === 'true' || val === undefined;
}
