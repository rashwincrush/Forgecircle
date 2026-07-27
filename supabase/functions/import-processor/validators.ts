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

// Canonical forge columns that can be imported for each target table.
export const TARGET_COLUMNS: Record<string, string[]> = {
  profiles: [
    'id', 'tenant_id', 'email', 'full_name', 'avatar_url',
    'lifecycle_status', 'is_deleted', 'first_name', 'last_name', 'graduation_year',
    'expected_graduation_year', 'degree_program', 'degree_code', 'department_id', 'company_name',
    'current_job_title', 'current_position', 'company_size', 'industry', 'location',
    'linkedin_url', 'twitter_url', 'website_url', 'company_website', 'resume_url',
    'about', 'bio', 'headline', 'phone', 'phone_number',
    'is_profile_complete', 'onboarding_completed_at', 'onboarding_skipped', 'onboarding_completed', 'show_in_directory',
    'is_available_for_mentorship', 'is_private', 'show_email', 'show_phone', 'show_contact_info',
    'searchable_in_directory', 'profile_visibility', 'wants_job_alerts', 'mentorship_topics', 'default_tenant_id',
    'created_at', 'updated_at', 'whatsapp_phone', 'whatsapp_connected_at',
  ],
  companies: [
    'id', 'tenant_id', 'name', 'website', 'description', 'logo_url', 'status',
    'is_featured', 'created_by', 'created_at', 'updated_at',
  ],
  events: [
    'id', 'tenant_id', 'title', 'description', 'short_description', 'long_description',
    'start_date', 'end_date', 'start_at', 'end_at', 'venue', 'location', 'is_virtual',
    'virtual_link', 'virtual_meeting_link', 'organizer_id', 'created_by', 'updated_by',
    'featured_image_url', 'featured_image_path', 'is_featured', 'is_published', 'is_public',
    'is_approved', 'is_rejected', 'approval_status', 'rejection_reason', 'requires_approval',
    'registration_required', 'registration_url', 'registration_deadline', 'category', 'event_type',
    'status', 'max_attendees', 'price', 'price_type', 'cost', 'has_cost', 'sponsors',
    'sponsor_info', 'tags', 'requirements', 'amenities', 'gallery', 'agenda', 'additional_info',
    'allow_volunteering', 'allow_waitlist', 'group_id', 'reviewed_by', 'reviewed_at', 'metadata',
    'created_at', 'updated_at', 'visibility',
  ],
  jobs: [
    'id', 'tenant_id', 'title', 'description', 'location', 'job_type', 'company_id',
    'placement_drive_id', 'created_by', 'updated_by', 'status', 'is_active', 'is_approved',
    'is_rejected', 'approval_status', 'rejection_reason', 'reviewed_by', 'reviewed_at',
    'application_deadline', 'salary_min', 'salary_max', 'currency', 'skills', 'requirements',
    'experience_required', 'education_required', 'education_level', 'external_url', 'application_url',
    'apply_url', 'external_apply_url', 'application_instructions', 'contact_email', 'contact_name',
    'contact_phone', 'is_verified', 'published_at', 'opens_at', 'closes_at', 'archived_at',
    'archived_by', 'job_origin', 'employer_owner_id', 'co_owner_id', 'placement_visibility',
    'placement_status', 'metadata', 'created_at', 'updated_at', 'company_name',
  ]
};

