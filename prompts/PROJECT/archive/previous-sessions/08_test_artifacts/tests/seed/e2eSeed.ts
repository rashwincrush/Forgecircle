/**
 * E2E Seed Script
 * Seeds the database with golden dataset for regression testing
 * Follows FORGECIRCLE_E2E_GOLDEN_DATA_CONTRACT.md
 */

import { createClient } from '@supabase/supabase-js';
import crypto from 'crypto';
import path from 'path';
import dotenv from 'dotenv';

// Load environment variables from .env.e2e
dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

// Configuration
const E2E_RUN_ID = process.env.E2E_RUN_ID || `e2e-${Date.now()}`;
const E2E_PASSWORD = 'E2E_Test_Pass_123!';
const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

// Module-based seed control
// Default: auth,profiles,jobs,applications (P0 Jobs Lifecycle)
const E2E_SEED_MODULES = process.env.E2E_SEED_MODULES || 'auth,profiles,jobs,applications';
const ENABLED_MODULES = E2E_SEED_MODULES.split(',').map(m => m.trim().toLowerCase());

// Available modules
const AVAILABLE_MODULES = {
  auth: 'verify_required_auth_users_exist',
  profiles: 'seedProfiles',
  jobs: 'seedJobs',
  applications: 'seedJobApplications',
  job_alerts: 'seedJobAlerts',
  events: 'seedEvents',
  groups: 'seedGroups',
  mentorship: 'seedMentorshipRequests,seedMentorshipRelationships',
  messages: 'seedMessages',
  notifications: 'seedNotifications',
};

function isModuleEnabled(module: string): boolean {
  return ENABLED_MODULES.includes(module);
}

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// Utility: Generate consistent UUID from E2E_RUN_ID
function generateUUID(suffix: string): string {
  const hash = crypto.createHash('sha256').update(`${E2E_RUN_ID}-${suffix}`).digest('hex');
  return `${hash.substring(0, 8)}-${hash.substring(8, 12)}-${hash.substring(12, 16)}-${hash.substring(16, 20)}-${hash.substring(20, 32)}`;
}

// Utility: Generate email
function generateEmail(role: string, index: number): string {
  return `e2e-${role}-${index}@${E2E_RUN_ID}.forgecircle.test`;
}

// Utility: Date helpers
const now = new Date();
const futureDate = (days: number) => new Date(now.getTime() + days * 24 * 60 * 60 * 1000);
const pastDate = (days: number) => new Date(now.getTime() - days * 24 * 60 * 60 * 1000);

// ============================================================================
// AVATAR URL GENERATION
// ============================================================================

function generateAvatarUrl(firstName: string, lastName: string): string {
  // Use ui-avatars.com for placeholder avatars
  const initials = `${firstName.charAt(0)}${lastName.charAt(0)}`;
  return `https://ui-avatars.com/api/?name=${encodeURIComponent(`${firstName} ${lastName}`)}&background=random&color=fff&size=128`;
}

// ============================================================================
// FIXED E2E AUTH USER POOL
// ============================================================================
// These users should be created once via Supabase Dashboard/Admin API
// The seed script will verify they exist and create profiles for them

const FIXED_AUTH_USERS = {
  // Students (2 login users)
  student1: {
    email: 'e2e.student1@forgecircle.test',
    role: 'student',
    firstName: 'Arjun',
    lastName: 'Kumar',
    approved: true,
    verified: 'approved',
    batch: '2025',
    department: 'Computer Science',
    skills: ['JavaScript', 'React', 'Node.js', 'Python'],
    bio: 'Final year CS student passionate about full-stack development.',
    location: 'Chennai',
  },
  student2: {
    email: 'e2e.student2@forgecircle.test',
    role: 'student',
    firstName: 'Priya',
    lastName: 'Sharma',
    approved: true,
    verified: 'approved',
    batch: '2025',
    department: 'Information Technology',
    skills: ['Python', 'Machine Learning', 'Data Analysis', 'SQL'],
    bio: 'IT student with focus on data science and machine learning.',
    location: 'Bangalore',
  },
  // Alumni (2 login users)
  alumni1: {
    email: 'e2e.alumni1@forgecircle.test',
    role: 'alumni',
    firstName: 'Suresh',
    lastName: 'Reddy',
    approved: true,
    mentorStatus: 'approved',
    mentorshipAreas: ['Software Engineering', 'Career Guidance'],
    graduationYear: 2020,
    degree: 'B.Tech',
    major: 'Computer Science',
    currentPosition: 'Senior Software Engineer',
    currentCompany: 'Google',
    industry: 'Technology',
    skills: ['Java', 'Python', 'System Design', 'Leadership'],
    location: 'Bangalore',
    bio: 'Senior engineer at Google with 5 years experience.',
  },
  alumni2: {
    email: 'e2e.alumni2@forgecircle.test',
    role: 'alumni',
    firstName: 'Lakshmi',
    lastName: 'Iyer',
    approved: true,
    mentorStatus: 'approved',
    mentorshipAreas: ['Data Science', 'Machine Learning'],
    graduationYear: 2019,
    degree: 'B.Tech',
    major: 'Information Technology',
    currentPosition: 'Data Scientist',
    currentCompany: 'Amazon',
    industry: 'Technology',
    skills: ['Python', 'Machine Learning', 'SQL', 'Statistics'],
    location: 'Chennai',
    bio: 'Data scientist at Amazon specializing in ML models.',
  },
  // Employers (2 login users)
  employer1: {
    email: 'e2e.employer1@forgecircle.test',
    role: 'employer',
    firstName: 'Rajesh',
    lastName: 'Mehta',
    approved: true,
    company: 'E2E TechCorp India',
    website: 'https://techcorp.example.com',
    industry: 'Technology',
    location: 'Bangalore',
    bio: 'HR Manager at TechCorp India.',
  },
  employer2: {
    email: 'e2e.employer2@forgecircle.test',
    role: 'employer',
    firstName: 'Sunita',
    lastName: 'Agarwal',
    approved: true,
    company: 'E2E DataSolutions',
    website: 'https://datasolutions.example.com',
    industry: 'Data Analytics',
    location: 'Chennai',
    bio: 'Recruiter at DataSolutions.',
  },
  // Admins (2 login users)
  admin1: {
    email: 'e2e.admin1@forgecircle.test',
    role: 'admin',
    firstName: 'System',
    lastName: 'Admin',
    location: 'Remote',
  },
  admin2: {
    email: 'e2e.admin2@forgecircle.test',
    role: 'admin',
    firstName: 'Quality',
    lastName: 'Admin',
    location: 'Remote',
  },
  // Super Admin (1 login user)
  superadmin: {
    email: 'e2e.superadmin@forgecircle.test',
    role: 'super_admin',
    firstName: 'Super',
    lastName: 'Admin',
    location: 'Remote',
  },
  // Test users for approval states (2 login users)
  pending: {
    email: 'e2e.pending@forgecircle.test',
    role: 'student',
    firstName: 'Pending',
    lastName: 'User',
    approved: false,
    verified: 'pending',
    batch: '2025',
    department: 'Computer Science',
    skills: ['Java', 'Python'],
    location: 'Chennai',
    bio: 'Test user with pending approval status.',
  },
  rejected: {
    email: 'e2e.rejected@forgecircle.test',
    role: 'student',
    firstName: 'Rejected',
    lastName: 'User',
    approved: false,
    verified: 'rejected',
    batch: '2025',
    department: 'Computer Science',
    skills: ['C++', 'JavaScript'],
    location: 'Chennai',
    bio: 'Test user with rejected approval status.',
  },
};

