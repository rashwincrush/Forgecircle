// Validation, mapping, and row-prep helpers for the CSV import processor.

import type { DuplicateStrategy, RowResult, ValidationMode } from './types.ts';

// Normalize a CSV header or target column for fuzzy matching.
export function normalizeHeader(value: string): string {
  return value
    .toLowerCase()
    .replace(/[\s_]+/g, '')
    .replace(/^"|"$/g, '')
    .trim();
}

// Columns that can be imported for each target table.
export const TARGET_COLUMNS: Record<string, string[]> = {
  profiles: [
    'email', 'first_name', 'last_name', 'full_name', 'avatar_url', 'graduation_year',
    'degree', 'major', 'current_company', 'current_position', 'location', 'bio',
    'linkedin_url', 'twitter_url', 'website_url', 'is_verified', 'is_mentor',
    'mentor_availability', 'mentor_topics', 'mentor_status', 'mentee_status',
    'alumni_verification_status', 'department', 'phone', 'facebook_id', 'skills',
    'account_type', 'student_id', 'is_employer', 'company_name', 'company_website',
    'industry', 'phone_number', 'is_admin', 'role', 'job_title', 'years_experience',
    'current_location', 'degree_program', 'current_job_title', 'major_specialization',
    'biography', 'privacy_level', 'is_online', 'last_seen', 'username', 'about',
    'headline', 'company', 'experience', 'specialization', 'achievements', 'interests',
    'languages', 'social_links', 'verified', 'batch_year', 'resume_url', 'wants_job_alerts',
    'website', 'is_available_for_mentorship', 'mentorship_topics', 'date_of_birth',
    'company_location', 'primary_role', 'batch', 'show_in_directory', 'privacy_settings',
    'education', 'work_experience', 'positions', 'profession', 'location_city',
    'location_country', 'company_size', 'approval_status', 'is_hidden', 'visibility',
    'extra', 'is_active', 'verified_by', 'approved_at', 'approval_reason', 'department_id',
    'avatar_path', 'expected_graduation_year', 'approval_reviewed_by', 'approval_reviewed_at',
    'avatar_source', 'avatar_storage_bucket', 'max_mentees', 'is_data_purged', 'blocked_at',
    'blocked_reason', 'version', 'calendar_sync_enabled', 'calendar_sync_provider',
    'calendar_sync_consent', 'calendar_sync_consent_at', 'calendar_sync_consent_ip',
    'calendar_sync_consent_user_agent', 'calendar_sync_revoked_at',
    'calendar_sync_revocation_reason', 'digest_preference', 'profile_completion_percentage',
    'ai_profile_generated', 'e2e_run_id', 'telegram_chat_id', 'telegram_connected_at',
    'telegram_username', 'placement_profile_complete', 'plan', 'tenant_id'
  ],
  companies: [
    'name', 'logo_url', 'industry', 'website', 'linkedin_url', 'location',
    'verification_status', 'relationship_status', 'placement_owner_id', 'notes',
    'is_public', 'is_deleted', 'created_by', 'tenant_id'
  ],
  events: [
    'title', 'description', 'start_date', 'end_date', 'venue', 'is_virtual',
    'virtual_link', 'featured_image_url', 'is_featured', 'category', 'max_attendees',
    'is_published', 'tags', 'slug', 'agenda', 'event_type', 'cost', 'sponsors',
    'registration_url', 'registration_deadline', 'created_by', 'creator_id',
    'virtual_meeting_link', 'user_id', 'address', 'organizer_email', 'organizer_name',
    'organizer_phone', 'price', 'price_type', 'long_description', 'requirements',
    'amenities', 'gallery', 'status', 'additional_info', 'requires_approval', 'is_public',
    'registration_required', 'updated_by', 'location', 'rejection_reason', 'group_id',
    'short_description', 'featured_image_path', 'has_cost', 'sponsor_info',
    'allow_volunteering', 'allow_waitlist', 'tenant_id'
  ],
  jobs: [
    'title', 'company_name', 'company_id', 'location', 'job_type', 'description',
    'requirements', 'salary_range', 'application_url', 'contact_email', 'expires_at',
    'posted_by', 'is_active', 'education_required', 'required_skills', 'deadline',
    'experience_required', 'education_level', 'external_url', 'industry',
    'application_instructions', 'user_id', 'is_approved', 'apply_url', 'is_verified',
    'created_by', 'primary_role', 'approval_status', 'reviewed_by', 'reviewed_at',
    'is_rejected', 'rejection_reason', 'application_deadline', 'department',
    'experience_level', 'salary_min', 'salary_max', 'skills', 'status', 'open_at',
    'close_at', 'logo_url', 'education_requirements', 'contact_name', 'contact_phone',
    'shared_by_profile_id', 'raw_job_text', 'job_origin', 'employer_owner_id',
    'application_management_enabled', 'external_apply_url', 'archived_at', 'archived_by',
    'placement_drive_id', 'placement_visibility', 'placement_status', 'tenant_id'
  ]
};

