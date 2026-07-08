/**
 * @fileoverview Standardized error mapping for Jobs module
 * Maps backend errors to user-friendly messages
 */

import { mapFeatureFlagError } from './featureFlagErrorMap';

// Error code to user message mapping
export const JOB_ERROR_CODES = {
  JOB_NOT_FOUND: 'The job you are looking for does not exist or has been removed.',
  JOB_EXPIRED: 'This job listing has expired and is no longer accepting applications.',
  JOB_PAUSED: 'This job listing is currently paused by the employer.',
  JOB_REJECTED: 'This job listing has been rejected by administrators.',
  NOT_AUTHORIZED: 'You do not have permission to perform this action.',
  RATE_LIMIT_EXCEEDED: 'You have exceeded the rate limit. Please try again later.',
  INVALID_URL: 'The provided URL is invalid. Please use http://, https://, or mailto: links.',
  INVALID_SALARY: 'Invalid salary range. Minimum salary cannot exceed maximum salary.',
  ALREADY_APPLIED: 'You have already applied to this job.',
  BLOCKED_USER: 'Your account is blocked. Please contact support.',
  NETWORK_ERROR: 'Network error. Please check your connection and try again.',
  UNKNOWN_ERROR: 'An unexpected error occurred. Please try again.',
};

// PostgreSQL error code mapping
const PG_ERROR_MAP = {
  '23505': 'This record already exists.',
  '23503': 'This operation references data that does not exist.',
  '23514': 'The provided data does not meet validation requirements.',
  '42501': 'You do not have permission to perform this action.',
  '42883': 'This operation is not available.',
  'PGRST116': 'No matching record found.',
  'PGRST202': 'This operation is not available.',
};

/**
 * Maps a Supabase/PostgreSQL error to a user-friendly message
 * @param {Error|object} error - The error object from Supabase
 * @returns {string} User-friendly error message
 */
export function mapJobError(error) {
  if (!error) return JOB_ERROR_CODES.UNKNOWN_ERROR;

  // Check for feature-flag/tier denials first
  const flagResult = mapFeatureFlagError(error);
  if (flagResult.isFlagDenied || flagResult.isTierDenied) {
    return flagResult.message;
  }

  const message = error?.message || error?.error_description || '';
  const code = error?.code || '';

  const lowerMessage = message.toLowerCase();

  // Check for specific error patterns
  if (lowerMessage.includes('rate limit')) {
    return JOB_ERROR_CODES.RATE_LIMIT_EXCEEDED;
  }

  if (lowerMessage.includes('blocked')) {
    return JOB_ERROR_CODES.BLOCKED_USER;
  }

  if (lowerMessage.includes('not found') || code === 'PGRST116') {
    return JOB_ERROR_CODES.JOB_NOT_FOUND;
  }

  if (lowerMessage.includes('permission') || lowerMessage.includes('authorized') || code === '42501') {
    return JOB_ERROR_CODES.NOT_AUTHORIZED;
  }

  if (lowerMessage.includes('url')) {
    return JOB_ERROR_CODES.INVALID_URL;
  }

  if (lowerMessage.includes('salary')) {
    return JOB_ERROR_CODES.INVALID_SALARY;
  }

  if (lowerMessage.includes('already applied') || lowerMessage.includes('duplicate')) {
    return JOB_ERROR_CODES.ALREADY_APPLIED;
  }

  // Check PostgreSQL error codes
  if (PG_ERROR_MAP[code]) {
    return PG_ERROR_MAP[code];
  }

  // Network errors
  if (error instanceof TypeError && message.includes('fetch')) {
    return JOB_ERROR_CODES.NETWORK_ERROR;
  }

  // Return the original message if it's user-friendly enough
  if (message && message.length < 200 && !lowerMessage.includes('sql') && !lowerMessage.includes('pg_')) {
    return message;
  }

  return JOB_ERROR_CODES.UNKNOWN_ERROR;
}

/**
 * Determines if an error is retryable
 * @param {Error|object} error - The error object
 * @returns {boolean} Whether the operation can be retried
 */
export function isRetryableError(error) {
  if (!error) return false;

  const code = error?.code || '';
  const message = error?.message || '';

  // Network errors are retryable
  if (error instanceof TypeError && message.includes('fetch')) {
    return true;
  }

  // Rate limit errors are retryable after waiting
  if (message.toLowerCase().includes('rate limit')) {
    return true;
  }

  // Timeout errors are retryable
  if (message.toLowerCase().includes('timeout') || code === 'ETIMEDOUT') {
    return true;
  }

  // Server errors (5xx) are retryable
  if (error?.status >= 500 && error?.status < 600) {
    return true;
  }

  return false;
}

/**
 * Gets the appropriate HTTP status code for an error
 * @param {Error|object} error - The error object
 * @returns {number} HTTP status code
 */
export function getErrorStatusCode(error) {
  if (!error) return 500;

  const code = error?.code || '';
  const message = error?.message || '';

  const lowerMessage = message.toLowerCase();

  if (code === '42501' || lowerMessage.includes('permission') || lowerMessage.includes('authorized')) {
    return 403;
  }

  if (code === 'PGRST116' || lowerMessage.includes('not found')) {
    return 404;
  }

  if (code === '23505' || lowerMessage.includes('duplicate')) {
    return 409;
  }

  if (lowerMessage.includes('rate limit')) {
    return 429;
  }

  if (lowerMessage.includes('validation') || code === '23514') {
    return 400;
  }

  return error?.status || 500;
}

const jobErrors = {
  JOB_ERROR_CODES,
  mapJobError,
  isRetryableError,
  getErrorStatusCode,
};

export default jobErrors;