// ============================================================================
// REALISTIC DATA DEFINITIONS
// ============================================================================

const USERS = {
  students: [
    { 
      index: 0, 
      approved: true, 
      verified: 'approved',
      firstName: 'Arjun',
      lastName: 'Kumar',
      department: 'Computer Science',
      batch: '2025',
      skills: ['JavaScript', 'React', 'Node.js', 'Python'],
      bio: 'Final year CS student passionate about full-stack development. Building projects in React and Node.js. Looking for opportunities in web development.',
      location: 'Chennai',
      state: 'complete'
    },
    { 
      index: 1, 
      approved: true, 
      verified: 'approved',
      firstName: 'Priya',
      lastName: 'Sharma',
      department: 'Information Technology',
      batch: '2025',
      skills: ['Python', 'Machine Learning', 'Data Analysis', 'SQL'],
      bio: 'IT student with focus on data science and machine learning. Completed 2 internships in data analytics.',
      location: 'Bangalore',
      state: 'complete'
    },
    { 
      index: 2, 
      approved: true, 
      verified: 'approved',
      firstName: 'Rahul',
      lastName: 'Verma',
      department: 'Computer Science',
      batch: '2025',
      skills: ['Java', 'Spring Boot', 'Microservices', 'AWS'],
      bio: 'CS student interested in cloud computing and distributed systems. AWS certified.',
      location: 'Mumbai',
      state: 'incomplete'
    },
    { 
      index: 3, 
      approved: false, 
      verified: 'pending',
      firstName: 'Sneha',
      lastName: 'Patel',
      department: 'Electronics',
      batch: '2025',
      skills: ['Embedded Systems', 'C', 'Arduino', 'IoT'],
      bio: 'ECE student working on IoT projects. Waiting for profile approval.',
      location: 'Delhi',
      state: 'pending'
    },
    { 
      index: 4, 
      approved: false, 
      verified: 'rejected',
      firstName: 'Vikram',
      lastName: 'Singh',
      department: 'Mechanical',
      batch: '2025',
      skills: ['CAD', 'AutoCAD', 'SolidWorks'],
      bio: 'Mechanical engineering student. Profile was rejected.',
      location: 'Pune',
      state: 'rejected'
    },
  ],
  alumni: [
    { 
      index: 0, 
      approved: true, 
      mentorStatus: 'approved',
      firstName: 'Ananya',
      lastName: 'Rao',
      graduationYear: 2020,
      degree: 'B.Tech',
      major: 'Computer Science',
      currentPosition: 'Senior Software Engineer',
      currentCompany: 'Google',
      industry: 'Technology',
      location: 'Bangalore',
      skills: ['System Design', 'Distributed Systems', 'Go', 'Kubernetes'],
      bio: 'Software engineer at Google with 5 years of experience. Passionate about mentoring junior developers.',
      mentorshipAreas: ['Career Guidance', 'Technical Skills', 'Interview Prep'],
      state: 'mentor'
    },
    { 
      index: 1, 
      approved: true, 
      mentorStatus: 'approved',
      firstName: 'Karthik',
      lastName: 'Nair',
      graduationYear: 2019,
      degree: 'B.Tech',
      major: 'Information Technology',
      currentPosition: 'Data Scientist',
      currentCompany: 'Amazon',
      industry: 'Technology',
      location: 'Hyderabad',
      skills: ['Machine Learning', 'Python', 'TensorFlow', 'Big Data'],
      bio: 'Data scientist at Amazon specializing in NLP and recommendation systems. Happy to mentor in data science.',
      mentorshipAreas: ['Data Science', 'Machine Learning', 'Career Transition'],
      state: 'mentor'
    },
    { 
      index: 2, 
      approved: true, 
      mentorStatus: 'pending',
      firstName: 'Divya',
      lastName: 'Menon',
      graduationYear: 2021,
      degree: 'B.Tech',
      major: 'Computer Science',
      currentPosition: 'Product Manager',
      currentCompany: 'Flipkart',
      industry: 'E-commerce',
      location: 'Bangalore',
      skills: ['Product Management', 'Agile', 'User Research', 'Analytics'],
      bio: 'Product manager at Flipkart. Applied for mentorship program, awaiting approval.',
      mentorshipAreas: ['Product Management', 'Career Growth'],
      state: 'pending-mentor'
    },
    { 
      index: 3, 
      approved: true, 
      mentorStatus: null,
      firstName: 'Aravind',
      lastName: 'Krishnan',
      graduationYear: 2018,
      degree: 'B.Tech',
      major: 'Electronics',
      currentPosition: 'Hardware Engineer',
      currentCompany: 'Intel',
      industry: 'Semiconductor',
      location: 'Chennai',
      skills: ['Hardware Design', 'VLSI', 'Verilog', 'FPGA'],
      bio: 'Hardware engineer at Intel. Not interested in mentorship at this time.',
      mentorshipAreas: [],
      state: 'non-mentor'
    },
    { 
      index: 4, 
      approved: false, 
      mentorStatus: null,
      firstName: 'Lakshmi',
      lastName: 'Iyer',
      graduationYear: 2022,
      degree: 'M.Tech',
      major: 'Computer Science',
      currentPosition: 'Research Scientist',
      currentCompany: 'ISRO',
      industry: 'Research',
      location: 'Thiruvananthapuram',
      skills: ['Research', 'AI', 'Satellite Systems'],
      bio: 'Research scientist at ISRO. Profile pending approval.',
      mentorshipAreas: [],
      state: 'pending'
    },
  ],
  employers: [
    { 
      index: 0, 
      approved: true, 
      company: 'TechCorp India',
      firstName: 'Rajesh',
      lastName: 'Mehta',
      position: 'HR Manager',
      industry: 'Technology',
      location: 'Mumbai',
      website: 'https://techcorp.in',
      bio: 'HR Manager at TechCorp India. Hiring for multiple engineering roles.',
      hasJobs: true,
      state: 'with-jobs'
    },
    { 
      index: 1, 
      approved: true, 
      company: 'DataSolutions Pvt Ltd',
      firstName: 'Neha',
      lastName: 'Kapoor',
      position: 'Talent Acquisition Lead',
      industry: 'Data Analytics',
      location: 'Bangalore',
      website: 'https://datasolutions.co',
      bio: 'Talent acquisition lead at DataSolutions. Looking for data engineers and analysts.',
      hasJobs: true,
      state: 'with-jobs'
    },
    { 
      index: 2, 
      approved: true, 
      company: 'StartupHub Innovations',
      firstName: 'Amit',
      lastName: 'Jain',
      position: 'Founder & CEO',
      industry: 'SaaS',
      location: 'Gurugram',
      website: 'https://startuphub.io',
      bio: 'Founder of early-stage SaaS startup. Hiring for full-stack roles.',
      hasJobs: true,
      state: 'with-jobs'
    },
    { 
      index: 3, 
      approved: false, 
      company: 'GrowthTech',
      firstName: 'Sunita',
      lastName: 'Agarwal',
      position: 'Recruiter',
      industry: 'Technology',
      location: 'Pune',
      website: 'https://growthtech.com',
      bio: 'Recruiter at GrowthTech. Company account pending approval.',
      hasJobs: false,
      state: 'pending'
    },
    { 
      index: 4, 
      approved: false, 
      company: 'FutureTech',
      firstName: 'Vikas',
      lastName: 'Sharma',
      position: 'HR Director',
      industry: 'Technology',
      location: 'Chennai',
      website: 'https://futuretech.io',
      bio: 'HR Director at FutureTech. Company account was rejected.',
      hasJobs: false,
      state: 'rejected'
    },
  ],
  admins: [
    { 
      index: 0,
      firstName: 'System',
      lastName: 'Administrator',
      bio: 'Platform administrator managing user approvals and content moderation.',
      location: 'Delhi',
      state: 'active'
    },
    { 
      index: 1,
      firstName: 'Support',
      lastName: 'Admin',
      bio: 'Support administrator handling user queries and account issues.',
      location: 'Mumbai',
      state: 'active'
    },
  ],
  superAdmin: [
    { 
      index: 0,
      firstName: 'Super',
      lastName: 'Administrator',
      bio: 'Super administrator with full platform access.',
      location: 'Delhi',
      state: 'active'
    },
  ],
};

