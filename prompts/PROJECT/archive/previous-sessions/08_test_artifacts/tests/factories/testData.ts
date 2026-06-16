import { faker } from '@faker-js/faker';
import { ulid } from 'ulid';

const E2E_PREFIX = 'E2E_';
const TIMESTAMP = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);

// Global run ID for test isolation - can be set per test suite or worker
let currentRunId: string | null = null;

export function setE2ERunId(runId: string): void {
  currentRunId = runId;
}

export function getE2ERunId(): string {
  if (!currentRunId) {
    // Generate a unique run ID if not set
    currentRunId = `${TIMESTAMP}_${ulid().slice(-8).toLowerCase()}`;
  }
  return currentRunId;
}

function e2eId(customRunId?: string): string {
  const runId = customRunId || getE2ERunId();
  return `${E2E_PREFIX}${runId}_${ulid().slice(-8).toLowerCase()}`;
}

export interface E2EJobData {
  title: string;
  description: string;
  location: string;
  type: string;
  salary: string;
  company: string;
  department?: string;
  experience_level: string;
  skills: string[];
  application_deadline: string;
  remote_allowed: boolean;
  e2e_identifier: string;
}

export interface E2EEventData {
  title: string;
  description: string;
  location: string;
  start_time: string;
  end_time: string;
  max_attendees: number;
  event_type: string;
  virtual: boolean;
  registration_required: boolean;
  e2e_identifier: string;
}

export interface E2EGroupData {
  name: string;
  description: string;
  category: string;
  is_private: boolean;
  group_type: string;
  e2e_identifier: string;
}

export interface E2EProfileData {
  first_name: string;
  last_name: string;
  bio: string;
  graduation_year: number;
  degree: string;
  major: string;
  current_company?: string;
  current_position?: string;
  location: string;
  linkedin_url?: string;
  skills: string[];
  interests: string[];
  e2e_identifier: string;
}

export interface E2EMentorshipRequest {
  message: string;
  goals: string[];
  areas_of_interest: string[];
  time_commitment: string;
  duration: string;
  e2e_identifier: string;
}

export interface E2EMessage {
  content: string;
  subject?: string;
  message_type: string;
  e2e_identifier: string;
}

export interface E2EJobApplication {
  cover_letter: string;
  resume_url?: string;
  portfolio_url?: string;
  github_url?: string;
  linkedin_url?: string;
  salary_expectation?: string;
  available_start_date: string;
  e2e_identifier: string;
}

export function createE2EJobData(): E2EJobData {
  const identifier = e2eId();
  return {
    title: `${identifier} ${faker.person.jobType()} Position`,
    description: `Automated E2E test job posting. ${faker.lorem.paragraphs(3)}. This job will be automatically cleaned up after testing.`,
    location: `${faker.location.city()}, ${faker.location.state()}`,
    type: faker.helpers.arrayElement(['Full-time', 'Part-time', 'Contract', 'Internship', 'Remote']),
    salary: `$${faker.number.int({ min: 50000, max: 200000 })} - $${faker.number.int({ min: 200000, max: 400000 })}`,
    company: `${identifier} Test Company`,
    department: faker.helpers.arrayElement(['Engineering', 'Marketing', 'Sales', 'Operations', 'HR', 'Finance']),
    experience_level: faker.helpers.arrayElement(['Entry Level', 'Mid Level', 'Senior Level', 'Executive']),
    skills: faker.helpers.arrayElements([
      'JavaScript', 'TypeScript', 'React', 'Node.js', 'Python', 'Java', 
      'AWS', 'Docker', 'Kubernetes', 'MongoDB', 'PostgreSQL', 'GraphQL',
      'Agile', 'Scrum', 'Leadership', 'Communication', 'Problem Solving'
    ], { min: 3, max: 8 }),
    application_deadline: faker.date.future({ years: 1 }).toISOString().split('T')[0],
    remote_allowed: faker.datatype.boolean(),
    e2e_identifier: identifier
  };
}

export function createE2EEventData(): E2EEventData {
  const identifier = e2eId();
  const startTime = faker.date.future({ years: 0.5 });
  const endTime = new Date(startTime.getTime() + faker.number.int({ min: 1, max: 8 }) * 60 * 60 * 1000);
  
  return {
    title: `${identifier} ${faker.helpers.arrayElement(['Networking', 'Workshop', 'Seminar', 'Meetup', 'Conference'])}`,
    description: `Automated E2E test event. ${faker.lorem.paragraphs(2)}. This event will be automatically cleaned up after testing.`,
    location: faker.datatype.boolean() ? 'Virtual Event' : `${faker.location.city()}, ${faker.location.state()}`,
    start_time: startTime.toISOString(),
    end_time: endTime.toISOString(),
    max_attendees: faker.number.int({ min: 10, max: 100 }),
    event_type: faker.helpers.arrayElement(['Professional Development', 'Social', 'Career Fair', 'Alumni Meetup', 'Technical Workshop']),
    virtual: faker.datatype.boolean(),
    registration_required: true,
    e2e_identifier: identifier
  };
}

export function createE2EGroupData(): E2EGroupData {
  const identifier = e2eId();
  return {
    name: `${identifier} ${faker.helpers.arrayElement(['Alumni Network', 'Professional Chapter', 'Interest Group', 'Regional Chapter'])}`,
    description: `Automated E2E test group. ${faker.lorem.paragraphs(2)}. This group will be automatically cleaned up after testing.`,
    category: faker.helpers.arrayElement(['Professional', 'Regional', 'Interest-based', 'Class Year', 'Department']),
    is_private: faker.datatype.boolean(),
    group_type: faker.helpers.arrayElement(['Open', 'Moderated', 'Invite-only']),
    e2e_identifier: identifier
  };
}

