-- ============================================================================
-- P0E: Alumni Giving Hub — Historical Backfill Dry Run & Validation Harness
-- Branch: feature/alumni-giving-hub-p0e
-- Date: 2026-06-12
-- Scope:
--   - Add legacy reference columns to contributions table
--   - Inventory legacy data (dry-run counts)
--   - Backfill mapping logic (default dry_run = true)
--   - Validation comparison logic
-- Rules:
--   - No destructive migration.
--   - Legacy tables untouched.
--   - Real backfill defaults to dry_run = true.
--   - All RPCs SECURITY DEFINER with search_path = public.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Add legacy source tracking to alumni_giving_contributions
-- ============================================================================

ALTER TABLE public.alumni_giving_contributions
  ADD COLUMN IF NOT EXISTS legacy_source_type text,
  ADD COLUMN IF NOT EXISTS legacy_source_id uuid;

CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_contributions_legacy
  ON public.alumni_giving_contributions(legacy_source_type, legacy_source_id)
  WHERE legacy_source_type IS NOT NULL AND legacy_source_id IS NOT NULL;

-- ============================================================================
-- 2. inventory_legacy_alumni_giving_data()
-- Dry-run inventory of all legacy sources vs hub targets.
-- Returns a JSON summary. No inserts/updates.
-- ============================================================================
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