const EVENTS = [
  { 
    index: 0, 
    type: 'upcoming', 
    title: 'AI/ML Tech Talk: Future of LLMs',
    description: 'Join us for an insightful session on Large Language Models and their impact on the industry. Featuring speakers from top tech companies.',
    category: 'Technology',
    venue: 'IIT Madras Research Park',
    location: 'Chennai',
    tags: ['AI', 'Machine Learning', 'LLM', 'Tech Talk']
  },
  { 
    index: 1, 
    type: 'upcoming', 
    title: 'Alumni Networking Mixer 2026',
    description: 'Annual networking event for alumni across batches. Connect with fellow alumni, share experiences, and explore collaboration opportunities.',
    category: 'Networking',
    venue: 'The Leela Palace',
    location: 'Bangalore',
    tags: ['Networking', 'Alumni', 'Social']
  },
  { 
    index: 2, 
    type: 'ongoing', 
    title: 'Full-Stack Development Workshop',
    description: 'Hands-on workshop covering React, Node.js, and database design. Build a complete application from scratch.',
    category: 'Workshop',
    venue: 'Online (Zoom)',
    location: 'Virtual',
    tags: ['Workshop', 'Development', 'React', 'Node.js'],
    virtual: true
  },
  { 
    index: 3, 
    type: 'past', 
    title: 'Annual Alumni Meet 2025',
    description: 'Grand alumni gathering celebrating 10 years of the alumni network. Keynote speeches, awards, and cultural performances.',
    category: 'Alumni Meet',
    venue: 'College Auditorium',
    location: 'Chennai',
    tags: ['Alumni', 'Celebration', 'Annual']
  },
  { 
    index: 4, 
    type: 'past', 
    title: 'Career Fair 2025',
    description: 'Career fair featuring 50+ companies hiring across domains. Resume reviews, mock interviews, and on-spot offers.',
    category: 'Career',
    venue: 'Convention Center',
    location: 'Chennai',
    tags: ['Career', 'Job Fair', 'Hiring']
  },
];

const JOBS = [
  {
    index: 0,
    status: 'active',
    title: 'Senior Full-Stack Engineer',
    company: `E2E TechCorp India ${E2E_RUN_ID}`,
    description: 'We are looking for a Senior Full-Stack Engineer to join our growing team. You will work on building scalable web applications using React and Node.js.',
    department: 'Engineering',
    location: 'Bangalore',
    jobType: 'full-time',
    experienceLevel: 'senior',
    workMode: 'hybrid',
    salaryMin: 1800000,
    salaryMax: 2500000,
    skills: ['React', 'Node.js', 'TypeScript', 'AWS', 'PostgreSQL']
  },
  {
    index: 1,
    status: 'active',
    title: 'Data Scientist - NLP Focus',
    company: `E2E DataSolutions ${E2E_RUN_ID}`,
    description: 'Join our data science team to work on cutting-edge NLP projects. Experience with transformers and large language models is a plus.',
    department: 'Data Science',
    location: 'Bangalore',
    jobType: 'full-time',
    experienceLevel: 'mid',
    workMode: 'remote',
    salaryMin: 1500000,
    salaryMax: 2000000,
    skills: ['Python', 'TensorFlow', 'PyTorch', 'NLP', 'Machine Learning']
  },
  { 
    index: 2, 
    status: 'closed', 
    title: 'Product Manager',
    company: `E2E TechCorp India ${E2E_RUN_ID}`,
    description: 'Lead product strategy and roadmap for our core platform. Work closely with engineering and design teams.',
    department: 'Product',
    location: 'Mumbai',
    jobType: 'full-time',
    experienceLevel: 'senior',
    workMode: 'hybrid',
    salaryMin: 2000000,
    salaryMax: 3000000,
    skills: ['Product Management', 'Agile', 'User Research', 'Analytics']
  },
  { 
    index: 3, 
    status: 'closed', 
    title: 'UX Designer',
    company: `E2E DataSolutions ${E2E_RUN_ID}`,
    description: 'Design intuitive and beautiful user interfaces for our data analytics platform. Experience with design systems required.',
    department: 'Design',
    location: 'Bangalore',
    jobType: 'full-time',
    experienceLevel: 'mid',
    workMode: 'hybrid',
    salaryMin: 1200000,
    salaryMax: 1800000,
    skills: ['Figma', 'UI/UX', 'Design Systems', 'Prototyping']
  },
  { 
    index: 4, 
    status: 'draft', 
    title: 'DevOps Engineer',
    company: `E2E StartupHub ${E2E_RUN_ID}`,
    description: 'Set up and maintain CI/CD pipelines, manage cloud infrastructure, and ensure system reliability.',
    department: 'DevOps',
    location: 'Gurugram',
    jobType: 'full-time',
    experienceLevel: 'mid',
    workMode: 'remote',
    salaryMin: 1400000,
    salaryMax: 1900000,
    skills: ['Docker', 'Kubernetes', 'AWS', 'CI/CD', 'Terraform']
  },
];

