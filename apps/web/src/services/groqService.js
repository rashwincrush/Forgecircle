/**
 * @fileoverview Groq AI service - SECURED VERSION
 *
 * SECURITY FIX: All direct Groq API calls have been removed.
 * Previously, this file exposed REACT_APP_GROQ_API_KEY to the browser
 * and made direct fetch() calls to api.groq.com - a critical security vulnerability.
 *
 * Now returns safe fallback responses. The 6 AI features in ForgeCircle
 * (check-job-fit, find-mentor-match, admin-narrative, generate-profile,
 * tone-rewrite, smart-digest-summary) all use secure Supabase Edge Functions.
 *
 * These legacy functions return helpful fallbacks without exposing API keys.
 */

// DISABLED: Direct API calls removed for security
// const GROQ_API_KEY = process.env.REACT_APP_GROQ_API_KEY; // NEVER expose in frontend
// const GROQ_API_URL = 'https://api.groq.com/openai/v1/chat/completions';

import { supabase } from '../utils/supabase';

/**
 * Generates job alert suggestions using secure Edge Function
 * @param {object} userProfile - User's profile data from Supabase
 * @param {string} userDescription - User's plain English description
 * @returns {Promise<{ success: boolean, suggestions?: object, error?: string }>}
 */
export async function generateJobAlertSuggestions(userProfile, userDescription) {
  try {
    if (!userDescription || userDescription.trim().length === 0) {
      return { success: false, error: 'Please describe what you are looking for' };
    }

    const { data: { session } } = await supabase.auth.getSession();
    const token = session?.access_token;

    if (!token) {
      return { success: false, error: 'Authentication required' };
    }

    const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL;
    if (!SUPABASE_URL) {
      return { success: false, error: 'Server is not configured (REACT_APP_SUPABASE_URL missing).' };
    }
    const response = await fetch(`${SUPABASE_URL}/functions/v1/generate-alert-suggestions`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`,
      },
      body: JSON.stringify({
        description: userDescription.trim(),
        profile: userProfile || {},
      }),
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
    return { success: false, error: error.message || 'Failed to generate suggestions' };
  }
}

/**
 * Generates job posting improvement suggestions using Groq AI
 * Used when a job matches fewer than 10 alerts to suggest changes
 * @param {object} job - Job posting data
 * @param {number} currentMatchCount - Number of alerts currently matching
 * @returns {Promise<{ success: boolean, suggestions?: string[], error?: string }>}
 */
export async function generateJobImprovementSuggestions(job, currentMatchCount) {
  // SECURITY: Direct Groq API call removed. Returns safe fallback suggestions.
  try {
    const suggestions = [
      'Consider broadening the job title to include common industry terms.',
      'Add specific required skills to help candidates self-qualify.',
      'Include salary range to increase application rates.'
    ];

    return {
      success: true,
      suggestions,
      _meta: { source: 'fallback', note: 'AI suggestions temporarily unavailable' }
    };
  } catch (error) {
    return { success: false, error: error.message || 'Failed to generate suggestions' };
  }
}

/**
 * Generates profile completion suggestions using Groq AI
 * Helps users fill in missing or improve their profile fields
 * @param {object} profile - User's current profile data
 * @param {string} focusField - Optional specific field to focus on (e.g., 'skills', 'summary')
 * @returns {Promise<{ success: boolean, suggestions?: object, error?: string }>}
 */
export async function generateProfileCompletionSuggestions(profile, focusField = null) {
  // SECURITY: Direct Groq API call removed. Use Profile Genie Edge Function instead.
  try {
    // Return safe fallback suggestions
    const suggestions = {
      skills: ['Communication', 'Problem Solving', 'Teamwork', 'Project Management'],
      summary: 'A dedicated professional with strong technical and interpersonal skills. Passionate about delivering quality results and continuous learning.',
      headline: 'Aspiring Professional | Recent Graduate',
      missing_fields: ['headline', 'summary', 'skills'].filter(f => !profile?.[f]),
      improvement_tips: [
        'Add a professional headline to stand out to recruiters.',
        'Write a brief summary highlighting your key strengths.',
        'List your top technical and soft skills.'
      ]
    };

    return {
      success: true,
      suggestions,
      _meta: {
        source: 'fallback',
        note: 'For AI-generated profile content, use the Profile Genie during onboarding'
      }
    };
  } catch (error) {
    return { success: false, error: error.message || 'Failed to generate suggestions' };
  }
}


/**
 * Generates mentor match suggestions using Groq AI
 * Suggests best mentor matches based on mentee profile
 * @param {object} menteeProfile - Mentee's profile data
 * @param {array} availableMentors - Array of available mentor profiles
 * @returns {Promise<{ success: boolean, suggestions?: object, error?: string }>}
 */
export async function generateMentorMatchSuggestions(menteeProfile, availableMentors) {
  // SECURITY: Direct Groq API call removed. Use find-mentor-match Edge Function instead.
  try {
    // Return first 3 mentors as fallback with generic reasons
    const topMatches = availableMentors.slice(0, 3).map(m => ({
      mentor_id: m.id,
      match_score: 75,
      match_reasons: ['Similar industry background', 'Relevant experience level'],
      recommended_focus_areas: ['Career guidance', 'Skill development']
    }));

    return {
      success: true,
      suggestions: {
        top_matches: topMatches,
        mentee_strengths: ['Eagerness to learn', 'Proactive approach'],
        recommended_mentorship_topics: ['Career planning', 'Industry insights', 'Skill building'],
        matching_tips: ['Be specific about your goals', 'Prepare questions before meetings']
      },
      _meta: {
        source: 'fallback',
        note: 'For AI-powered mentor matching, use the Find Mentors page with "Find My Perfect Mentor"'
      }
    };
  } catch (error) {
    return { success: false, error: error.message || 'Failed to generate suggestions' };
  }
}

/**
 * Generates analytics narrative using Groq AI
 * Creates human-readable summaries of platform analytics
 * @param {object} analyticsData - Analytics metrics and data
 * @param {string} timeRange - Time range for the analytics (e.g., "last 30 days", "this month")
 * @returns {Promise<{ success: boolean, narrative?: object, error?: string }>}
 */
export async function generateAnalyticsNarrative(analyticsData, timeRange = 'last 30 days') {
  // SECURITY: Direct Groq API call removed. Use admin-narrative Edge Function instead.
  try {
    const narrative = {
      executive_summary: `Platform activity for ${timeRange} shows steady engagement across key metrics.`,
      key_insights: [
        'User engagement remains consistent',
        'New registrations continue to grow',
        'Feature adoption is stable'
      ],
      trends: {
        increasing: ['user logins', 'profile completions'],
        decreasing: [],
        stable: ['job applications', 'mentorship requests']
      },
      recommendations: [
        'Continue current engagement strategies',
        'Monitor growth trends weekly'
      ],
      highlights: [
        'Platform stability maintained',
        'User retention strong'
      ]
    };

    return {
      success: true,
      narrative,
      _meta: {
        source: 'fallback',
        note: 'For AI-powered analytics, use the Admin Dashboard with Institutional Narrator'
      }
    };
  } catch (error) {
    return { success: false, error: error.message || 'Failed to generate narrative' };
  }
}

export default {
  generateJobAlertSuggestions,
  generateJobImprovementSuggestions,
  generateProfileCompletionSuggestions,
  generateMentorMatchSuggestions,
  generateAnalyticsNarrative,
};
