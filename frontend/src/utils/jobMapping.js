/**
 * @fileoverview Job Mapping Utility
 * Maps AI-extracted job data to form state with fuzzy matching and confidence-based filtering
 */

/**
 * Fuzzy match function for taxonomy fields (department, industry)
 * @param {string} aiValue - Value from AI
 * @param {string[]} platformOptions - Valid platform options
 * @param {number} threshold - Similarity threshold (default 0.6)
 * @returns {string|null} - Matched value or null if no good match
 */
function fuzzyMatch(aiValue, platformOptions, threshold = 0.6) {
  if (!aiValue || !platformOptions || platformOptions.length === 0) {
    return null;
  }

  const normalizedAI = aiValue.toLowerCase().trim();

  // Direct match
  const directMatch = platformOptions.find(opt =>
    opt.toLowerCase() === normalizedAI
  );
  if (directMatch) return directMatch;

  // Similarity match (simple substring matching)
  for (const option of platformOptions) {
    const normalizedOption = option.toLowerCase();
    if (normalizedAI.includes(normalizedOption) || normalizedOption.includes(normalizedAI)) {
      return option;
    }
  }

  // Check for partial word matches
  const aiWords = normalizedAI.split(/\s+/);
  for (const option of platformOptions) {
    const optionWords = option.toLowerCase().split(/\s+/);
    const matchCount = aiWords.filter(word =>
      optionWords.some(optWord => optWord.includes(word) || word.includes(optWord))
    ).length;

    if (matchCount >= Math.max(1, Math.min(aiWords.length, optionWords.length) * threshold)) {
      return option;
    }
  }

  return null;
}

/**
 * Platform taxonomy options
 */
const FORGECIRCLE_TAXONOMY = {
  departments: [
    'Marine Engineering',
    'Naval Architecture',
    'Nautical Science',
    'Ocean Engineering',
    'Petroleum Engineering',
    'Logistics & Supply Chain',
    'Mechanical Engineering',
    'Electrical Engineering',
    'Computer Science',
    'General Engineering'
  ],
  industries: [
    'Shipping',
    'Shipbuilding',
    'Offshore Oil & Gas',
    'Port Operations',
    'Maritime Logistics',
    'Naval Defence',
    'Marine Insurance',
    'IT & Software',
    'Manufacturing',
    'Consulting',
    'Education',
    'Other'
  ],
  jobTypes: ['Full-time', 'Part-time', 'Contract', 'Internship', 'Temporary'],
  experienceLevels: ['Entry', 'Mid', 'Senior', 'Lead']
};

/**
 * Maps AI-extracted job data to form state
 * @param {object} extracted - AI-extracted job data
 * @param {object} existingFormData - Current form data
 * @param {object} selectedFields - Which fields to apply (optional)
 * @returns {object} - Updated form data
 */
