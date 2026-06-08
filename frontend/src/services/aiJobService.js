/**
 * @fileoverview AI Job Post Assistant service
 * Calls Supabase Edge Function for AI job posting assistance
 * NOTE: AI features require REACT_APP_GROQ_API_KEY environment variable
 */

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || 'https://sjksibkuxvhduuvavkqw.supabase.co';
const EDGE_FUNCTION_URL = `${SUPABASE_URL}/functions/v1/ai-job-post-assistant`;

/**
 * Calls the AI Job Post Assistant Edge Function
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

    const response = await fetch(EDGE_FUNCTION_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`,
      },
      body: JSON.stringify({ jobText }),
    });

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
