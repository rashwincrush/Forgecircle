// Alumni Giving Hub API
// Branch: feature/alumni-giving-hub-p0a
// Scope: Hub-and-spoke financial lifecycle. No provider SDKs.

import { supabase } from '../utils/supabase';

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
  if (error) throw error;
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
  const { data, error } = await supabase
    .from('alumni_giving_items')
    .select('*')
    .eq('status', 'active')
    .order('created_at', { ascending: false });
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
  const { data, error } = await supabase
    .from('alumni_giving_items')
    .select('*')
    .eq('id', itemId)
    .single();
  if (error) throw error;
  return data;
}

export async function getAlumniGivingItemStats(itemId) {
  const { data, error } = await supabase
    .from('alumni_giving_contributions')
    .select('amount, contributor_id')
    .eq('giving_item_id', itemId)
    .in('status', ['admin_verified', 'confirmed']);
  if (error) throw error;
  const totalRaised = (data || []).reduce((sum, c) => sum + parseFloat(c.amount || 0), 0);
  const contributorCount = new Set((data || []).map((c) => c.contributor_id)).size;
  return { totalRaised, contributorCount };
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