export function mapExtractedJobToFormState(extracted, existingFormData, selectedFields = null) {
  const updates = {};

  // Helper to check if field should be applied based on confidence
  const shouldApply = (field) => {
    if (selectedFields && !selectedFields[field]) return false;
    const confidence = extracted.field_confidence?.[field];
    return confidence === 'high' || confidence === 'medium';
  };

  // Step 1: Core Info
  if (extracted.job_title && shouldApply('job_title')) {
    updates.title = extracted.job_title;
  }
  if (extracted.company_name && shouldApply('company_name')) {
    updates.company_name = extracted.company_name;
  }
  if (extracted.location && shouldApply('location')) {
    updates.location = extracted.location;
  }
  if (extracted.job_type && shouldApply('job_type')) {
    // Normalize job type enum
    const jobTypeMap = {
      'full_time': 'Full-time',
      'part_time': 'Part-time',
      'internship': 'Internship',
      'contract': 'Contract',
      'temporary': 'Temporary'
    };
    updates.job_type = jobTypeMap[extracted.job_type] || extracted.job_type;
  }
  if (extracted.experience_level && shouldApply('experience_level')) {
    // Normalize experience level enum
    const expLevelMap = {
      'fresher': 'Entry',
      'entry': 'Entry',
      'mid': 'Mid',
      'senior': 'Senior',
      'leadership': 'Lead'
    };
    updates.experience_level = expLevelMap[extracted.experience_level] || extracted.experience_level;
  }
  if (extracted.work_mode && shouldApply('work_mode')) {
    // Store work mode if needed (not in current form schema)
    updates.work_mode = extracted.work_mode;
  }
  if (extracted.min_experience_years && shouldApply('experience_level')) {
    updates.min_experience_years = extracted.min_experience_years;
  }
  if (extracted.max_experience_years && shouldApply('experience_level')) {
    updates.max_experience_years = extracted.max_experience_years;
  }

  // Step 2: Job Content
  if (extracted.improved_description && shouldApply('job_title')) {
    updates.description = extracted.improved_description;
  } else if (extracted.job_description && shouldApply('job_title')) {
    updates.description = extracted.job_description;
  }
  if (extracted.responsibilities && extracted.responsibilities.length > 0) {
    updates.responsibilities = extracted.responsibilities.join('\n');
  }
  if (extracted.improved_requirements && extracted.improved_requirements.length > 0) {
    updates.requirements = extracted.improved_requirements.join('\n');
  } else if (extracted.requirements && extracted.requirements.length > 0) {
    updates.requirements = extracted.requirements.join('\n');
  }
  if (extracted.skills && extracted.skills.length > 0) {
    updates.nice_to_have_skills = extracted.skills.join(', ');
  }

  // Department with fuzzy matching
  if (extracted.department && shouldApply('department')) {
    const matchedDept = fuzzyMatch(extracted.department, FORGECIRCLE_TAXONOMY.departments);
    if (matchedDept) {
      updates.department = matchedDept;
    } else {
      // Keep AI value but mark for review (handled in UI)
      updates.department = extracted.department;
    }
  }

  // Industry with fuzzy matching
  if (extracted.industry && shouldApply('industry')) {
    const matchedIndustry = fuzzyMatch(extracted.industry, FORGECIRCLE_TAXONOMY.industries);
    if (matchedIndustry) {
      updates.industry = matchedIndustry;
    } else {
      updates.industry = extracted.industry;
    }
  }

  if (extracted.eligible_degrees && extracted.eligible_degrees.length > 0) {
    updates.eligible_degrees = extracted.eligible_degrees;
  }
  if (extracted.eligible_departments && extracted.eligible_departments.length > 0) {
    updates.eligible_departments = extracted.eligible_departments;
  }

  // Step 3: Details & Contact
  if (extracted.salary_min && shouldApply('salary')) {
    updates.salary_min = extracted.salary_min;
  }
  if (extracted.salary_max && shouldApply('salary')) {
    updates.salary_max = extracted.salary_max;
  }
  if (extracted.salary_currency && shouldApply('salary')) {
    updates.salary_currency = extracted.salary_currency;
  }
  if (extracted.salary_period && shouldApply('salary')) {
    updates.salary_period = extracted.salary_period;
  }
  if (extracted.salary_is_negotiable !== undefined) {
    updates.salary_is_negotiable = extracted.salary_is_negotiable;
  }
  if (extracted.application_deadline && shouldApply('deadline')) {
    updates.deadline = extracted.application_deadline;
  }
  if (extracted.contact_name) {
    updates.contact_name = extracted.contact_name;
  }
  if (extracted.contact_email && shouldApply('contact_email')) {
    updates.contact_email = extracted.contact_email;
  }
  if (extracted.contact_phone) {
    updates.contact_phone = extracted.contact_phone;
  }
  if (extracted.application_url && shouldApply('application_url')) {
    updates.application_url = extracted.application_url;
  }

  // Merge with existing form data
  return {
    ...existingFormData,
    ...updates
  };
}

/**
 * Gets fields that need manual review based on confidence
 * @param {object} fieldConfidence - Field confidence object from AI
 * @returns {string[]} - Array of field names that need review
 */
export function getFieldsNeedingReview(fieldConfidence) {
  if (!fieldConfidence) return [];

  return Object.entries(fieldConfidence)
    .filter(([_, confidence]) => confidence === 'low' || confidence === 'medium')
    .map(([field, _]) => field);
}

/**
 * Gets missing fields from AI response
 * @param {object} extracted - AI-extracted job data
 * @param {string[]} requiredFields - List of required field names
 * @returns {string[]} - Array of missing required fields
 */
export function getMissingFields(extracted, requiredFields) {
  if (!extracted || !requiredFields) return [];

  return requiredFields.filter(field => {
    const value = extracted[field];
    return value === null || value === undefined || value === '';
  });
}

const jobMapping = {
  mapExtractedJobToFormState,
  getFieldsNeedingReview,
  getMissingFields,
  FORGECIRCLE_TAXONOMY
};

export default jobMapping;
