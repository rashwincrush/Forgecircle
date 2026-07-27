// Single source of truth for user-editable profile field filtering.
// Used by all frontend self-serve profile update paths as defense-in-depth
// against approval_status / plan / verified self-escalation.
// Note: profiles.role and profiles.is_admin columns were dropped in SSOT migration,
// but remain in the blocklist as defense-in-depth against future re-introduction.

// Privileged columns that must never be mutated by a normal user through self-serve
// profile update paths. Admins change these via dedicated RPCs or admin flows.
export const ADMIN_ONLY_PROFILE_FIELDS = [
  'role',
  'is_admin',
  'approval_status',
  'is_approved',
  'is_deleted',
  'is_hidden',
  'is_active',
  'plan',
  'verified',
  'is_mentor',
  'is_employer',
  'is_data_purged',
  'is_profile_complete',
  'account_type',
  'admin_notes',
  'blocked_at',
  'blocked_reason',
  'warned_until',
  'warning_reason',
  'warned_at',
  'warning_count',
  'escalated_for_block',
  'version',
  'e2e_run_id',
  'verification_reviewed_by',
  'verification_reviewed_at',
  'verified_by',
  'verified_at',
  'approved_at',
  'approval_reason',
  'rejected_by',
  'rejection_date',
  'rejection_comment',
  'rejection_reason',
  'deleted_by',
  'deleted_at',
  'approval_reviewed_by',
  'approval_reviewed_at',
  'whatsapp_phone',
  'whatsapp_connected_at',
  'placement_profile_complete',
  'calendar_sync_enabled',
  'calendar_sync_provider',
  'calendar_sync_consent',
  'calendar_sync_consent_at',
  'calendar_sync_consent_ip',
  'calendar_sync_consent_user_agent',
  'calendar_sync_revoked_at',
  'calendar_sync_revocation_reason',
  'alumni_verification_status',
  'lifecycle_status',
  'tenant_id',
  'default_tenant_id',
  'id',
  'created_at',
];

function sanitizePatch(patch) {
  const out = {};
  Object.entries(patch || {}).forEach(([k, v]) => {
    if (v === undefined) return;
    out[k] = v;
  });
  return out;
}

/**
 * Remove privileged/admin-only fields from a profile patch.
 * Keeps undefined-stripping behavior so Supabase only receives real columns.
 * @param {Record<string, any>} patch
 * @returns {Record<string, any>}
 */
export function filterUserEditableProfileFields(patch) {
  const out = sanitizePatch(patch);
  for (const key of ADMIN_ONLY_PROFILE_FIELDS) {
    delete out[key];
  }
  return out;
}

/**
 * Returns true if the supplied field name is a privileged/admin-only profile column.
 * @param {string} fieldName
 * @returns {boolean}
 */
export function isAdminOnlyProfileField(fieldName) {
  return ADMIN_ONLY_PROFILE_FIELDS.includes(fieldName);
}
