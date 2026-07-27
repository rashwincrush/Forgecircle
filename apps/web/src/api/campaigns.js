// Campaign API — Group Campaigns (provider-free)
// Branch: feature/group-campaigns-ui-manual-mock
// Scope: manual/mock mode only. No provider SDKs, no real money processing.

import { supabase } from '../utils/supabase';

/**
 * Client-side guard for admin-only campaign functions.
 * RLS remains the source of truth, but this prevents non-admins from
 * accidentally calling admin-only operations and gives a clear error.
 */
async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const { data: prof } = await supabase
    .schema('public')
    .from('platform_memberships')
    .select('platform_role')
    .eq('user_id', user.id)
    .in('platform_role', ['platform_owner', 'platform_admin', 'implementation_officer'])
    .maybeSingle();
  const role = prof?.platform_role;
  if (!role) {
    const err = new Error('Admin access required for this operation.');
    err.code = 'ADMIN_REQUIRED';
    throw err;
  }
}

// ============================================================================
// Campaign CRUD (RLS-protected: group admin or platform admin only)
// ============================================================================
// NOTE: updateCampaignStatus and updateCampaign are intentionally removed.
// Campaign status transitions (draft -> active, etc.) require a backend RPC
// with audit logging. This will be added in Phase 3B as review_campaign RPC.
// Until then, campaign creators can edit draft metadata; status changes are
// not supported from the frontend.

export async function fetchGroupCampaigns(groupId) {
  const { data, error } = await supabase
    .schema('public').from('group_campaigns')
    .select(`
      *,
      creator:profiles(id, full_name, first_name, last_name, avatar_url)
    `)
    .eq('group_id', groupId)
    .order('created_at', { ascending: false })
    .limit(100);
  if (error) throw error;
  return data || [];
}

export async function fetchCampaignById(campaignId) {
  const { data, error } = await supabase
    .schema('public').from('group_campaigns')
    .select(`
      *,
      creator:profiles(id, full_name, first_name, last_name, avatar_url),
      reviewer:profiles(id, full_name, first_name, last_name)
    `)
    .eq('id', campaignId)
    .maybeSingle();
  if (error) throw error;
  return data || null;
}

export async function createCampaign({
  groupId,
  title,
  description,
  goalAmount,
  currency = 'INR',
  startsAt,
  endsAt,
  complianceDisclaimer,
  allowAnonymous = false,
}) {
  const { data, error } = await supabase
    .schema('public').from('group_campaigns')
    .insert({
      group_id: groupId,
      title: title.trim(),
      description: description?.trim() || null,
      goal_amount: goalAmount ?? null,
      currency,
      starts_at: startsAt ? new Date(startsAt).toISOString() : null,
      ends_at: endsAt ? new Date(endsAt).toISOString() : null,
      compliance_disclaimer: complianceDisclaimer?.trim() || null,
      allow_anonymous: allowAnonymous,
      status: 'draft',
    })
    .select()
    .single();
  if (error) throw error;
  return data;
}

// ============================================================================
// Campaign Review (RPC only — no direct status updates)
// ============================================================================

export async function reviewCampaign({ campaignId, decision, notes }) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('review_campaign', {
    p_campaign_id: campaignId,
    p_decision: decision,
    p_notes: notes?.trim() || null,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// Admin queue helpers
// ============================================================================

export async function fetchAllCampaigns({ status } = {}) {
  await requireAdmin();
  let query = supabase
    .schema('public').from('group_campaigns')
    .select(`
      *,
      creator:profiles(id, full_name, first_name, last_name, avatar_url),
      group:groups(id, name)
    `)
    .order('created_at', { ascending: false });
  if (status) {
    query = query.eq('status', status);
  }
  const { data, error } = await query;
  if (error) throw error;
  return data || [];
}

// ============================================================================
// Campaign Contributions (RLS-protected + RPC for mutations)
// ============================================================================

export async function fetchCampaignContributions(campaignId) {
  const { data, error } = await supabase
    .schema('public').from('campaign_contributions')
    .select(`
      *,
      contributor:profiles(id, full_name, first_name, last_name, avatar_url)
    `)
    .eq('campaign_id', campaignId)
    .order('created_at', { ascending: false })
    .limit(100);
  if (error) throw error;
  return data || [];
}

export async function fetchMyCampaignContributions(userId) {
  const { data, error } = await supabase
    .schema('public').from('campaign_contributions')
    .select(`
      *,
      campaign:group_campaigns(id, title, group_id, status)
    `)
    .eq('contributor_id', userId)
    .order('created_at', { ascending: false })
    .limit(100);
  if (error) throw error;
  return data || [];
}

export async function submitCampaignContribution({
  campaignId,
  amount,
  isAnonymous = false,
  contributorNote,
  proofReference,
  proofUploadUrl,
}) {
  const { data, error } = await supabase.rpc('submit_campaign_contribution', {
    p_campaign_id: campaignId,
    p_amount: amount,
    p_is_anonymous: !!isAnonymous,
    p_donor_note: contributorNote?.trim() || null,
    p_proof_reference: proofReference?.trim() || null,
    p_proof_upload_url: proofUploadUrl?.trim() || null,
  });
  if (error) throw error;
  return data;
}

export async function verifyCampaignContribution({
  contributionId,
  decision,
  notes,
}) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('verify_campaign_contribution', {
    p_contribution_id: contributionId,
    p_decision: decision,
    p_notes: notes?.trim() || null,
  });
  if (error) throw error;
  return data;
}

export async function confirmCampaignContribution(contributionId) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('confirm_campaign_contribution', {
    p_contribution_id: contributionId,
  });
  if (error) throw error;
  return data;
}

// ============================================================================
// Aggregates
// ============================================================================

export async function getCampaignStats(campaignId) {
  const { data, error } = await supabase
    .schema('public').from('campaign_contributions')
    .select('amount')
    .eq('campaign_id', campaignId)
    .in('status', ['admin_verified', 'confirmed']);
  if (error) throw error;
  const total = (data || []).reduce((sum, row) => sum + (parseFloat(row.amount) || 0), 0);
  const count = (data || []).length;
  return { totalRaised: total, verifiedContributorCount: count };
}
