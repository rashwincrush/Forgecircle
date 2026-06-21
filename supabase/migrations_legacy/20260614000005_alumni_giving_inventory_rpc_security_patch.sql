-- ============================================================================
-- Alumni Giving Hub — Inventory Legacy Data RPC Security Patch
-- Date: 2026-06-14
-- Scope: Add explicit admin guard to inventory_legacy_alumni_giving_data() RPC.
-- Reason: Defense-in-depth. Admin-only RPCs must reject non-admin callers
--         regardless of frontend route guards or RLS table policies.
-- Risk: None. The RPC is only called from admin backfill/audit contexts.
-- Rollback: Replace function with pre-patch definition (remove admin check).
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.inventory_legacy_alumni_giving_data()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_event_settings_count int;
  v_event_records_count int;
  v_campaigns_count int;
  v_campaign_contributions_count int;
  v_hub_event_items int;
  v_hub_event_links int;
  v_hub_campaign_items int;
  v_hub_campaign_links int;
  v_hub_event_contributions int;
  v_hub_campaign_contributions int;
  v_missing_event_items int;
  v_missing_campaign_items int;
  v_orphan_event_links int;
  v_orphan_campaign_links int;
  v_duplicate_hub_items int;
  v_amount_mismatch_count int;
  v_invalid_fk_event_records int;
  v_invalid_fk_campaign_contributions int;
BEGIN
  -- Defense-in-depth: reject non-admin callers explicitly
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT count(*) INTO v_event_settings_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_event_records_count FROM public.event_payment_records;
  SELECT count(*) INTO v_campaigns_count FROM public.group_campaigns;
  SELECT count(*) INTO v_campaign_contributions_count FROM public.campaign_contributions;

  SELECT count(*) INTO v_hub_event_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_event_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_campaign_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_campaign_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_event_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_hub_campaign_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'campaign_contribution';

  SELECT count(*) INTO v_missing_event_items
  FROM public.event_payment_settings eps
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'event_payment_settings'
      AND agi.legacy_source_id = eps.event_id
  );

  SELECT count(*) INTO v_missing_campaign_items
  FROM public.group_campaigns gc
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'group_campaign'
      AND agi.legacy_source_id = gc.id
  );

  SELECT count(*) INTO v_orphan_event_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'event'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_orphan_campaign_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'group'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_duplicate_hub_items
  FROM (
    SELECT legacy_source_type, legacy_source_id
    FROM public.alumni_giving_items
    WHERE legacy_source_type IS NOT NULL
    GROUP BY legacy_source_type, legacy_source_id
    HAVING count(*) > 1
  ) dups;

  SELECT count(*) INTO v_amount_mismatch_count
  FROM public.event_payment_settings eps
  JOIN public.alumni_giving_items agi ON agi.legacy_source_type = 'event_payment_settings'
    AND agi.legacy_source_id = eps.event_id
  WHERE agi.goal_amount IS DISTINCT FROM eps.amount;

  SELECT count(*) INTO v_invalid_fk_event_records
  FROM public.event_payment_records epr
  WHERE NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = epr.event_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = epr.user_id);

  SELECT count(*) INTO v_invalid_fk_campaign_contributions
  FROM public.campaign_contributions cc
  WHERE NOT EXISTS (SELECT 1 FROM public.group_campaigns gc WHERE gc.id = cc.campaign_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = cc.contributor_id);

  v_result := jsonb_build_object(
    'legacy_sources', jsonb_build_object(
      'event_payment_settings', v_event_settings_count,
      'event_payment_records', v_event_records_count,
      'group_campaigns', v_campaigns_count,
      'campaign_contributions', v_campaign_contributions_count
    ),
    'hub_targets', jsonb_build_object(
      'event_items', v_hub_event_items,
      'event_links', v_hub_event_links,
      'campaign_items', v_hub_campaign_items,
      'campaign_links', v_hub_campaign_links,
      'event_contributions', v_hub_event_contributions,
      'campaign_contributions', v_hub_campaign_contributions
    ),
    'gaps', jsonb_build_object(
      'missing_event_items', v_missing_event_items,
      'missing_campaign_items', v_missing_campaign_items,
      'orphan_event_links', v_orphan_event_links,
      'orphan_campaign_links', v_orphan_campaign_links,
      'duplicate_hub_items', v_duplicate_hub_items,
      'amount_mismatches', v_amount_mismatch_count,
      'invalid_fk_event_records', v_invalid_fk_event_records,
      'invalid_fk_campaign_contributions', v_invalid_fk_campaign_contributions
    ),
    'dry_run', true,
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.inventory_legacy_alumni_giving_data() TO authenticated;

COMMIT;