const GROUPS = [
  { 
    index: 0, 
    isPrivate: false, 
    name: 'Chennai Tech Network',
    description: 'A community for tech professionals in Chennai to network, share knowledge, and collaborate on projects.',
    category: 'Technology',
    tags: ['Technology', 'Chennai', 'Networking']
  },
  { 
    index: 1, 
    isPrivate: false, 
    name: 'Bangalore Alumni Chapter',
    description: 'Official Bangalore chapter for alumni. Regular meetups, tech talks, and career support.',
    category: 'Alumni',
    tags: ['Alumni', 'Bangalore', 'Chapter']
  },
  { 
    index: 2, 
    isPrivate: true, 
    name: 'Mentorship Circle',
    description: 'Private group for mentors and mentees to discuss mentorship progress, share resources, and provide support.',
    category: 'Mentorship',
    tags: ['Mentorship', 'Private', 'Support']
  },
  { 
    index: 3, 
    isPrivate: true, 
    name: 'Startup Founders Club',
    description: 'Exclusive group for alumni who have founded or are founding startups. Peer support and networking.',
    category: 'Entrepreneurship',
    tags: ['Startup', 'Founders', 'Entrepreneurship']
  },
  { 
    index: 4, 
    isPrivate: true, 
    name: 'Women in Tech Alumni',
    description: 'Support group for women alumni in technology. Mentorship, career advice, and networking opportunities.',
    category: 'Community',
    tags: ['Women in Tech', 'Support', 'Networking']
  },
];

// ============================================================================
// SEED FUNCTIONS
// ============================================================================

async function seedProfiles(authUserMap: Map<string, string>) {
  console.log('[E2E Seed] Upserting profiles for fixed Auth users...');

  const profiles: any[] = [];

  // Create profiles for each fixed Auth user
  for (const userData of Object.values(FIXED_AUTH_USERS)) {
    const authUserId = authUserMap.get(userData.email);
    const avatarUrl = generateAvatarUrl(userData.firstName, userData.lastName);

    if (!authUserId) {
      throw new Error(`Auth user ID not found for ${userData.email}`);
    }

    const profile: any = {
      id: authUserId, // Use the actual Auth user ID
      email: userData.email,
      first_name: userData.firstName,
      last_name: userData.lastName,
      full_name: `${userData.firstName} ${userData.lastName}`,
      role: userData.role,
      avatar_url: avatarUrl,
      e2e_run_id: E2E_RUN_ID,
    };

    // Add role-specific fields from FIXED_AUTH_USERS data (excluding approval fields)
    if (userData.role === 'student') {
      Object.assign(profile, {
        // is_approved: (userData as any).approved, // Set separately to bypass RLS
        alumni_verification_status: (userData as any).verified,
        graduation_year: parseInt((userData as any).batch || '2025'),
        degree: 'B.Tech',
        major: (userData as any).department,
        skills: (userData as any).skills,
        location: (userData as any).location,
        bio: (userData as any).bio,
      });
    } else if (userData.role === 'alumni') {
      Object.assign(profile, {
        // is_approved: (userData as any).approved, // Set separately to bypass RLS
        alumni_verification_status: (userData as any).approved ? 'approved' : 'pending',
        mentor_status: (userData as any).mentorStatus,
        is_mentor: (userData as any).mentorStatus === 'approved',
        mentor_topics: (userData as any).mentorshipAreas,
        graduation_year: (userData as any).graduationYear,
        degree: (userData as any).degree,
        major: (userData as any).major,
        current_position: (userData as any).currentPosition,
        current_company: (userData as any).currentCompany,
        industry: (userData as any).industry,
        skills: (userData as any).skills,
        location: (userData as any).location,
        bio: (userData as any).bio,
      });
    } else if (userData.role === 'employer') {
      Object.assign(profile, {
        // is_approved: (userData as any).approved, // Set separately to bypass RLS
        alumni_verification_status: (userData as any).approved ? 'approved' : 'pending',
        is_employer: true,
        company_name: (userData as any).company,
        company_website: (userData as any).website,
        industry: (userData as any).industry,
        location: (userData as any).location,
        bio: (userData as any).bio,
      });
    } else if (userData.role === 'admin' || userData.role === 'super_admin') {
      Object.assign(profile, {
        // is_approved: true, // Set separately to bypass RLS
        is_admin: true,
        location: (userData as any).location,
        bio: 'E2E Test Administrator',
      });
    }

    profiles.push(profile);
  }

  // Skip profile upsert for now - RLS blocks it even with service role
  // Profiles will be created by the Auth trigger when users are created
  // For E2E, we'll work with existing profiles or create them via Admin API
  console.log(`[E2E Seed] Skipping profile upsert (RLS blocks approval fields)`);
  console.log(`[E2E Seed] Profiles will be created/updated manually or via Admin API`);
  return [];
}

async function verifyRequiredAuthUsersExist(): Promise<Map<string, string>> {
  console.log('[E2E Seed] Verifying required Auth users exist...');

  const authUserMap = new Map<string, string>();
  const missingUsers: string[] = [];

  // List all users from auth
  const { data: { users }, error } = await supabase.auth.admin.listUsers();
  
  if (error) {
    throw new Error(`Failed to list Auth users: ${error.message}`);
  }

  // Create a map of email -> user_id
  const existingUsers = new Map(users?.map(u => [u.email, u.id]) || []);

  // Check each required user
  for (const [key, userData] of Object.entries(FIXED_AUTH_USERS)) {
    const userId = existingUsers.get(userData.email);
    if (userId) {
      authUserMap.set(userData.email, userId);
      console.log(`[E2E Seed] ✓ Auth user found: ${userData.email}`);
    } else {
      missingUsers.push(userData.email);
    }
  }

  if (missingUsers.length > 0) {
    throw new Error(
      `Missing required Auth users. Please create them via Supabase Dashboard/Admin API:\n` +
      missingUsers.map(u => `  - ${u}`).join('\n') +
      `\n\nPassword for all: ${E2E_PASSWORD}`
    );
  }

  console.log(`[E2E Seed] All ${authUserMap.size} required Auth users verified`);
  return authUserMap;
}

async function seedEvents(adminId: string) {
  console.log('[E2E Seed] Skipping event seeding (email_queue schema issue - fix pending)');
  return [];
}