export const SYSTEM_COLUMNS: Record<string, string[]> = {
  profiles: ['id', 'created_at', 'updated_at', 'is_profile_complete'],
  companies: ['id', 'created_at', 'updated_at'],
  events: ['id', 'created_at', 'updated_at'],
  jobs: ['id', 'created_at', 'updated_at', 'source_type']
};

export const NUMBER_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'graduation_year', 'expected_graduation_year', 'batch_year', 'years_experience',
    'max_mentees'
  ]),
  companies: new Set(),
  events: new Set(['max_attendees', 'price']),
  jobs: new Set(['salary_min', 'salary_max'])
};

export const BOOLEAN_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'is_verified', 'is_mentor', 'is_employer', 'is_admin', 'is_online', 'verified',
    'is_active', 'is_hidden', 'show_in_directory', 'is_available_for_mentorship',
    'is_data_purged', 'wants_job_alerts', 'placement_profile_complete'
  ]),
  companies: new Set(['is_public', 'is_deleted']),
  events: new Set([
    'is_virtual', 'is_featured', 'is_published', 'requires_approval', 'is_public',
    'registration_required', 'allow_volunteering', 'allow_waitlist', 'has_cost'
  ]),
  jobs: new Set([
    'is_active', 'is_approved', 'is_verified', 'application_management_enabled'
  ])
};

export const DATE_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'date_of_birth', 'verified_at', 'approved_at', 'blocked_at', 'deleted_at',
    'last_seen', 'telegram_connected_at'
  ]),
  companies: new Set(),
  events: new Set([
    'start_date', 'end_date', 'registration_deadline', 'start_at', 'end_at'
  ]),
  jobs: new Set([
    'expires_at', 'deadline', 'application_deadline', 'open_at', 'close_at',
    'archived_at', 'reviewed_at'
  ])
};

export function buildColumnMapping(
  targetTable: string,
  fields: string[],
  mappingConfig: Record<string, string> | null
): Record<string, string> {
  const targetCols = TARGET_COLUMNS[targetTable] || [];
  const normalizedTargets = new Map<string, string>();
  for (const col of targetCols) {
    normalizedTargets.set(normalizeHeader(col), col);
  }

  const fieldMap: Record<string, string> = {};
  fields.forEach((field, idx) => {
    const indexKey = String(idx);
    const userMapped =
      mappingConfig?.[indexKey] ||
      mappingConfig?.[field] ||
      mappingConfig?.[normalizeHeader(field)];

    if (userMapped && userMapped !== '') {
      fieldMap[field] = userMapped;
      return;
    }

    const normalizedField = normalizeHeader(field);
    const matched = normalizedTargets.get(normalizedField);
    if (matched) {
      fieldMap[field] = matched;
    }
  });

  return fieldMap;
}

export function mapRow(
  raw: Record<string, string>,
  fieldMap: Record<string, string>,
  targetTable: string
): Record<string, unknown> {
  const mapped: Record<string, unknown> = {};
  for (const [field, value] of Object.entries(raw)) {
    const target = fieldMap[field];
    if (!target) continue;
    mapped[target] = coerceValue(target, value, targetTable);
  }
  return mapped;
}

export function coerceValue(
  column: string,
  value: string,
  targetTable: string
): unknown {
  const v = value.trim();
  if (v === '') return null;

  if (BOOLEAN_COLUMNS[targetTable]?.has(column)) {
    const lower = v.toLowerCase();
    return lower === 'true' || lower === '1' || lower === 'yes';
  }

  if (NUMBER_COLUMNS[targetTable]?.has(column)) {
    const n = Number(v);
    if (!Number.isNaN(n)) return n;
    return v;
  }

  if (DATE_COLUMNS[targetTable]?.has(column)) {
    const d = parseDate(v);
    if (d) return d.toISOString();
    return v;
  }

  return v;
}

