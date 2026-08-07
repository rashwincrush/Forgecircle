/**
 * @fileoverview Discriminatory language filter for job descriptions.
 * Flags language that could be discriminatory based on age, gender, race,
 * religion, disability, marital status, or other protected characteristics.
 *
 * This is a client-side advisory check — it does not block submission but
 * warns the user so they can revise. Server-side moderation is the real gate.
 */

// Patterns are case-insensitive word-boundary matches.
// Each entry: { pattern: RegExp, reason: string, suggestion: string }
const DISCRIMINATORY_PATTERNS = [
  // Age discrimination
  { pattern: /\b(young|youthful|recent grad|recent graduate|digital native|fresh graduate)\b/gi,
    reason: 'Age-biased language',
    suggestion: 'Use "early-career" or remove age references.' },
  { pattern: /\b(mature|over \d{2}|under \d{2}|\d{2}\+ years young)\b/gi,
    reason: 'Age-biased language',
    suggestion: 'Specify years of experience instead of age.' },

  // Gender discrimination
  { pattern: /\b(salesman|salesgirl|chairman|mailman|fireman|policeman|stewardess|waitress|waiter)\b/gi,
    reason: 'Gendered job title',
    suggestion: 'Use gender-neutral terms (salesperson, chair, mail carrier, firefighter, police officer, flight attendant, server).' },
  { pattern: /\b(he\/she|guys|gals|ladies|gentlemen)\b/gi,
    reason: 'Gendered address',
    suggestion: 'Use "team", "candidates", or "you".' },
  { pattern: /\b(strong man|man enough|like a girl|manpower)\b/gi,
    reason: 'Gender-biased phrase',
    suggestion: 'Use "workforce", "staffing", or neutral phrasing.' },

  // Race / nationality / ethnicity
  { pattern: /\b(native speaker|native English|fluent English|mother tongue)\b/gi,
    reason: 'Potential nationality/language bias',
    suggestion: 'Specify "professional English proficiency" instead of native speaker.' },
  { pattern: /\b(Caucasian|oriental|negro|colored|illegal alien)\b/gi,
    reason: 'Racially insensitive term',
    suggestion: 'Remove racial references entirely.' },

  // Religion
  { pattern: /\b(Christian|Muslim|Hindu|Jewish|Buddhist|atheist) (only|preferred|required)\b/gi,
    reason: 'Religious preference',
    suggestion: 'Remove religious requirements unless bona fide occupational qualification.' },

  // Disability
  { pattern: /\b(able-bodied|walk and talk|see and hear|no disabilities|must be healthy)\b/gi,
    reason: 'Disability discrimination',
    suggestion: 'Specify essential job functions instead of physical ability assumptions.' },

  // Marital / family status
  { pattern: /\b(single|married|no children|no family|childless|young family)\b/gi,
    reason: 'Marital/family status bias',
    suggestion: 'Remove references to marital or family status.' },
  { pattern: /\b(must not be pregnant|no maternity)\b/gi,
    reason: 'Pregnancy discrimination',
    suggestion: 'Remove pregnancy-related requirements.' },

  // Sexual orientation / identity
  { pattern: /\b(straight|heterosexual only|no LGBTQ)\b/gi,
    reason: 'Sexual orientation discrimination',
    suggestion: 'Remove sexual orientation requirements.' },
];

// Profanity / offensive terms (basic list — extend as needed)
const PROFANITY_PATTERNS = [
  /\b(fuck|shit|bitch|asshole|bastard|damn|crap|piss)\b/gi,
];

/**
 * Checks text for discriminatory or problematic language.
 * @param {string} text - Job description or requirements text
 * @returns {{ found: boolean, issues: Array<{ match: string, reason: string, suggestion: string }> }}
 */
export function checkDiscriminatoryLanguage(text) {
  if (!text || typeof text !== 'string') return { found: false, issues: [] };

  const issues = [];

  for (const { pattern, reason, suggestion } of DISCRIMINATORY_PATTERNS) {
    const matches = text.match(pattern);
    if (matches) {
      for (const match of [...new Set(matches)]) {
        issues.push({ match, reason, suggestion });
      }
    }
  }

  for (const pattern of PROFANITY_PATTERNS) {
    const matches = text.match(pattern);
    if (matches) {
      for (const match of [...new Set(matches)]) {
        issues.push({
          match,
          reason: 'Profanity',
          suggestion: 'Remove offensive language from the job description.',
        });
      }
    }
  }

  return { found: issues.length > 0, issues };
}

/**
 * Builds a human-readable warning message from detected issues.
 * @param {Array} issues - Array of issue objects from checkDiscriminatoryLanguage
 * @returns {string} Formatted warning message
 */
export function formatDiscriminationWarning(issues) {
  if (!issues || issues.length === 0) return '';
  const top = issues.slice(0, 3);
  const lines = top.map(
    (i) => `"${i.match}" — ${i.reason}. ${i.suggestion}`
  );
  if (issues.length > 3) {
    lines.push(`...and ${issues.length - 3} more issue(s).`);
  }
  return lines.join('\n');
}

const discriminatoryLanguageFilter = { checkDiscriminatoryLanguage, formatDiscriminationWarning };

export default discriminatoryLanguageFilter;