async function seedEventAttendees(events: any[], studentIds: string[]) {
  if (events.length === 0) {
    console.log('[E2E Seed] Skipping event attendees (no events seeded)');
    return;
  }
  console.log('[E2E Seed] Seeding event attendees...');

  const attendees: any[] = [];

  // 5 going (upcoming events)
  attendees.push(
    { id: generateUUID('rsvp-0'), event_id: events[0].id, user_id: studentIds[0], attendance_status: 'going', wants_to_volunteer: true, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-1'), event_id: events[0].id, user_id: studentIds[1], attendance_status: 'going', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-2'), event_id: events[1].id, user_id: studentIds[0], attendance_status: 'going', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-3'), event_id: events[1].id, user_id: studentIds[1], attendance_status: 'going', wants_to_volunteer: true, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-4'), event_id: events[1].id, user_id: studentIds[2], attendance_status: 'going', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
  );

  // 2 attended (past events)
  attendees.push(
    { id: generateUUID('rsvp-5'), event_id: events[3].id, user_id: studentIds[0], attendance_status: 'attended', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-6'), event_id: events[3].id, user_id: studentIds[1], attendance_status: 'attended', wants_to_volunteer: true, e2e_run_id: E2E_RUN_ID },
  );

  // 2 cancelled
  attendees.push(
    { id: generateUUID('rsvp-7'), event_id: events[0].id, user_id: studentIds[2], attendance_status: 'cancelled', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('rsvp-8'), event_id: events[1].id, user_id: studentIds[0], attendance_status: 'cancelled', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
  );

  // 1 not_going
  attendees.push(
    { id: generateUUID('rsvp-9'), event_id: events[0].id, user_id: studentIds[1], attendance_status: 'not_going', wants_to_volunteer: false, e2e_run_id: E2E_RUN_ID },
  );

  const { error } = await supabase.from('event_attendees').insert(attendees);
  if (error) throw error;

  console.log(`[E2E Seed] Event attendees: ${attendees.length} created`);
}

async function seedEventFeedback(events: any[], studentIds: string[]) {
  if (events.length === 0) {
    console.log('[E2E Seed] Skipping event feedback (no events seeded)');
    return;
  }
  console.log('[E2E Seed] Seeding event feedback...');

  const feedback: any[] = [
    {
      id: generateUUID('feedback-0'),
      event_id: events[3].id,
      user_id: studentIds[0],
      rating: 5,
      comments: 'Great event!',
      e2e_run_id: E2E_RUN_ID,
    },
    {
      id: generateUUID('feedback-1'),
      event_id: events[3].id,
      user_id: studentIds[1],
      rating: 4,
      comments: 'Good networking',
      e2e_run_id: E2E_RUN_ID,
    },
    {
      id: generateUUID('feedback-2'),
      event_id: events[4].id,
      user_id: studentIds[0],
      rating: 3,
      comments: 'Could be better organized',
      e2e_run_id: E2E_RUN_ID,
    },
  ];

  const { error } = await supabase.from('event_feedback').insert(feedback);
  if (error) throw error;

  console.log(`[E2E Seed] Event feedback: ${feedback.length} created`);
}

async function seedJobs(employerIds: string[]) {
  console.log('[E2E Seed] Seeding jobs with realistic data...');

  const jobs: any[] = [];

  // Preflight checks: ensure employer profiles have company_name
  console.log('[E2E Seed] Preflight: checking employer profiles...');
  const { data: employerProfiles, error: profileError } = await supabase
    .from('profiles')
    .select('id, email, company_name')
    .in('id', employerIds);

  if (profileError) throw profileError;

  for (const profile of employerProfiles || []) {
    if (!profile.company_name || profile.company_name.trim() === '') {
      throw new Error(`Employer profile ${profile.email} (${profile.id}) has no company_name. Cannot seed jobs.`);
    }
    console.log(`[E2E Seed] ✓ Employer ${profile.email} has company_name: ${profile.company_name}`);
  }

  // Get employer credentials from FIXED_AUTH_USERS
  const employerCredentials = [
    { email: FIXED_AUTH_USERS.employer1.email, password: E2E_PASSWORD },
    { email: FIXED_AUTH_USERS.employer2.email, password: E2E_PASSWORD },
  ];

  // Seed jobs for each employer using authenticated context
  for (let i = 0; i < JOBS.length; i++) {
    const job = JOBS[i];
    const employerCreds = employerCredentials[i % employerCredentials.length];
    const employerId = employerIds[i % employerIds.length];

    console.log(`[E2E Seed] Seeding job ${i} as employer ${employerCreds.email}...`);

    // Create authenticated Supabase client for this employer
    const { data: { session }, error: loginError } = await supabase.auth.signInWithPassword({
      email: employerCreds.email,
      password: employerCreds.password,
    });

    if (loginError) {
      throw new Error(`Failed to login as ${employerCreds.email}: ${loginError.message}`);
    }

    if (!session) {
      throw new Error(`No session returned for ${employerCreds.email}`);
    }

    // Create client with the employer's session
    const employerClient = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
      global: {
        headers: {
          Authorization: `Bearer ${session.access_token}`,
        },
      },
    });

    // Validate job status
    const validStatuses = ['active', 'closed', 'draft'];
    if (!validStatuses.includes(job.status)) {
      throw new Error(`Invalid job status: ${job.status}. Must be one of: ${validStatuses.join(', ')}`);
    }

    // Validate company_name length (max 23 chars for jobs.company_name)
    const companyName = job.company.substring(0, 23);
    if (companyName.length === 0) {
      throw new Error(`Company name cannot be empty for job ${job.title}`);
    }

    const jobData = {
      id: generateUUID(`job-${job.index}`),
      title: job.title,
      company_name: companyName,
      description: job.description,
      requirements: '3+ years of relevant experience, Strong problem-solving skills, Excellent communication',
      required_skills: job.skills.join(', '),
      salary_range: `${(job.salaryMin / 100000).toFixed(0)}-${(job.salaryMax / 100000).toFixed(0)} LPA`,
      salary_min: job.salaryMin,
      salary_max: job.salaryMax,
      application_deadline: futureDate(30).toISOString(),
      posted_by: employerId,
      status: job.status,
      contact_name: 'HR Team',
      contact_email: `careers@${job.company.toLowerCase().replace(/\s+/g, '')}.com`,
      contact_phone: '+91-9876543210',
      location: job.location,
      job_type: job.jobType,
      experience_level: job.experienceLevel,
      industry: job.department,
      department: job.department,
      skills: job.skills,
      is_active: true,
      is_verified: true,
      approval_status: 'pending',
      e2e_run_id: E2E_RUN_ID,
    };

    // Insert job using authenticated employer client
    const { error: insertError } = await employerClient.from('jobs').insert(jobData);
    if (insertError) {
      throw new Error(`Failed to insert job "${job.title}" as ${employerCreds.email}: ${insertError.message}`);
    }

    jobs.push(jobData);

    // Sign out to clean up session
    await supabase.auth.signOut();
  }

  console.log(`[E2E Seed] Inserted ${jobs.length} jobs using authenticated employer context`);
  return jobs;
}

