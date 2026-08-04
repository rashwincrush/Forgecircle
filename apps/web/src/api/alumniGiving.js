// Alumni Giving Hub API
// Branch: feature/alumni-giving-hub-p0a
// Scope: Hub-and-spoke financial lifecycle. No provider SDKs.

import { supabase } from '../utils/supabase';
import { mapFeatureFlagError } from '../utils/featureFlagErrorMap';

// ============================================================================
// Giving Item CRUD
// ============================================================================

export async function createAlumniGivingItem(payload) {
  const { data, error } = await supabase.rpc('create_alumni_giving_item', {
    p_title: payload.title,
    p_description: payload.description || null,
    p_purpose_type: payload.purposeType || 'institution_general',
    p_goal_amount: payload.goalAmount || null,
    p_currency: payload.currency || 'INR',
    p_payment_mode: payload.paymentMode || 'manual',
    p_manual_instructions: payload.manualInstructions || null,
    p_reference_label: payload.referenceLabel || null,
    p_requires_proof: payload.requiresProof ?? true,
    p_is_refundable: payload.isRefundable ?? false,
    p_refund_policy: payload.refundPolicy || null,
    p_allow_anonymous: payload.allowAnonymous ?? false,
    p_allow_students: payload.allowStudents ?? false,
    p_allow_employers: payload.allowEmployers ?? false,
    p_compliance_disclaimer: payload.complianceDisclaimer || null,
    p_starts_at: payload.startsAt || null,
    p_ends_at: payload.endsAt || null,
  });
  if (error) {
    const { isFlagDenied, isTierDenied, message } = mapFeatureFlagError(error);
    if (isFlagDenied || isTierDenied) {
      const friendlyError = new Error(message);
      friendlyError.code = isFlagDenied ? 'FEATURE_DISABLED' : 'TIER_DENIED';
      throw friendlyError;
    }
    throw error;
  }
  return data;
}

export async function getAlumniGivingItemsForEntity(linkType, linkedEntityId) {
  const { data, error } = await supabase.rpc('get_alumni_giving_items_for_entity', {
    p_link_type: linkType,
    p_linked_entity_id: linkedEntityId,
  });
  if (error) throw error;
  return data || [];
}

export async function listActiveAlumniGivingItems() {
  // Use the RPC that returns stats + items instead of direct table access
  const { data, error } = await supabase.rpc('list_active_alumni_giving_items_with_stats');
  if (error) throw error;
  return data || [];
}

export async function listActiveAlumniGivingItemsWithStats() {
  const { data, error } = await supabase.rpc('list_active_alumni_giving_items_with_stats');
  if (error) throw error;
  return data || [];
}

export async function listAllAlumniGivingItems() {
  const { data, error } = await supabase.rpc('list_all_alumni_giving_items_with_stats');
  if (error) throw error;
  return data || [];
}

