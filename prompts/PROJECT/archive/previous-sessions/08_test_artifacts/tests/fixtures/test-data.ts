import { ulid } from 'ulid';

const id = () => ulid().slice(-8).toLowerCase();

export function makeE2EJob() {
  return {
    title: `E2E_Job_${id()}`,
    description:
      'This is an automated E2E test job posting. Please ignore and do not apply. It will be cleaned up automatically.',
    location: 'E2E City, Test State',
    type: 'Full-time',
    salary: '0 - E2E Test',
    company: 'E2E Test Company',
  };
}

export function makeE2ECoverLetter() {
  return `E2E_CoverLetter_${id()}: This is an automated test application. Please disregard.`;
}

export function makeE2EGroupName() {
  return `E2E_Group_${id()}`;
}

export function makeE2EGroupDescription() {
  return 'Automated E2E test group. Will be deleted after test run.';
}

export function makeE2EMentorshipMessage() {
  return `E2E_Mentorship_Request_${id()}: Automated test. Please disregard.`;
}

export function makeE2EEventName() {
  return `E2E_Event_${id()}`;
}

export const E2E_PREFIX = 'E2E_';
