/**
 * @fileoverview AI Job Post Assistant service
 * Calls Supabase Edge Function for AI job posting assistance
 * NOTE: AI features require REACT_APP_GROQ_API_KEY environment variable
 */

import { retryWithBackoff } from '../utils/retryWithBackoff';

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL;
if (!SUPABASE_URL) {
  throw new Error('REACT_APP_SUPABASE_URL is not set. AI job service cannot function without it.');
}
const EDGE_FUNCTION_URL = `${SUPABASE_URL}/functions/v1/ai-job-post-assistant`;

/**
 * Calls the AI Job Post Assistant Edge Function with retry logic
 * @param {string} jobText - Raw job description text
 * @param {string} token - Supabase auth token
 * @returns {Promise<{ success: boolean, suggestions?: object, error?: string }>}
 */
export async function callJobPostAI(jobText, token) {
  try {
    if (!jobText || jobText.trim().length === 0) {
      return { success: false, error: 'Please paste job description text' };
    }

    if (jobText.trim().length < 50) {
      return { success: false, error: 'Add more details — role, location, requirements — for AI to work with.' };
    }

    if (jobText.length > 8000) {
      return { success: false, error: 'Job description too long (max 8000 characters)' };
    }

    if (!token) {
      return { success: false, error: 'Authentication required' };
    }

    const response = await retryWithBackoff(
      () => fetch(EDGE_FUNCTION_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`,
        },
        body: JSON.stringify({ jobText }),
      }),
      {
        maxRetries: 2,
        baseDelay: 800,
        shouldRetry: (error) => {
          // Don't retry auth errors or validation errors
          if (error?.status === 401 || error?.status === 403 || error?.status === 400) return false;
          if (error?.status === 429) return true; // Rate limit — retry after backoff
          if (error?.name === 'AbortError' || error?.name === 'TypeError') return true;
          if (error?.message && /network|timeout|fetch|failed/i.test(error.message)) return true;
          if (error?.status >= 500) return true;
          return false;
        },
      }
    );

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      return {
        success: false,
        error: errorData.error || `Edge Function error: ${response.status}`
      };
    }

    const data = await response.json();
    return data;

  } catch (error) {
    if (error.name === 'AbortError') {
      return { success: false, error: 'Request took too long. Try a shorter description.' };
    }
    return { success: false, error: error.message || 'Failed to process request' };
  }
}

export default {
  callJobPostAI
};