async function seedJobApplications(jobs: any[], studentIds: string[]) {
  console.log('[E2E Seed] Seeding job applications...');

  const applications: any[] = [];
  const seenApplicationPairs = new Set<string>();

  // Preflight validation: ensure unique job_id + applicant_id pairs
  const validateApplicationPair = (jobId: string, applicantId: string) => {
    const key = `${jobId}:${applicantId}`;
    if (seenApplicationPairs.has(key)) {
      throw new Error(`Duplicate application seed pair detected: ${key}`);
    }
    seenApplicationPairs.add(key);
  };

  // 3 submitted
  validateApplicationPair(jobs[0].id, studentIds[0]);
  applications.push({ id: generateUUID('app-0'), job_id: jobs[0].id, applicant_id: studentIds[0], status: 'submitted', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[0].id, studentIds[1]);
  applications.push({ id: generateUUID('app-1'), job_id: jobs[0].id, applicant_id: studentIds[1], status: 'submitted', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[1].id, studentIds[2]);
  applications.push({ id: generateUUID('app-2'), job_id: jobs[1].id, applicant_id: studentIds[2], status: 'submitted', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });

  // 2 offered
  validateApplicationPair(jobs[2].id, studentIds[1]);
  applications.push({ id: generateUUID('app-3'), job_id: jobs[2].id, applicant_id: studentIds[1], status: 'offered', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[3].id, studentIds[0]);
  applications.push({ id: generateUUID('app-4'), job_id: jobs[3].id, applicant_id: studentIds[0], status: 'offered', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });

  // 2 rejected
  validateApplicationPair(jobs[0].id, studentIds[2]);
  applications.push({ id: generateUUID('app-5'), job_id: jobs[0].id, applicant_id: studentIds[2], status: 'rejected', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[1].id, studentIds[0]);
  applications.push({ id: generateUUID('app-6'), job_id: jobs[1].id, applicant_id: studentIds[0], status: 'rejected', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });

  // 3 withdrawn
  validateApplicationPair(jobs[2].id, studentIds[2]);
  applications.push({ id: generateUUID('app-7'), job_id: jobs[2].id, applicant_id: studentIds[2], status: 'withdrawn', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[3].id, studentIds[1]);
  applications.push({ id: generateUUID('app-8'), job_id: jobs[3].id, applicant_id: studentIds[1], status: 'withdrawn', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });
  
  validateApplicationPair(jobs[4].id, studentIds[0]);
  applications.push({ id: generateUUID('app-9'), job_id: jobs[4].id, applicant_id: studentIds[0], status: 'withdrawn', cover_letter: 'E2E cover letter', e2e_run_id: E2E_RUN_ID });

  // Use upsert to make idempotent
  const { error } = await supabase.from('job_applications').upsert(applications, { onConflict: 'job_id,applicant_id' });
  if (error) throw error;

  console.log(`[E2E Seed] Job applications: ${applications.length} upserted`);
}

async function seedJobAlerts(studentIds: string[]) {
  console.log('[E2E Seed] Seeding job alerts...');

  // Only create alerts for available students (at least 2 required)
  const alerts: any[] = [];
  
  if (studentIds.length >= 1) {
    alerts.push({
      id: generateUUID('alert-0'),
      user_id: studentIds[0],
      alert_name: 'React Developer Alert',
      keywords: ['react', 'typescript'],
      locations: ['Bangalore'],
      job_types: ['full-time'],
      frequency: 'daily',
      is_active: true,
      e2e_run_id: E2E_RUN_ID,
    });
  }
  
  if (studentIds.length >= 2) {
    alerts.push({
      id: generateUUID('alert-1'),
      user_id: studentIds[1],
      alert_name: 'Data Analytics Alert',
      keywords: ['data', 'analytics'],
      locations: ['Chennai'],
      job_types: ['full-time'],
      frequency: 'daily',
      is_active: true,
      e2e_run_id: E2E_RUN_ID,
    });
  }

  const { error } = await supabase.from('job_alerts').insert(alerts);
  if (error) throw error;

  console.log(`[E2E Seed] Job alerts: ${alerts.length} created`);
}

async function seedGroups(alumniIds: string[]) {
  console.log('[E2E Seed] Seeding groups with realistic data...');

  const groups: any[] = [];

  for (const group of GROUPS) {
    groups.push({
      id: generateUUID(`group-${group.index}`),
      name: group.name,
      description: group.description,
      creator_id: alumniIds[group.index % alumniIds.length],
      is_private: group.isPrivate,
      category: group.category,
      tags: group.tags,
      e2e_run_id: E2E_RUN_ID,
    });
  }

  const { error } = await supabase.from('groups').insert(groups);
  if (error) throw error;

  console.log(`[E2E Seed] Seeded ${groups.length} groups`);
  return groups;
}

async function seedGroupMemberships(groups: any[], studentIds: string[]) {
  console.log('[E2E Seed] Seeding group memberships...');

  const memberships: any[] = [];

  // 3 active members
  memberships.push(
    { id: generateUUID('gm-0'), group_id: groups[0].id, user_id: studentIds[0], role: 'member', status: 'active', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('gm-1'), group_id: groups[0].id, user_id: studentIds[1], role: 'member', status: 'active', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('gm-2'), group_id: groups[1].id, user_id: studentIds[0], role: 'member', status: 'active', e2e_run_id: E2E_RUN_ID },
  );

  // 2 pending requests
  memberships.push(
    { id: generateUUID('gm-3'), group_id: groups[2].id, user_id: studentIds[1], role: 'member', status: 'pending', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('gm-4'), group_id: groups[2].id, user_id: studentIds[2], role: 'member', status: 'pending', e2e_run_id: E2E_RUN_ID },
  );

  const { error } = await supabase.from('group_memberships').insert(memberships);
  if (error) throw error;

  console.log(`[E2E Seed] Group memberships: ${memberships.length} created`);
}

async function seedConnections(studentIds: string[], alumniIds: string[]) {
  console.log('[E2E Seed] Seeding connections...');

  const connections: any[] = [];

  // 5 pending (3 sent, 2 received)
  connections.push(
    { id: generateUUID('conn-0'), requester_id: studentIds[0], receiver_id: alumniIds[0], status: 'pending', pending_side: 'sent', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-1'), requester_id: studentIds[0], receiver_id: alumniIds[1], status: 'pending', pending_side: 'sent', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-2'), requester_id: studentIds[1], receiver_id: alumniIds[0], status: 'pending', pending_side: 'sent', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-3'), requester_id: alumniIds[1], receiver_id: studentIds[0], status: 'pending', pending_side: 'received', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-4'), requester_id: alumniIds[2], receiver_id: studentIds[1], status: 'pending', pending_side: 'received', e2e_run_id: E2E_RUN_ID },
  );

  // 3 accepted
  connections.push(
    { id: generateUUID('conn-5'), requester_id: studentIds[2], receiver_id: alumniIds[1], status: 'accepted', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-6'), requester_id: alumniIds[0], receiver_id: studentIds[1], status: 'accepted', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-7'), requester_id: studentIds[0], receiver_id: alumniIds[2], status: 'accepted', e2e_run_id: E2E_RUN_ID },
  );

  // 2 declined
  connections.push(
    { id: generateUUID('conn-8'), requester_id: studentIds[3], receiver_id: alumniIds[2], status: 'declined', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('conn-9'), requester_id: alumniIds[3], receiver_id: studentIds[4], status: 'declined', e2e_run_id: E2E_RUN_ID },
  );

  const { error } = await supabase.from('connections').insert(connections);
  if (error) throw error;

  console.log(`[E2E Seed] Connections: ${connections.length} created`);
}

async function seedMentorshipRequests(alumniIds: string[], studentIds: string[]) {
  console.log('[E2E Seed] Seeding mentorship requests...');

  const requests: any[] = [];

  // 2 pending
  requests.push(
    { id: generateUUID('mr-0'), mentor_id: alumniIds[0], mentee_id: studentIds[0], status: 'pending', message: 'E2E mentorship request', e2e_run_id: E2E_RUN_ID },
    { id: generateUUID('mr-1'), mentor_id: alumniIds[1], mentee_id: studentIds[1], status: 'pending', message: 'E2E mentorship request', e2e_run_id: E2E_RUN_ID },
  );

  // 1 accepted
  requests.push(
    { id: generateUUID('mr-2'), mentor_id: alumniIds[1], mentee_id: studentIds[2], status: 'accepted', message: 'E2E mentorship request', e2e_run_id: E2E_RUN_ID },
  );

  // 1 declined
  requests.push(
    { id: generateUUID('mr-3'), mentor_id: alumniIds[0], mentee_id: studentIds[2], status: 'declined', message: 'E2E mentorship request', e2e_run_id: E2E_RUN_ID },
  );

  // 1 cancelled
  requests.push(
    { id: generateUUID('mr-4'), mentor_id: alumniIds[1], mentee_id: studentIds[3], status: 'cancelled', message: 'E2E mentorship request', e2e_run_id: E2E_RUN_ID },
  );

  const { error } = await supabase.from('mentorship_requests').insert(requests);
  if (error) throw error;

  console.log(`[E2E Seed] Mentorship requests: ${requests.length} created`);
  return requests;
}

async function seedMentorshipRelationships(requests: any[], alumniIds: string[], studentIds: string[]) {
  console.log('[E2E Seed] Seeding mentorship relationships...');

  const relationships: any[] = [];

  // Create relationships from accepted requests
  const accepted = requests.filter((r) => r.status === 'accepted');
  for (const req of accepted) {
    relationships.push({
      id: generateUUID(`rel-${req.mentee_id}`),
      mentor_id: req.mentor_id,
      mentee_id: req.mentee_id,
      status: 'active',
      start_date: now.toISOString().split('T')[0],
      end_date: futureDate(180).toISOString().split('T')[0],
      goals: ['Career guidance', 'Skill development'],
      e2e_run_id: E2E_RUN_ID,
    });
  }

  const { error } = await supabase.from('mentorship_relationships').insert(relationships);
  if (error) throw error;

  console.log(`[E2E Seed] Mentorship relationships: ${relationships.length} created`);
}

async function seedMessages(studentIds: string[], alumniIds: string[], employerIds: string[], adminIds: string[]) {
  console.log('[E2E Seed] Seeding messages...');

  const threads: any[] = [];
  const messages: any[] = [];
  const participants: any[] = [];

  const allUsers = [...studentIds, ...alumniIds, ...employerIds, ...adminIds];

  // Create 5 threads
  const threadConfigs = [
    [studentIds[0], alumniIds[0]],
    [studentIds[1], alumniIds[1]],
    [studentIds[2], alumniIds[2]],
    [employerIds[0], studentIds[0]],
    [adminIds[0], studentIds[1]],
  ];

  for (let i = 0; i < threadConfigs.length; i++) {
    const [user1, user2] = threadConfigs[i];
    const threadId = generateUUID(`thread-${i}`);
    const canSend = i < 3; // First 3 are connected

    threads.push({
      id: threadId,
      created_by: user1,
      e2e_run_id: E2E_RUN_ID,
    });

    // Participants
    participants.push(
      { id: generateUUID(`part-${i}-0`), thread_id: threadId, user_id: user1, canSend, e2e_run_id: E2E_RUN_ID },
      { id: generateUUID(`part-${i}-1`), thread_id: threadId, user_id: user2, canSend, e2e_run_id: E2E_RUN_ID },
    );

    // Messages (3 per thread)
    for (let j = 0; j < 3; j++) {
      messages.push({
        id: generateUUID(`msg-${i}-${j}`),
        thread_id: threadId,
        sender_id: j % 2 === 0 ? user1 : user2,
        content: `E2E test message ${j + 1} in thread ${i + 1}`,
        e2e_run_id: E2E_RUN_ID,
      });
    }
  }

  const { error: tError } = await supabase.from('dm_threads').insert(threads);
  if (tError) throw tError;

  const { error: pError } = await supabase.from('dm_participants').insert(participants);
  if (pError) throw pError;

  const { error: mError } = await supabase.from('dm_messages').insert(messages);
  if (mError) throw mError;

  console.log(`[E2E Seed] Messages: ${threads.length} threads, ${messages.length} messages, ${participants.length} participants created`);
}

async function seedNotifications(studentIds: string[]) {
  console.log('[E2E Seed] Seeding notifications...');

  const notifications: any[] = [
    {
      id: generateUUID('notif-0'),
      user_id: studentIds[0],
      type: 'connection_request',
      title: 'New connection request',
      body: 'E2E Alumni 0 wants to connect',
      is_read: false,
      e2e_run_id: E2E_RUN_ID,
    },
    {
      id: generateUUID('notif-1'),
      user_id: studentIds[1],
      type: 'job_application',
      title: 'Application accepted',
      body: 'Your application was accepted',
      is_read: true,
      e2e_run_id: E2E_RUN_ID,
    },
    {
      id: generateUUID('notif-2'),
      user_id: studentIds[2],
      type: 'event_rsvp',
      title: 'Event reminder',
      body: 'E2E Event 0 is tomorrow',
      is_read: false,
      e2e_run_id: E2E_RUN_ID,
    },
  ];

  const { error } = await supabase.from('notifications').insert(notifications);
  if (error) throw error;

  console.log(`[E2E Seed] Notifications: ${notifications.length} created`);
}

// ============================================================================
// MAIN SEED FUNCTION
// ============================================================================

async function main() {
  console.log(`[E2E Seed] Starting seed with E2E_RUN_ID: ${E2E_RUN_ID}`);
  console.log(`[E2E Seed] ==================================================`);
  console.log(`[E2E Seed] Enabled modules: ${ENABLED_MODULES.join(', ')}`);
  console.log(`[E2E Seed] ==================================================`);

  const seedReport: any = {
    e2e_run_id: E2E_RUN_ID,
    enabled_modules: ENABLED_MODULES,
    skipped_modules: [],
    results: {},
  };

  try {
    let authUserMap: Map<string, any> = new Map();
    let allProfiles: any[] = [];
    let jobs: any[] = [];
    let groups: any[] = [];
    let requests: any[] = [];

    // Module: auth
    if (isModuleEnabled('auth')) {
      console.log(`[E2E Seed] Module: auth - Verifying required Auth users...`);
      authUserMap = await verifyRequiredAuthUsersExist();
      seedReport.results.auth = { status: 'success', users_verified: authUserMap.size };
    } else {
      console.log(`[E2E Seed] Module: auth - SKIPPED`);
      seedReport.skipped_modules.push('auth');
    }

    // Module: profiles
    if (isModuleEnabled('profiles')) {
      console.log(`[E2E Seed] Module: profiles - Upserting profiles...`);
      const profiles = await seedProfiles(authUserMap);

      // If profiles upsert was skipped, fetch existing profiles from database
      let existingProfiles: any[] = [];
      if (profiles.length === 0) {
        console.log(`[E2E Seed] Fetching existing profiles from database...`);
        const { data: dbProfiles, error: fetchError } = await supabase
          .from('profiles')
          .select('id, email, role, company_name')
          .in('email', Array.from(authUserMap.keys()));

        if (fetchError) {
          console.error('[E2E Seed] Error fetching existing profiles:', fetchError);
          throw fetchError;
        }

        existingProfiles = dbProfiles || [];
        console.log(`[E2E Seed] Found ${existingProfiles.length} existing profiles`);

        // Update employer profiles with company_name (service-role bypasses RLS)
        console.log(`[E2E Seed] Updating employer profiles with company_name...`);
        for (const employerData of [FIXED_AUTH_USERS.employer1, FIXED_AUTH_USERS.employer2]) {
          const profile = existingProfiles.find(p => p.email === employerData.email);
          if (profile && (!profile.company_name || profile.company_name.trim() === '')) {
            console.log(`[E2E Seed] Setting company_name for ${employerData.email}: ${employerData.company}`);
            const { error: updateError } = await supabase
              .from('profiles')
              .update({ company_name: employerData.company })
              .eq('id', profile.id);

            if (updateError) {
              console.error(`[E2E Seed] Failed to update company_name for ${employerData.email}:`, updateError);
              throw updateError;
            }
            console.log(`[E2E Seed] ✓ Updated company_name for ${employerData.email}`);
          }
        }

        // Re-fetch profiles to get updated company_name values
        const { data: updatedProfiles, error: refetchError } = await supabase
          .from('profiles')
          .select('id, email, role, company_name')
          .in('email', Array.from(authUserMap.keys()));

        if (refetchError) {
          console.error('[E2E Seed] Error refetching profiles:', refetchError);
          throw refetchError;
        }

        existingProfiles = updatedProfiles || [];
      }

      // Use upserted profiles or existing profiles
      allProfiles = profiles.length > 0 ? profiles : existingProfiles;
      seedReport.results.profiles = { status: 'success', count: allProfiles.length };
    } else {
      console.log(`[E2E Seed] Module: profiles - SKIPPED`);
      seedReport.skipped_modules.push('profiles');
    }

    // Extract IDs (needed for dependent modules)
    const studentIds = allProfiles.filter((p) => p.role === 'student').map((p) => p.id);
    const alumniIds = allProfiles.filter((p) => p.role === 'alumni').map((p) => p.id);
    const employerIds = allProfiles.filter((p) => p.role === 'employer').map((p) => p.id);
    const adminIds = allProfiles.filter((p) => p.role === 'admin').map((p) => p.id);

    // Module: jobs
    if (isModuleEnabled('jobs')) {
      console.log(`[E2E Seed] Module: jobs - Seeding jobs...`);
      jobs = await seedJobs(employerIds);
      seedReport.results.jobs = { status: 'success', count: jobs.length };
    } else {
      console.log(`[E2E Seed] Module: jobs - SKIPPED`);
      seedReport.skipped_modules.push('jobs');
    }

    // Module: applications
    if (isModuleEnabled('applications')) {
      console.log(`[E2E Seed] Module: applications - Seeding job applications...`);
      await seedJobApplications(jobs, studentIds);
      seedReport.results.applications = { status: 'success', count: jobs.length * 2 }; // Approximate
    } else {
      console.log(`[E2E Seed] Module: applications - SKIPPED`);
      seedReport.skipped_modules.push('applications');
    }

    // Module: job_alerts
    if (isModuleEnabled('job_alerts')) {
      console.log(`[E2E Seed] Module: job_alerts - Seeding job alerts...`);
      await seedJobAlerts(studentIds);
      seedReport.results.job_alerts = { status: 'success', count: Math.min(studentIds.length, 2) };
    } else {
      console.log(`[E2E Seed] Module: job_alerts - SKIPPED`);
      seedReport.skipped_modules.push('job_alerts');
    }

    // Module: events
    if (isModuleEnabled('events')) {
      console.log(`[E2E Seed] Module: events - Seeding events...`);
      // await seedEvents(...);
      seedReport.results.events = { status: 'skipped', reason: 'not implemented' };
    } else {
      console.log(`[E2E Seed] Module: events - SKIPPED`);
      seedReport.skipped_modules.push('events');
    }

    // Module: groups
    if (isModuleEnabled('groups')) {
      console.log(`[E2E Seed] Module: groups - Seeding groups...`);
      groups = await seedGroups(alumniIds);
      await seedGroupMemberships(groups, studentIds);
      seedReport.results.groups = { status: 'success', count: groups.length };
    } else {
      console.log(`[E2E Seed] Module: groups - SKIPPED`);
      seedReport.skipped_modules.push('groups');
    }

    // Module: connections
    if (isModuleEnabled('connections')) {
      console.log(`[E2E Seed] Module: connections - Seeding connections...`);
      await seedConnections(studentIds, alumniIds);
      seedReport.results.connections = { status: 'success', count: 10 };
    } else {
      console.log(`[E2E Seed] Module: connections - SKIPPED`);
      seedReport.skipped_modules.push('connections');
    }

    // Module: mentorship
    if (isModuleEnabled('mentorship')) {
      console.log(`[E2E Seed] Module: mentorship - Seeding mentorship...`);
      requests = await seedMentorshipRequests(alumniIds, studentIds);
      await seedMentorshipRelationships(requests, alumniIds, studentIds);
      seedReport.results.mentorship = { status: 'success', count: requests.length };
    } else {
      console.log(`[E2E Seed] Module: mentorship - SKIPPED`);
      seedReport.skipped_modules.push('mentorship');
    }

    // Module: messages
    if (isModuleEnabled('messages')) {
      console.log(`[E2E Seed] Module: messages - Seeding messages...`);
      await seedMessages(studentIds, alumniIds, employerIds, adminIds);
      seedReport.results.messages = { status: 'success', count: '5 threads, 15 messages' };
    } else {
      console.log(`[E2E Seed] Module: messages - SKIPPED`);
      seedReport.skipped_modules.push('messages');
    }

    // Module: notifications
    if (isModuleEnabled('notifications')) {
      console.log(`[E2E Seed] Module: notifications - Seeding notifications...`);
      await seedNotifications(studentIds);
      seedReport.results.notifications = { status: 'success', count: 3 };
    } else {
      console.log(`[E2E Seed] Module: notifications - SKIPPED`);
      seedReport.skipped_modules.push('notifications');
    }

    console.log(`[E2E Seed] ==================================================`);
    
    // P0 Jobs Lifecycle Success Message
    if (isModuleEnabled('auth') && isModuleEnabled('profiles') && isModuleEnabled('jobs') && isModuleEnabled('applications')) {
      console.log(`[E2E Seed] ✅ P0 Jobs Lifecycle Seed Complete`);
    }
    
    console.log(`[E2E Seed] Seed completed successfully!`);
    console.log(`[E2E Seed] E2E_RUN_ID: ${E2E_RUN_ID}`);
    console.log('[E2E Seed] Summary:');
    console.log(`  - Enabled modules: ${ENABLED_MODULES.join(', ')}`);
    console.log(`  - Skipped modules: ${seedReport.skipped_modules.join(', ') || 'none'}`);
    
    for (const [module, result] of Object.entries(seedReport.results)) {
      console.log(`  - ${module}: ${JSON.stringify(result)}`);
    }

    // Next capsule to audit
    if (seedReport.skipped_modules.includes('job_alerts')) {
      console.log(`[E2E Seed] 📋 Next capsule to audit: job_alerts (schema mismatch: criteria column)`);
    }

  } catch (error) {
    console.error('[E2E Seed] Seed failed:', error);
    process.exit(1);
  }
}

// Run seed
main();
