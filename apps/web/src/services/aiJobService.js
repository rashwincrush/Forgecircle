/**
 * @fileoverview AI Job Post Assistant service
 * Calls Supabase Edge Function for AI job posting assistance
 * NOTE: AI features use secure Edge Functions (ai-job-post-assistant).
 * No API keys are exposed to the frontend — all LLM calls are proxied server-side.
 */

import { retryWithBackoff } from '../utils/retryWithBackoff';

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL;
if (!SUPABASE_URL) {
  throw new Error('REACT_APP_SUPABASE_URL is not set. AI job service cannot function without it.');
}
const EDGE_FUNCTION_URL = `${SUPABASE_URL}/functions/v1/ai-job-post-assistant`;

/**
 * Finding 33: Heuristic check for speech-to-text (STT) artifacts.
 * STT engines often produce garbage that confuses AI: repeated words,
 * random punctuation clusters, phonetic noise, and lack of sentence structure.
 * @param {string} text - The input job description text
 * @returns {string|null} Error message if STT artifacts detected, null otherwise
 */
function detectSTTArtifacts(text) {
  const trimmed = text.trim();
  if (!trimmed) return null;

  // Check 1: Excessive repeated words (e.g., "the the the the")
  const words = trimmed.toLowerCase().split(/\s+/);
  const wordCounts = {};
  for (const w of words) {
    if (w.length > 2) {
      wordCounts[w] = (wordCounts[w] || 0) + 1;
    }
  }
  const totalWords = words.length;
  for (const [, count] of Object.entries(wordCounts)) {
    // Single word repeated >40% of total text is likely STT garbage
    if (count > 5 && count / totalWords > 0.4) {
      return 'This text looks like it may have been transcribed from speech and contains repeated words. Please type or paste a written job description for best AI results.';
    }
  }

  // Check 2: Random punctuation clusters (e.g., ".... ,,, ??? !!!")
  const punctClusters = trimmed.match(/[.,!?;:]{4,}/g);
  if (punctClusters && punctClusters.length >= 3) {
    return 'This text contains unusual punctuation patterns that may indicate speech-to-text errors. Please review and clean up the text before using AI.';
  }

  // Check 3: No recognizable job-related keywords at all
  const jobKeywords = ['job', 'hire', 'hiring', 'role', 'position', 'company', 'salary', 'experience', 'qualification', 'apply', 'candidate', 'engineer', 'manager', 'developer', 'executive', 'department'];
  const hasJobKeyword = jobKeywords.some(kw => trimmed.toLowerCase().includes(kw));
  if (!hasJobKeyword && totalWords > 20) {
    return 'This text does not appear to be a job description. Please paste text that describes a job role, requirements, or hiring needs.';
  }

  // Check 4: Very high ratio of non-alphanumeric characters (phonetic noise)
  const alphaNumCount = (trimmed.match(/[a-zA-Z0-9]/g) || []).length;
  const totalCount = trimmed.replace(/\s/g, '').length;
  if (totalCount > 0 && alphaNumCount / totalCount < 0.5) {
    return 'This text contains too many non-text characters for AI to process reliably. Please paste a cleaner version of the job description.';
  }

  return null;
}

/**
 * Calls the AI Job Post Assistant Edge Function with retry logic
 * @param {string} jobText - Raw job description text
 * @param {string} token - Supabase auth token
 * @param {AbortSignal} [signal] - Optional AbortSignal for cancellation (P2-88)
 * @returns {Promise<{ success: boolean, suggestions?: object, error?: string }>}
 */
export async function callJobPostAI(jobText, token, signal) {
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

    // Finding 33: Heuristic check for speech-to-text (STT) artifacts that produce garbage AI output.
    // STT engines often insert random punctuation, repeat words, or produce phonetic noise.
    const sttArtifactCheck = detectSTTArtifacts(jobText);
    if (sttArtifactCheck) {
      return { success: false, error: sttArtifactCheck };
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
        signal, // P2-88: pass AbortSignal for cancellation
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

const aiJobService = {
  callJobPostAI
};

export default aiJobService;