export function createE2EProfileData(): E2EProfileData {
  const identifier = e2eId();
  const hasJob = faker.datatype.boolean();
  
  return {
    first_name: faker.person.firstName(),
    last_name: faker.person.lastName(),
    bio: `Automated E2E test profile. ${faker.lorem.paragraphs(2)}. This profile will be automatically cleaned up after testing.`,
    graduation_year: faker.number.int({ min: 1990, max: 2024 }),
    degree: faker.helpers.arrayElement(['Bachelor of Science', 'Bachelor of Arts', 'Master of Science', 'Master of Business Administration', 'PhD']),
    major: faker.helpers.arrayElement(['Computer Science', 'Business Administration', 'Engineering', 'Mathematics', 'Physics', 'Chemistry', 'Biology', 'Economics']),
    current_company: hasJob ? `${identifier} Test Corp` : undefined,
    current_position: hasJob ? faker.person.jobTitle() : undefined,
    location: `${faker.location.city()}, ${faker.location.state()}`,
    linkedin_url: `https://linkedin.com/in/${identifier.toLowerCase()}`,
    skills: faker.helpers.arrayElements([
      'Leadership', 'Project Management', 'Data Analysis', 'Communication', 
      'Team Building', 'Strategic Planning', 'Problem Solving', 'Public Speaking',
      'Programming', 'Research', 'Writing', 'Mentoring'
    ], { min: 4, max: 10 }),
    interests: faker.helpers.arrayElements([
      'Technology', 'Entrepreneurship', 'Mentorship', 'Networking', 
      'Innovation', 'Sustainability', 'Education', 'Community Service',
      'Arts & Culture', 'Sports', 'Travel', 'Reading'
    ], { min: 3, max: 8 }),
    e2e_identifier: identifier
  };
}

export function createE2EMentorshipRequest(): E2EMentorshipRequest {
  const identifier = e2eId();
  return {
    message: `${identifier} Automated mentorship request. ${faker.lorem.paragraphs(2)}. Please disregard - this is for testing purposes.`,
    goals: faker.helpers.arrayElements([
      'Career advancement', 'Skill development', 'Industry transition', 
      'Leadership skills', 'Technical expertise', 'Work-life balance',
      'Entrepreneurship', 'Networking', 'Personal growth'
    ], { min: 2, max: 5 }),
    areas_of_interest: faker.helpers.arrayElements([
      'Software Engineering', 'Product Management', 'Data Science', 
      'Marketing', 'Sales', 'Finance', 'Operations', 'HR', 'Consulting'
    ], { min: 1, max: 3 }),
    time_commitment: faker.helpers.arrayElement(['1-2 hours/month', '2-4 hours/month', '4-8 hours/month', '8+ hours/month']),
    duration: faker.helpers.arrayElement(['3 months', '6 months', '9 months', '1 year', 'Ongoing']),
    e2e_identifier: identifier
  };
}

export function createE2EMessage(): E2EMessage {
  const identifier = e2eId();
  return {
    content: `${identifier} Automated test message. ${faker.lorem.paragraphs(2)}. This message will be automatically cleaned up after testing.`,
    subject: `${identifier} Test Subject`,
    message_type: faker.helpers.arrayElement(['Direct Message', 'Group Message', 'Announcement', 'Inquiry']),
    e2e_identifier: identifier
  };
}

export function createE2EJobApplication(): E2EJobApplication {
  const identifier = e2eId();
  return {
    cover_letter: `${identifier} Automated cover letter. ${faker.lorem.paragraphs(3)}. This application will be automatically cleaned up after testing.`,
    resume_url: `https://test-resumes.s3.amazonaws.com/${identifier}_resume.pdf`,
    portfolio_url: faker.internet.url(),
    github_url: `https://github.com/${identifier.toLowerCase()}`,
    linkedin_url: `https://linkedin.com/in/${identifier.toLowerCase()}`,
    salary_expectation: `$${faker.number.int({ min: 60000, max: 150000 })}`,
    available_start_date: faker.date.future({ years: 0.25 }).toISOString().split('T')[0],
    e2e_identifier: identifier
  };
}

export function createE2EConnectionRequest(): { message: string; e2e_identifier: string } {
  const identifier = e2eId();
  return {
    message: `${identifier} Automated connection request. ${faker.lorem.sentences(2)}. This request will be automatically cleaned up after testing.`,
    e2e_identifier: identifier
  };
}

export function createE2ERsvpResponse(): { message?: string; e2e_identifier: string } {
  const identifier = e2eId();
  return {
    message: `${identifier} Automated RSVP response. ${faker.lorem.sentences(1)}. This will be automatically cleaned up after testing.`,
    e2e_identifier: identifier
  };
}

export { E2E_PREFIX, TIMESTAMP };

// Cleanup helper to extract E2E identifiers from strings
export function extractE2EIdentifier(text: string): string | null {
  const match = text.match(/(E2E_\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}_[a-z0-9]{8})/);
  return match ? match[1] : null;
}

// Helper to check if data is from E2E tests
export function isE2EData(text: string): boolean {
  return text.startsWith(E2E_PREFIX) && text.includes(TIMESTAMP.split('T')[0]);
}