export function parseDate(value: string): Date | null {
  const v = value.trim();
  if (!v) return null;

  // Date-only
  if (/^\d{4}-\d{2}-\d{2}$/.test(v)) {
    const d = new Date(`${v}T00:00:00Z`);
    return Number.isNaN(d.getTime()) ? null : d;
  }

  // ISO-ish with possible space separator
  const normalized = v.replace(' ', 'T');
  const d = new Date(normalized);
  return Number.isNaN(d.getTime()) ? null : d;
}

export function isValidEmail(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

export function isValidUrl(url: string): boolean {
  return /^https?:\/\/[^\s<>"']+$/.test(url);
}

export function isValidUuid(value: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value);
}

export function normalizeCompanyName(name: string): string {
  return name
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

export function makeKey(
  targetTable: string,
  mapped: Record<string, unknown>,
  resolvedCompanyId?: string | null
): string | null {
  if (targetTable === 'profiles') {
    const email = String(mapped.email || '').toLowerCase().trim();
    return email || null;
  }
  if (targetTable === 'companies') {
    const name = String(mapped.name || '');
    return name ? normalizeCompanyName(name) : null;
  }
  if (targetTable === 'events') {
    const title = String(mapped.title || '').toLowerCase().trim();
    const start = String(mapped.start_date || '');
    return title && start ? `${title}|${start}` : null;
  }
  if (targetTable === 'jobs') {
    const title = String(mapped.title || '').toLowerCase().trim();
    const companyId = String(resolvedCompanyId || mapped.company_id || '');
    return title && companyId ? `${title}|${companyId}` : null;
  }
  return null;
}

export interface ValidateContext {
  targetTable: string;
  companyById: Map<string, { id: string; name: string }>;
  companyByName: Map<string, { id: string; name: string }>;
  userId: string;
}

export function validateRow(
  mapped: Record<string, unknown>,
  ctx: ValidateContext
): { valid: boolean; error?: string } {
  const { targetTable, companyById, companyByName, userId } = ctx;

  if (targetTable === 'profiles') {
    const email = String(mapped.email || '').toLowerCase().trim();
    if (!email) return { valid: false, error: 'email is required' };
    if (!isValidEmail(email)) return { valid: false, error: 'invalid email format' };

    mapped.email = email;

    const first = String(mapped.first_name || '').trim();
    const last = String(mapped.last_name || '').trim();
    if (!mapped.full_name || String(mapped.full_name).trim() === '') {
      const parts = [first, last].filter(Boolean);
      mapped.full_name = parts.join(' ');
    }

    // Default profile values to satisfy baseline constraints
    if (!mapped.role) mapped.role = 'alumni';
    if (mapped.is_active === undefined || mapped.is_active === null) mapped.is_active = true;
    if (mapped.is_approved === undefined || mapped.is_approved === null) mapped.is_approved = false;
    if (mapped.verified === undefined || mapped.verified === null) mapped.verified = false;
    if (mapped.approval_status === undefined || mapped.approval_status === null) mapped.approval_status = 'pending';
    if (mapped.is_deleted === undefined || mapped.is_deleted === null) mapped.is_deleted = false;
    if (mapped.max_mentees === undefined || mapped.max_mentees === null) mapped.max_mentees = 5;

    // chk_alumni_degree_program requires degree_program NOT NULL for alumni/student
    // chk_alumni_graduation_year requires graduation_year NOT NULL for alumni/student
    if ((mapped.role === 'alumni' || mapped.role === 'student') && !mapped.degree_program) {
      mapped.degree_program = 'BE';
    }
    if ((mapped.role === 'alumni' || mapped.role === 'student') && !mapped.graduation_year) {
      mapped.graduation_year = new Date().getFullYear();
    }

    return { valid: true };
  }

  if (targetTable === 'companies') {
    const name = String(mapped.name || '').trim();
    if (!name) return { valid: false, error: 'name is required' };
    mapped.name = name;

    const website = mapped.website ? String(mapped.website).trim() : '';
    if (website) {
      let normalized = website;
      if (!/^https?:\/\//i.test(normalized)) {
        normalized = `https://${normalized}`;
      }
      if (!isValidUrl(normalized)) {
        return { valid: false, error: 'website is not a valid URL' };
      }
      mapped.website = normalized;
    }

    if (mapped.is_public === undefined || mapped.is_public === null) mapped.is_public = true;
    if (mapped.is_deleted === undefined || mapped.is_deleted === null) mapped.is_deleted = false;

    return { valid: true };
  }

  if (targetTable === 'events') {
    const title = String(mapped.title || '').trim();
    if (!title) return { valid: false, error: 'title is required' };
    mapped.title = title;

    if (!mapped.start_date || String(mapped.start_date).trim() === '') {
      return { valid: false, error: 'start_date is required' };
    }
    const startIso = parseDate(String(mapped.start_date));
    if (!startIso) return { valid: false, error: 'start_date is not a valid date' };
    mapped.start_date = startIso.toISOString();

    if (!mapped.end_date || String(mapped.end_date).trim() === '') {
      mapped.end_date = mapped.start_date;
    } else {
      const endIso = parseDate(String(mapped.end_date));
      if (!endIso) return { valid: false, error: 'end_date is not a valid date' };
      mapped.end_date = endIso.toISOString();
    }

    if (!mapped.description || String(mapped.description).trim() === '') {
      mapped.description = '';
    }
    mapped.organizer_id = userId;
    mapped.created_by = userId;

    return { valid: true };
  }

  if (targetTable === 'jobs') {
    const title = String(mapped.title || '').trim();
    if (!title) return { valid: false, error: 'title is required' };
    mapped.title = title;

    let companyId: string | null = null;
    const providedCompanyId = String(mapped.company_id || '').trim();
    if (providedCompanyId && isValidUuid(providedCompanyId) && companyById.has(providedCompanyId)) {
      companyId = providedCompanyId;
    } else if (mapped.company_name) {
      const companyName = String(mapped.company_name).trim();
      const matched = companyByName.get(normalizeCompanyName(companyName));
      if (matched) {
        companyId = matched.id;
      } else {
        return { valid: false, error: `company not found: ${companyName}` };
      }
    } else {
      return { valid: false, error: 'company_id or company_name is required' };
    }

    mapped.company_id = companyId;
    mapped.company_name = null; // Avoid 23-char company_name check on jobs table
    mapped.posted_by = userId;
    mapped.created_by = userId;

    return { valid: true };
  }

  return { valid: false, error: `unsupported target table: ${targetTable}` };
}

export function prepareInsertData(
  targetTable: string,
  mapped: Record<string, unknown>,
  userId: string,
  tenantId: string
): Record<string, unknown> {
  const data: Record<string, unknown> = { tenant_id: tenantId };
  const system = new Set(SYSTEM_COLUMNS[targetTable] || []);

  for (const [key, value] of Object.entries(mapped)) {
    if (system.has(key)) continue;
    data[key] = value;
  }

  if (targetTable === 'profiles') {
    data.id = globalThis.crypto.randomUUID();
  }
  if (targetTable === 'companies') {
    data.created_by = userId;
  }
  if (targetTable === 'events') {
    data.organizer_id = userId;
    data.created_by = userId;
  }
  if (targetTable === 'jobs') {
    data.posted_by = userId;
    data.created_by = userId;
  }

  return data;
}

export function determinePredictedAction(
  row: RowResult,
  duplicateStrategy: DuplicateStrategy,
  validationMode: ValidationMode
): { action: RowResult['predictedAction']; errorMessage: string } {
  if (!row.valid) {
    return { action: 'error', errorMessage: row.errorMessage };
  }

  if (row.isDuplicate) {
    if (duplicateStrategy === 'skip') {
      return { action: 'skipped', errorMessage: '' };
    }
    if (duplicateStrategy === 'update') {
      return { action: 'updated', errorMessage: '' };
    }
    // error strategy
    if (validationMode === 'strict') {
      return { action: 'duplicate', errorMessage: 'Duplicate record' };
    }
    return { action: 'skipped', errorMessage: '' };
  }

  return { action: 'inserted', errorMessage: '' };
}