export async function updateAlumniGivingItemStatus(itemId, newStatus) {
  const { data, error } = await supabase.rpc('update_alumni_giving_item_status', {
    p_item_id: itemId,
    p_new_status: newStatus,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// Legacy Bridge (P0D)
// ============================================================================

export async function ensureAlumniGivingItemForEventPayment(eventId) {
  const { data, error } = await supabase.rpc('ensure_alumni_giving_item_for_event_payment', {
    p_event_id: eventId,
  });
  if (error) throw error;
  return data;
}

export async function ensureAlumniGivingItemForGroupCampaign(campaignId) {
  const { data, error } = await supabase.rpc('ensure_alumni_giving_item_for_group_campaign', {
    p_campaign_id: campaignId,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// P0E: Backfill Dry Run & Validation
// ============================================================================

export async function inventoryLegacyAlumniGivingData() {
  const { data, error } = await supabase.rpc('inventory_legacy_alumni_giving_data');
  if (error) throw error;
  return data;
}

export async function backfillLegacyEventPayments(dryRun = true) {
  const { data, error } = await supabase.rpc('backfill_legacy_event_payments', {
    dry_run: dryRun,
  });
  if (error) throw error;
  return data;
}

export async function backfillLegacyGroupCampaigns(dryRun = true) {
  const { data, error } = await supabase.rpc('backfill_legacy_group_campaigns', {
    dry_run: dryRun,
  });
  if (error) throw error;
  return data;
}

export async function validateBackfillStatus() {
  const { data, error } = await supabase.rpc('validate_backfill_status');
  if (error) throw error;
  return data;
}

export async function getAlumniGivingItemById(itemId) {
  const { data, error } = await supabase.rpc('get_alumni_giving_item_by_id', {
    p_item_id: itemId,
  });
  if (error) throw error;
  return data;
}

export async function getAlumniGivingItemStats(itemId) {
  const { data, error } = await supabase.rpc('get_alumni_giving_item_stats', {
    p_item_id: itemId,
  });
  if (error) throw error;
  if (!data || data.length === 0) {
    return { totalRaised: 0, contributorCount: 0 };
  }
  return {
    totalRaised: parseFloat(data[0].total_raised || 0),
    contributorCount: parseInt(data[0].contributor_count || 0, 10),
  };
}

// ============================================================================
// Contributions
// ============================================================================

export async function submitAlumniGivingContribution({
  givingItemId,
  amount,
  proofReference,
  isAnonymous = false,
  contributorNote,
  proofUploadUrl,
}) {
  const { data, error } = await supabase.rpc('submit_alumni_giving_contribution', {
    p_giving_item_id: givingItemId,
    p_amount: amount,
    p_proof_reference: proofReference?.trim() || null,
    p_is_anonymous: !!isAnonymous,
    p_contributor_note: contributorNote?.trim() || null,
    p_proof_upload_url: proofUploadUrl?.trim() || null,
  });
  if (error) throw error;
  return data;
}

/**
 * P2 fix: Notify admins that a new contribution needs verification.
 * Uses notify_user RPC (SECURITY DEFINER) to bypass RLS — direct inserts
 * are blocked by notifications_insert_via_function policy when recipient_id ≠ auth.uid().
 * Fire-and-forget — must not crash the parent workflow.
 * @param {{ givingItemId: string, itemTitle: string, amount: number, contributorName?: string }} params
 * @returns {Promise<{ error: any | null }>}
 */
export async function notifyAdminsAlumniGivingContribution({ givingItemId, itemTitle, amount, contributorName }) {
  try {
    const { data: adminIds, error: adminErr } = await supabase.rpc('get_admin_recipient_ids');
    if (adminErr || !adminIds || adminIds.length === 0) return { error: adminErr || 'no admins' };

    const formattedAmount = Number(amount).toLocaleString('en-IN');
    const displayName = contributorName || 'A contributor';
    const title = 'Alumni Giving Contribution Submitted';
    const message = `${displayName} submitted a contribution of ₹${formattedAmount} to "${itemTitle}". Verification required.`;
    const metadata = { giving_item_id: givingItemId, item_title: itemTitle, amount, entity_type: 'alumni_giving' };

    // Use notify_user RPC for each admin (SECURITY DEFINER bypasses RLS)
    const results = await Promise.all(
      adminIds.map((adminId) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: adminId,
          p_type: 'alumni_giving_contribution',
          p_title: title,
          p_message: message,
          p_metadata: metadata,
        })
      )
    );
    const firstError = results.find((r) => r.error)?.error || null;
    return { error: firstError };
  } catch (e) {
    return { error: e };
  }
}

export async function verifyAlumniGivingContribution({ contributionId, decision, notes }) {
  const { data, error } = await supabase.rpc('verify_alumni_giving_contribution', {
    p_contribution_id: contributionId,
    p_decision: decision,
    p_notes: notes?.trim() || null,
  });
  if (error) throw error;
  return data;
}

export async function confirmAlumniGivingContribution({ contributionId }) {
  const { data, error } = await supabase.rpc('confirm_alumni_giving_contribution', {
    p_contribution_id: contributionId,
  });
  if (error) throw error;
  return data;
}

export async function getMyAlumniGivingContributions() {
  const { data, error } = await supabase.rpc('get_my_alumni_giving_contributions');
  if (error) throw error;
  return data || [];
}

export async function getAlumniGivingAdminQueue(statusFilter) {
  const { data, error } = await supabase.rpc('get_alumni_giving_admin_queue', {
    p_status_filter: statusFilter || null,
  });
  if (error) throw error;
  return data || [];
}

// ============================================================================
// Enterprise: Audit Export (SIEM / GDPR)
// ============================================================================

export async function exportAlumniGivingAuditEvents({
  startDate = null,
  endDate = null,
  itemId = null,
  limit = 1000,
}) {
  const { data, error } = await supabase.rpc('export_alumni_giving_audit_events', {
    p_start_date: startDate,
    p_end_date: endDate,
    p_item_id: itemId,
    p_limit: limit,
  });
  if (error) throw error;
  return data || [];
}

export async function exportAlumniGivingAnalytics({
  startDate = null,
  endDate = null,
  itemId = null,
  limit = 1000,
}) {
  const { data, error } = await supabase.rpc('export_alumni_giving_analytics', {
    p_start_date: startDate,
    p_end_date: endDate,
    p_item_id: itemId,
    p_limit: limit,
  });
  if (error) throw error;
  return data || [];
}

// ============================================================================
// Recurring Contribution Schedules
// ============================================================================

export async function createRecurringSchedule({ givingItemId, amount, currency, frequency, endDate, maxReminders }) {
  const { data, error } = await supabase.rpc('create_recurring_schedule', {
    p_giving_item_id: givingItemId,
    p_amount: amount,
    p_currency: currency || 'INR',
    p_frequency: frequency || 'monthly',
    p_end_date: endDate || null,
    p_max_reminders: maxReminders || 12,
  });
  if (error) throw error;
  return data;
}

export async function getMyRecurringSchedules() {
  const { data, error } = await supabase.rpc('get_my_recurring_schedules');
  if (error) throw error;
  return data || [];
}

export async function cancelRecurringSchedule(scheduleId) {
  const { data, error } = await supabase.rpc('cancel_recurring_schedule', {
    p_schedule_id: scheduleId,
  });
  if (error) throw error;
  return data;
}

export async function advanceRecurringSchedule(scheduleId) {
  const { data, error } = await supabase.rpc('advance_recurring_schedule', {
    p_schedule_id: scheduleId,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// White-Label Branding
// ============================================================================

export async function getOrgBranding() {
  const { data, error } = await supabase.rpc('get_org_branding');
  if (error) throw error;
  return data || {};
}

export async function updateOrgBranding(branding) {
  const { data, error } = await supabase.rpc('update_org_branding', {
    p_org_branding: branding,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// Public Leaderboard
// ============================================================================

export async function getAlumniGivingLeaderboard(limit = 20) {
  const { data, error } = await supabase.rpc('get_alumni_giving_leaderboard', {
    p_limit: limit,
  });
  if (error) throw error;
  return data || [];
}

// ============================================================================
// Item Links (direct table access for linking items to entities)
// ============================================================================

export async function createAlumniGivingItemLink({ givingItemId, linkType, linkedEntityId, isPrimary, displayContext }) {
  const { data, error } = await supabase
    .from('alumni_giving_item_links')
    .insert({
      giving_item_id: givingItemId,
      link_type: linkType,
      linked_entity_id: linkedEntityId,
      is_primary: isPrimary ?? false,
      display_context: displayContext || 'full',
    })
    .select()
    .single();
  if (error) throw error;
  return data;
}

export async function fetchItemLinks(givingItemId) {
  const { data, error } = await supabase
    .from('alumni_giving_item_links')
    .select('*')
    .eq('giving_item_id', givingItemId)
    .order('is_primary', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function fetchEntityLinks(linkType, linkedEntityId) {
  const { data, error } = await supabase
    .from('alumni_giving_item_links')
    .select(`
      *,
      giving_item:alumni_giving_items(*)
    `)
    .eq('link_type', linkType)
    .eq('linked_entity_id', linkedEntityId);
  if (error) throw error;
  return data || [];
}

// ============================================================================
// Contribution Edit & Delete (pending contributions only)
// ============================================================================

export async function updateAlumniGivingContribution({ p_contribution_id, p_contributor_note, p_is_anonymous }) {
  const { data, error } = await supabase.rpc('update_alumni_giving_contribution', {
    p_contribution_id,
    p_contributor_note,
    p_is_anonymous,
  });
  if (error) throw error;
  return data;
}

export async function deleteAlumniGivingContribution({ p_contribution_id }) {
  const { data, error } = await supabase.rpc('delete_alumni_giving_contribution', {
    p_contribution_id,
  });
  if (error) throw error;
  return data;
}