// Legacy / alias column names → canonical forge column names.
// An empty string value means "ignore this legacy column".
export const COLUMN_ALIASES: Record<string, Record<string, string>> = {
  profiles: {
    degree: 'degree_program',
    major: 'degree_code',
    major_specialization: 'degree_code',
    specialization: 'degree_code',
    batch_year: 'graduation_year',
    batch: 'graduation_year',
    job_title: 'current_job_title',
    primary_role: 'current_job_title',
    profession: 'current_job_title',
    company: 'company_name',
    current_company: 'company_name',
    current_location: 'location',
    biography: 'bio',
    achievements: 'bio',
    education: 'bio',
    work_experience: 'bio',
    experience: 'bio',
    website: 'website_url',
    phone: 'phone_number',
    is_mentor: 'is_available_for_mentorship',
    mentor_availability: 'is_available_for_mentorship',
    is_approved: '_is_approved',
    verified: '_verified',
    approval_status: '_approval_status',
    alumni_verification_status: '_approval_status',
    is_active: '_is_active',
    role: '_role',
    skills: 'mentorship_topics',
    interests: 'mentorship_topics',
    languages: 'mentorship_topics',
    mentor_topics: 'mentorship_topics',
    is_online: 'onboarding_completed',
    is_active: 'onboarding_completed',
    verified: 'onboarding_completed',
    is_verified: 'onboarding_completed',
    is_hidden: 'is_private',
    privacy_level: 'profile_visibility',
    privacy_settings: 'profile_visibility',
    visibility: 'profile_visibility',
    social_links: 'linkedin_url',
    positions: 'current_position',
    resume_url: 'resume_url',
    about: 'about',
    company_website: 'company_website',
    company_size: 'company_size',
    is_admin: '',
    is_employer: '',
    account_type: '',
    student_id: '',
    facebook_id: '',
    username: '',
    years_experience: '',
    date_of_birth: '',
    company_location: '',
    is_data_purged: '',
    blocked_at: '',
    blocked_reason: '',
    version: '',
    calendar_sync_enabled: '',
    calendar_sync_provider: '',
    calendar_sync_consent: '',
    calendar_sync_consent_at: '',
    calendar_sync_consent_ip: '',
    calendar_sync_consent_user_agent: '',
    calendar_sync_revoked_at: '',
    calendar_sync_revocation_reason: '',
    digest_preference: '',
    profile_completion_percentage: '',
    ai_profile_generated: '',
    e2e_run_id: '',
    telegram_chat_id: '',
    telegram_connected_at: '',
    telegram_username: '',
    placement_profile_complete: '',
    plan: '',
    avatar_path: '',
    avatar_source: '',
    avatar_storage_bucket: '',
    approved_at: '',
    approval_reason: '',
    approval_reviewed_by: '',
    approval_reviewed_at: '',
    verified_by: '',
    extra: '',
    last_seen: '',
  },
  companies: {
    linkedin_url: 'website',
    industry: 'description',
    location: 'description',
    notes: 'description',
    verification_status: 'status',
    relationship_status: 'status',
    placement_owner_id: 'created_by',
    is_public: 'is_featured',
    is_deleted: '',
  },
  events: {
    user_id: 'organizer_id',
    creator_id: 'created_by',
    address: 'venue',
    organizer_email: 'additional_info',
    organizer_name: 'additional_info',
    organizer_phone: 'additional_info',
    slug: '',
  },
  jobs: {
    salary_range: 'salary_min',
    deadline: 'application_deadline',
    required_skills: 'skills',
    education_requirements: 'requirements',
    experience_level: 'experience_required',
    raw_job_text: 'metadata',
    user_id: 'created_by',
    shared_by_profile_id: 'created_by',
    posted_by: 'created_by',
    primary_role: 'title',
    department: 'requirements',
    application_management_enabled: '',
    open_at: 'opens_at',
    close_at: 'closes_at',
    expires_at: 'closes_at',
  },
};

export const SYSTEM_COLUMNS: Record<string, string[]> = {
  profiles: ['id', 'created_at', 'updated_at', 'is_profile_complete', 'max_mentees'],
  companies: ['id', 'created_at', 'updated_at'],
  events: ['id', 'created_at', 'updated_at'],
  jobs: ['id', 'created_at', 'updated_at', 'source_type']
};

export const NUMBER_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'graduation_year', 'expected_graduation_year', 'max_mentees'
  ]),
  companies: new Set(),
  events: new Set(['max_attendees', 'price']),
  jobs: new Set(['salary_min', 'salary_max'])
};

export const BOOLEAN_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'is_deleted', 'is_profile_complete', 'onboarding_skipped', 'onboarding_completed',
    'show_in_directory', 'is_available_for_mentorship', 'is_private', 'show_email',
    'show_phone', 'show_contact_info', 'searchable_in_directory', 'wants_job_alerts',
    '_is_approved', '_verified', '_is_active'
  ]),
  companies: new Set(['is_featured']),
  events: new Set([
    'is_virtual', 'is_featured', 'is_published', 'is_public', 'requires_approval',
    'registration_required', 'allow_volunteering', 'allow_waitlist', 'has_cost'
  ]),
  jobs: new Set([
    'is_active', 'is_approved', 'is_rejected', 'is_verified'
  ])
};

export const DATE_COLUMNS: Record<string, Set<string>> = {
  profiles: new Set([
    'onboarding_completed_at', 'whatsapp_connected_at'
  ]),
  companies: new Set(),
  events: new Set([
    'start_date', 'end_date', 'start_at', 'end_at', 'registration_deadline', 'reviewed_at'
  ]),
  jobs: new Set([
    'application_deadline', 'reviewed_at', 'published_at', 'opens_at', 'closes_at', 'archived_at'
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

  const aliases = COLUMN_ALIASES[targetTable] || {};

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

    // First honor legacy aliases, then match canonical target columns.
    const aliased = aliases[normalizedField];
    if (aliased !== undefined) {
      if (aliased !== '') {
        fieldMap[field] = aliased;
      }
      return;
    }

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

    // Default profile values for forge canonical schema
    if (mapped.is_deleted === undefined || mapped.is_deleted === null) mapped.is_deleted = false;
    if (mapped.max_mentees === undefined || mapped.max_mentees === null) mapped.max_mentees = 5;

    // Map legacy approval flags to lifecycle_status
    if (!mapped.lifecycle_status) {
      const approved = mapped._is_approved === true || mapped._verified === true ||
                       mapped._approval_status === 'approved' || mapped._is_active === true ||
                       mapped._role === 'alumni' || mapped._role === 'student';
      mapped.lifecycle_status = approved ? 'active' : 'pending';
    }

    // Best-effort degree/graduation defaults for alumni/student style records
    if (!mapped.degree_program) {
      mapped.degree_program = 'BE';
    }
    if (!mapped.graduation_year) {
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

    if (mapped.status === undefined || mapped.status === null) mapped.status = 'active';
    if (mapped.is_featured === undefined || mapped.is_featured === null) mapped.is_featured = false;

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
    // Strip internal validation-only aliases (legacy role/approval flags)
    if (key.startsWith('_')) continue;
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
    data.created_by = userId;
    delete data.company_name;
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