-- ============================================================================
-- 3. backfill_legacy_event_payments(dry_run boolean DEFAULT true)
-- Maps event_payment_settings + event_payment_records into hub.
-- dry_run = true returns planned actions without inserting.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.backfill_legacy_event_payments(
  dry_run boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_settings public.event_payment_settings%ROWTYPE;
  v_event public.events%ROWTYPE;
  v_record public.event_payment_records%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_settings IN
    SELECT * FROM public.event_payment_settings
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_event FROM public.events WHERE id = v_settings.event_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Event not found for payment setting ' || v_settings.event_id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'event_payment_settings'
        AND legacy_source_id = v_settings.event_id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_event.title, v_hub_item.title) || ' — Contribution',
              description = COALESCE(v_event.description, v_event.short_description, v_hub_item.description),
              purpose_type = 'event_fee',
              goal_amount = COALESCE(v_settings.amount, v_hub_item.goal_amount),
              currency = COALESCE(v_settings.currency, v_hub_item.currency, 'INR'),
              payment_mode = COALESCE(
                CASE 
                  WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                  ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
                END,
                v_hub_item.payment_mode, 'manual'
              ),
              manual_instructions = COALESCE(v_settings.manual_instructions, v_hub_item.manual_instructions),
              reference_label = COALESCE(v_settings.reference_label, v_hub_item.reference_label, 'Transaction Reference / UTR'),
              requires_proof = COALESCE(v_settings.requires_proof, v_hub_item.requires_proof, true),
              is_refundable = COALESCE(v_settings.is_refundable, v_hub_item.is_refundable, false),
              refund_policy = COALESCE(v_settings.refund_policy, v_hub_item.refund_policy),
              compliance_disclaimer = COALESCE(v_hub_item.compliance_disclaimer, v_default_disclaimer),
              status = CASE
                WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
                WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
                WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
                ELSE 'active'::public.alumni_giving_item_status
              END,
              starts_at = v_event.start_date,
              ends_at = v_event.end_date,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
        ELSE
          INSERT INTO public.alumni_giving_items (
            title, description, purpose_type, goal_amount, currency, payment_mode,
            manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
            compliance_disclaimer, status, starts_at, ends_at, created_by,
            legacy_source_type, legacy_source_id
          ) VALUES (
            COALESCE(v_event.title, 'Event') || ' — Contribution',
            COALESCE(v_event.description, v_event.short_description),
            'event_fee',
            v_settings.amount,
            COALESCE(v_settings.currency, 'INR'),
            COALESCE(
              CASE 
                WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
              END,
              'manual'
            ),
            v_settings.manual_instructions,
            COALESCE(v_settings.reference_label, 'Transaction Reference / UTR'),
            COALESCE(v_settings.requires_proof, true),
            COALESCE(v_settings.is_refundable, false),
            v_settings.refund_policy,
            v_default_disclaimer,
            CASE
              WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
              WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
              WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
              ELSE 'active'::public.alumni_giving_item_status
            END,
            v_event.start_date,
            v_event.end_date,
            auth.uid(),
            'event_payment_settings',
            v_settings.event_id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'event_payment_settings'
            AND i.legacy_source_id = v_settings.event_id
            AND l.link_type = 'event'
            AND l.linked_entity_id = v_settings.event_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'event', v_settings.event_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_record IN
        SELECT * FROM public.event_payment_records
        WHERE event_id = v_settings.event_id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'event_payment_record'
            AND legacy_source_id = v_record.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_record.user_id,
              v_record.amount,
              v_record.currency,
              CASE v_record.status
                WHEN 'not_required' THEN 'not_required'::public.alumni_giving_contribution_status
                WHEN 'pending_payment' THEN 'pending'::public.alumni_giving_contribution_status
                WHEN 'payment_submitted' THEN 'payment_submitted'::public.alumni_giving_contribution_status
                WHEN 'admin_verified' THEN 'admin_verified'::public.alumni_giving_contribution_status
                WHEN 'confirmed' THEN 'confirmed'::public.alumni_giving_contribution_status
                WHEN 'failed' THEN 'failed'::public.alumni_giving_contribution_status
                WHEN 'cancelled' THEN 'cancelled'::public.alumni_giving_contribution_status
                WHEN 'refunded' THEN 'refunded'::public.alumni_giving_contribution_status
                ELSE 'pending'::public.alumni_giving_contribution_status
              END,
              false,
              v_record.proof_reference,
              v_record.proof_upload_url,
              v_record.submitted_at,
              v_record.verified_by,
              v_record.verified_at,
              v_record.verification_notes,
              'event_payment_record',
              v_record.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Record ' || v_record.id::text || ': ' || SQLERRM);
            v_contributions_skipped := v_contributions_skipped + 1;
          END;
        END IF;
      END LOOP;

    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Setting ' || v_settings.event_id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_event_payments', 'Backfilled legacy event payments into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.backfill_legacy_event_payments(boolean) TO authenticated;

-- ============================================================================
-- 4. backfill_legacy_group_campaigns(dry_run boolean DEFAULT true)
-- Maps group_campaigns + campaign_contributions into hub.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.backfill_legacy_group_campaigns(
  dry_run boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_group public.groups%ROWTYPE;
  v_contribution public.campaign_contributions%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_campaign IN
    SELECT * FROM public.group_campaigns
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Group not found for campaign ' || v_campaign.id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'group_campaign'
        AND legacy_source_id = v_campaign.id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_campaign.title, v_hub_item.title),
              description = COALESCE(v_campaign.description, v_hub_item.description),
              purpose_type = 'group_campaign',
              goal_amount = COALESCE(v_campaign.goal_amount, v_hub_item.goal_amount),
              currency = COALESCE(v_campaign.currency, v_hub_item.currency, 'INR'),
              payment_mode = 'manual',
              compliance_disclaimer = COALESCE(v_campaign.compliance_disclaimer, v_hub_item.compliance_disclaimer, v_default_disclaimer),
              allow_anonymous = COALESCE(v_campaign.allow_anonymous, v_hub_item.allow_anonymous, false),
              status = COALESCE(v_campaign.status::text, v_hub_item.status::text)::public.alumni_giving_item_status,
              starts_at = v_campaign.starts_at,
              ends_at = v_campaign.ends_at,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
        ELSE
          INSERT INTO public.alumni_giving_items (
            title, description, purpose_type, goal_amount, currency, payment_mode,
            compliance_disclaimer, allow_anonymous, status, starts_at, ends_at, created_by,
            legacy_source_type, legacy_source_id
          ) VALUES (
            v_campaign.title,
            v_campaign.description,
            'group_campaign',
            v_campaign.goal_amount,
            COALESCE(v_campaign.currency, 'INR'),
            'manual',
            COALESCE(v_campaign.compliance_disclaimer, v_default_disclaimer),
            COALESCE(v_campaign.allow_anonymous, false),
            COALESCE(v_campaign.status::text, 'draft')::public.alumni_giving_item_status,
            v_campaign.starts_at,
            v_campaign.ends_at,
            auth.uid(),
            'group_campaign',
            v_campaign.id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'group_campaign'
            AND i.legacy_source_id = v_campaign.id
            AND l.link_type = 'group'
            AND l.linked_entity_id = v_campaign.group_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'group', v_campaign.group_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_contribution IN
        SELECT * FROM public.campaign_contributions
        WHERE campaign_id = v_campaign.id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'campaign_contribution'
            AND legacy_source_id = v_contribution.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, contributor_note, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_contribution.contributor_id,
              v_contribution.amount,
              v_contribution.currency,
              COALESCE(v_contribution.status::text, 'pending')::public.alumni_giving_contribution_status,
              COALESCE(v_contribution.is_anonymous, false),
              v_contribution.donor_note,
              v_contribution.proof_reference,
              v_contribution.proof_upload_url,
              v_contribution.submitted_at,
              v_contribution.verified_by,
              v_contribution.verified_at,
              v_contribution.verification_notes,
              'campaign_contribution',
              v_contribution.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Contribution ' || v_contribution.id::text || ': ' || SQLERRM);
            v_contributions_skipped := v_contributions_skipped + 1;
          END;
        END IF;
      END LOOP;

    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Campaign ' || v_campaign.id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_group_campaigns', 'Backfilled legacy group campaigns into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.backfill_legacy_group_campaigns(boolean) TO authenticated;

-- ============================================================================
-- 5. validate_backfill_status()
-- Compares legacy vs hub counts and amounts. Always read-only.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.validate_backfill_status()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_legacy_event_total numeric;
  v_legacy_event_verified numeric;
  v_legacy_campaign_total numeric;
  v_legacy_campaign_verified numeric;
  v_hub_event_total numeric;
  v_hub_event_verified numeric;
  v_hub_campaign_total numeric;
  v_hub_campaign_verified numeric;
  v_legacy_event_count int;
  v_hub_event_count int;
  v_legacy_campaign_count int;
  v_hub_campaign_count int;
  v_legacy_event_contrib_count int;
  v_hub_event_contrib_count int;
  v_legacy_campaign_contrib_count int;
  v_hub_campaign_contrib_count int;
BEGIN
  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_total
  FROM public.event_payment_records
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_verified
  FROM public.event_payment_records WHERE status = 'confirmed';

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_total
  FROM public.campaign_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_verified
  FROM public.campaign_contributions WHERE status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status = 'confirmed';

  SELECT count(*) INTO v_legacy_event_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_hub_event_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_legacy_campaign_count FROM public.group_campaigns;
  SELECT count(*) INTO v_hub_campaign_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_legacy_event_contrib_count FROM public.event_payment_records;
  SELECT count(*) INTO v_hub_event_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_legacy_campaign_contrib_count FROM public.campaign_contributions;
  SELECT count(*) INTO v_hub_campaign_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'campaign_contribution';

  v_result := jsonb_build_object(
    'item_counts', jsonb_build_object(
      'legacy_event_settings', v_legacy_event_count,
      'hub_event_items', v_hub_event_count,
      'legacy_campaigns', v_legacy_campaign_count,
      'hub_campaign_items', v_hub_campaign_count
    ),
    'contribution_counts', jsonb_build_object(
      'legacy_event_records', v_legacy_event_contrib_count,
      'hub_event_contributions', v_hub_event_contrib_count,
      'legacy_campaign_contributions', v_legacy_campaign_contrib_count,
      'hub_campaign_contributions', v_hub_campaign_contrib_count
    ),
    'amounts', jsonb_build_object(
      'event_total', jsonb_build_object('legacy', v_legacy_event_total, 'hub', v_hub_event_total, 'match', v_legacy_event_total = v_hub_event_total),
      'event_confirmed', jsonb_build_object('legacy', v_legacy_event_verified, 'hub', v_hub_event_verified, 'match', v_legacy_event_verified = v_hub_event_verified),
      'campaign_total', jsonb_build_object('legacy', v_legacy_campaign_total, 'hub', v_hub_campaign_total, 'match', v_legacy_campaign_total = v_hub_campaign_total),
      'campaign_confirmed', jsonb_build_object('legacy', v_legacy_campaign_verified, 'hub', v_hub_campaign_verified, 'match', v_legacy_campaign_verified = v_hub_campaign_verified)
    ),
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.validate_backfill_status() TO authenticated;

COMMIT;

