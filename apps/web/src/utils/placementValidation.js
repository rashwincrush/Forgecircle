/**
 * Placement Lite form validation helpers
 * ForgeRouter V4 Phase 1
 */

export const VERIFICATION_STATUS = ['pending', 'verified', 'rejected'];
export const RELATIONSHIP_STATUS = ['prospect', 'partner', 'inactive', 'blocked'];
export const DRIVE_SEASONS = ['spring', 'summer', 'autumn', 'winter'];
export const DRIVE_TYPES = ['campus', 'pool', 'virtual', 'walk_in'];
export const DRIVE_STATUSES = ['draft', 'open', 'closed', 'cancelled'];
export const BACKLOG_STATUS = ['none', 'active', 'cleared'];

export function isValidUrl(value, allowedProtocols = ['http:', 'https:']) {
  if (!value) return true; // optional
  try {
    const url = new URL(value);
    return allowedProtocols.includes(url.protocol);
  } catch {
    return false;
  }
}

export function isValidLinkedInUrl(value) {
  if (!value) return true;
  return isValidUrl(value) && /linkedin\.com/i.test(value);
}

export function validateCompanyCrm(formData) {
  const errors = {};

  if (!formData.name || formData.name.trim().length === 0) {
    errors.name = 'Company name is required.';
  } else if (formData.name.length > 255) {
    errors.name = 'Company name must be 255 characters or less.';
  }

  if (formData.website && !isValidUrl(formData.website)) {
    errors.website = 'Please enter a valid website URL.';
  }

  if (formData.linkedin_url && !isValidLinkedInUrl(formData.linkedin_url)) {
    errors.linkedin_url = 'Please enter a valid LinkedIn URL.';
  }

  if (formData.industry && formData.industry.length > 100) {
    errors.industry = 'Industry must be 100 characters or less.';
  }

  if (formData.location && formData.location.length > 200) {
    errors.location = 'Location must be 200 characters or less.';
  }

  if (formData.verification_status && !VERIFICATION_STATUS.includes(formData.verification_status)) {
    errors.verification_status = 'Invalid verification status.';
  }

  if (formData.relationship_status && !RELATIONSHIP_STATUS.includes(formData.relationship_status)) {
    errors.relationship_status = 'Invalid relationship status.';
  }

  if (formData.notes && formData.notes.length > 2000) {
    errors.notes = 'Notes must be 2000 characters or less.';
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validatePlacementDrive(formData) {
  const errors = {};

  if (!formData.title || formData.title.trim().length === 0) {
    errors.title = 'Drive title is required.';
  } else if (formData.title.length > 255) {
    errors.title = 'Drive title must be 255 characters or less.';
  }

  if (formData.description && formData.description.length > 2000) {
    errors.description = 'Description must be 2000 characters or less.';
  }

  if (!formData.academic_year || formData.academic_year.trim().length === 0) {
    errors.academic_year = 'Academic year is required.';
  } else if (formData.academic_year.length > 20) {
    errors.academic_year = 'Academic year must be 20 characters or less.';
  }

  if (!DRIVE_SEASONS.includes(formData.season)) {
    errors.season = 'Please select a valid season.';
  }

  if (!DRIVE_TYPES.includes(formData.drive_type)) {
    errors.drive_type = 'Please select a valid drive type.';
  }

  if (!DRIVE_STATUSES.includes(formData.status)) {
    errors.status = 'Please select a valid status.';
  }

  if (formData.open_at && formData.close_at) {
    const openAt = new Date(formData.open_at);
    const closeAt = new Date(formData.close_at);
    if (openAt >= closeAt) {
      errors.close_at = 'Close date must be after open date.';
    }
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validateStudentPlacementProfile(formData) {
  const errors = {};

  if (formData.cgpa !== undefined && formData.cgpa !== null && formData.cgpa !== '') {
    const cgpa = Number(formData.cgpa);
    if (Number.isNaN(cgpa) || cgpa < 0 || cgpa > 10) {
      errors.cgpa = 'CGPA must be between 0.00 and 10.00.';
    }
  }

  if (!BACKLOG_STATUS.includes(formData.backlog_status)) {
    errors.backlog_status = 'Please select a valid backlog status.';
  }

  if (formData.certifications) {
    let certs;
    if (typeof formData.certifications === 'string') {
      try {
        certs = JSON.parse(formData.certifications);
      } catch {
        errors.certifications = 'Certifications must be a valid JSON array.';
      }
    } else {
      certs = formData.certifications;
    }
    if (Array.isArray(certs)) {
      if (certs.length > 50) {
        errors.certifications = 'Maximum 50 certifications allowed.';
      }
      if (certs.some((c) => typeof c !== 'string' || c.length > 200)) {
        errors.certifications = 'Each certification must be a string of 200 characters or less.';
      }
    } else if (formData.certifications) {
      errors.certifications = 'Certifications must be an array of strings.';
    }
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function isPlacementProfileComplete(formData) {
  const cgpa = formData.cgpa !== undefined && formData.cgpa !== null && formData.cgpa !== '';
  const backlog = !!formData.backlog_status;
  return cgpa && backlog;
}

export function formatCertificationsForDb(value) {
  if (!value) return [];
  if (Array.isArray(value)) return value;
  if (typeof value === 'string') {
    try {
      const parsed = JSON.parse(value);
      return Array.isArray(parsed) ? parsed : [value];
    } catch {
      return value.split(',').map((s) => s.trim()).filter(Boolean);
    }
  }
  return [];
}

// ---------------------------------------------------------------------------
// Phase 2 — Eligibility, Pipeline, Interviews
// ---------------------------------------------------------------------------

export const PLACEMENT_STATUSES = [
  'applied',
  'in_review',
  'shortlisted',
  'interview_scheduled',
  'interview_completed',
  'offered',
  'hired',
  'rejected',
  'offer_declined',
  'withdrawn',
];

export const INTERVIEW_OUTCOMES = ['next_round', 'offer', 'reject', 'no_show'];

export const PLACEMENT_STATUS_TRANSITIONS = {
  applied: ['in_review', 'rejected', 'withdrawn'],
  in_review: ['shortlisted', 'rejected', 'withdrawn'],
  shortlisted: ['interview_scheduled', 'rejected', 'withdrawn'],
  interview_scheduled: ['interview_completed', 'rejected', 'withdrawn'],
  interview_completed: ['interview_scheduled', 'offered', 'rejected', 'withdrawn'],
  offered: ['hired', 'rejected', 'offer_declined', 'withdrawn'],
  rejected: [],
  offer_declined: [],
  withdrawn: [],
  hired: [],
};

export function validateEligibilityRule(formData) {
  const errors = {};

  if (!formData.rule_name || formData.rule_name.trim().length === 0) {
    errors.rule_name = 'Rule name is required.';
  } else if (formData.rule_name.length > 255) {
    errors.rule_name = 'Rule name must be 255 characters or less.';
  }

  if (formData.min_cgpa !== undefined && formData.min_cgpa !== null && formData.min_cgpa !== '') {
    const cgpa = Number(formData.min_cgpa);
    if (Number.isNaN(cgpa) || cgpa < 0 || cgpa > 10) {
      errors.min_cgpa = 'Minimum CGPA must be between 0.00 and 10.00.';
    }
  }

  if (formData.max_backlogs !== undefined && formData.max_backlogs !== null && formData.max_backlogs !== '') {
    const backlogs = Number(formData.max_backlogs);
    if (Number.isNaN(backlogs) || backlogs < 0 || !Number.isInteger(backlogs)) {
      errors.max_backlogs = 'Maximum backlogs must be a non-negative integer.';
    }
  }

  if (formData.eligible_departments) {
    const deps = Array.isArray(formData.eligible_departments)
      ? formData.eligible_departments
      : String(formData.eligible_departments).split(',').map((s) => s.trim()).filter(Boolean);
    if (deps.some((d) => d.length > 100)) {
      errors.eligible_departments = 'Each department must be 100 characters or less.';
    }
  }

  if (formData.eligible_batches) {
    const batches = Array.isArray(formData.eligible_batches)
      ? formData.eligible_batches
      : String(formData.eligible_batches).split(',').map((s) => s.trim()).filter(Boolean);
    if (batches.some((b) => b.length > 50)) {
      errors.eligible_batches = 'Each batch must be 50 characters or less.';
    }
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function isValidStatusTransition(fromStatus, toStatus) {
  if (!PLACEMENT_STATUSES.includes(fromStatus) || !PLACEMENT_STATUSES.includes(toStatus)) {
    return false;
  }
  const allowed = PLACEMENT_STATUS_TRANSITIONS[fromStatus] || [];
  return allowed.includes(toStatus);
}

export function validatePipelineStatusTransition(fromStatus, toStatus, notes) {
  const errors = {};

  if (!isValidStatusTransition(fromStatus, toStatus)) {
    errors.status = `Cannot transition from ${fromStatus} to ${toStatus}.`;
  }

  if (toStatus === 'rejected' && (!notes || notes.trim().length === 0)) {
    errors.notes = 'Rejection reason is required.';
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validateInterviewSchedule(formData) {
  const errors = {};

  if (!formData.scheduled_at) {
    errors.scheduled_at = 'Interview date/time is required.';
  } else {
    const scheduledAt = new Date(formData.scheduled_at);
    if (Number.isNaN(scheduledAt.getTime()) || scheduledAt <= new Date()) {
      errors.scheduled_at = 'Interview must be scheduled at a valid future date/time.';
    }
  }

  if (formData.round === undefined || formData.round === null || formData.round === '') {
    errors.round = 'Interview round is required.';
  } else {
    const round = Number(formData.round);
    if (Number.isNaN(round) || !Number.isInteger(round) || round < 1) {
      errors.round = 'Round must be an integer of at least 1.';
    }
  }

  if (formData.notes && formData.notes.length > 1000) {
    errors.notes = 'Notes must be 1000 characters or less.';
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validateInterviewFeedback(formData) {
  const errors = {};

  if (!formData.feedback || formData.feedback.trim().length === 0) {
    errors.feedback = 'Feedback is required.';
  } else if (formData.feedback.trim().length < 10) {
    errors.feedback = 'Feedback must be at least 10 characters.';
  } else if (formData.feedback.length > 2000) {
    errors.feedback = 'Feedback must be 2000 characters or less.';
  }

  if (!formData.outcome || !INTERVIEW_OUTCOMES.includes(formData.outcome)) {
    errors.outcome = 'Please select a valid outcome.';
  }

  if (formData.round !== undefined && formData.round !== null && formData.round !== '') {
    const round = Number(formData.round);
    if (Number.isNaN(round) || !Number.isInteger(round) || round < 1) {
      errors.round = 'Round must be an integer of at least 1.';
    }
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validateManualOverride(reason, eligible) {
  const errors = {};

  if (eligible === undefined || eligible === null) {
    errors.eligible = 'Eligibility selection is required.';
  }

  if (!reason || reason.trim().length === 0) {
    errors.reason = 'Override reason is required.';
  } else if (reason.trim().length < 10) {
    errors.reason = 'Override reason must be at least 10 characters.';
  } else if (reason.length > 1000) {
    errors.reason = 'Override reason must be 1000 characters or less.';
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export function validatePlacementOffer(formData) {
  const errors = {};

  if (formData.ctc !== undefined && formData.ctc !== null && formData.ctc !== '') {
    const ctc = Number(formData.ctc);
    if (Number.isNaN(ctc) || ctc < 0) {
      errors.ctc = 'CTC must be a non-negative number.';
    }
  }

  if (!formData.role || formData.role.trim().length === 0) {
    errors.role = 'Offered role is required.';
  } else if (formData.role.length > 255) {
    errors.role = 'Role must be 255 characters or less.';
  }

  if (formData.location && formData.location.length > 200) {
    errors.location = 'Location must be 200 characters or less.';
  }

  if (formData.joining_date) {
    const d = new Date(formData.joining_date);
    if (Number.isNaN(d.getTime())) {
      errors.joining_date = 'Joining date must be a valid date.';
    }
  }

  if (formData.notes && formData.notes.length > 2000) {
    errors.notes = 'Notes must be 2000 characters or less.';
  }

  return { isValid: Object.keys(errors).length === 0, errors };
}

export const OFFER_RESPONSES = ['accepted', 'declined'];

export function validateOfferResponse(response) {
  if (!response || !OFFER_RESPONSES.includes(response)) {
    return { isValid: false, error: 'Response must be accepted or declined.' };
  }
  return { isValid: true, error: null };
}

export function formatStringArray(value) {
  if (!value) return [];
  if (Array.isArray(value)) return value.map((s) => String(s).trim()).filter(Boolean);
  if (typeof value === 'string') {
    return value.split(',').map((s) => s.trim()).filter(Boolean);
  }
  return [];
}
