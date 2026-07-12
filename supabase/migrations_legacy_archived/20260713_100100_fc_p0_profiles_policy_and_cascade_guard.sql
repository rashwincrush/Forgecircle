-- FC-P0: Profiles Update Policy Fix + Cascade Delete Guard
-- Date: 2026-07-13
-- Target: Non-production ForgeCircle Supabase
--
-- Part 1: Fix profiles update policy — remove ineffective `AND true` from WITH CHECK
-- Part 2: Add BEFORE DELETE trigger on profiles that blocks direct DELETE operations,
--          forcing all deletions through execute_account_deletion() (which anonymizes
--          instead of cascading). The guard is bypassed via a session variable.
-- Part 3: Patch execute_account_deletion() to set the bypass session variable so the
--          trigger does not block its internal operations.

BEGIN;

-- ============================================================================
-- Part 1: Fix profiles update policy (remove `AND true` from WITH CHECK)
-- ============================================================================

-- Drop the buggy policy
DROP POLICY IF EXISTS "update_profile_safe_fields" ON public.profiles;

-- Recreate with proper check (no AND true)
CREATE POLICY "update_profile_safe_fields"
  ON public.profiles FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = id)
  WITH CHECK ((SELECT auth.uid()) = id);

-- ============================================================================
-- Part 2: Add cascade delete guard on profiles
-- ============================================================================

-- Create function that blocks direct DELETE on profiles
CREATE OR REPLACE FUNCTION public.block_direct_profile_delete()
RETURNS trigger AS $$
BEGIN
  -- Allow deletion only if called from execute_account_deletion function
  -- Check if we're in a transaction started by execute_account_deletion
  -- by checking a session variable set by that function
  IF current_setting('app.bypass_profile_delete_guard', true) != 'true' THEN
    RAISE EXCEPTION 'Direct DELETE on profiles is blocked. Use execute_account_deletion() instead.';
  END IF;
  RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create the trigger
CREATE TRIGGER trg_block_direct_profile_delete
  BEFORE DELETE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.block_direct_profile_delete();

-- ============================================================================
-- Part 3: Patch execute_account_deletion to set the bypass session variable
-- ============================================================================

CREATE OR REPLACE FUNCTION public.execute_account_deletion(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID;
  v_admin_id UUID := auth.uid();
  v_dummy_email TEXT;
  v_deleted_count INTEGER := 0;
BEGIN
  IF NOT public.is_platform_admin(v_admin_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Forbidden');
  END IF;

  SELECT user_id INTO v_user_id
  FROM public.account_deletion_requests
  WHERE id = p_request_id AND status = 'pending';

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or not pending');
  END IF;

  -- Bypass the profile delete guard trigger for the duration of this transaction
  SET LOCAL app.bypass_profile_delete_guard = 'true';

  -- Generate dummy email to preserve unique constraint
  v_dummy_email := 'deleted.' || v_user_id::text || '@anonymized.local';

  -- 1. Anonymize profile (preserve row for referential integrity + audit)
  UPDATE public.profiles
  SET
    first_name = 'Deleted',
    last_name = 'User',
    full_name = 'Deleted User',
    email = v_dummy_email,
    phone = NULL,
    bio = NULL,
    headline = NULL,
    location = NULL,
    avatar_url = NULL,
    linkedin_url = NULL,
    github_url = NULL,
    website = NULL,
    twitter_url = NULL,
    facebook_url = NULL,
    instagram_url = NULL,
    youtube_url = NULL,
    approval_status = 'rejected',
    is_approved = false,
    is_deleted = true,
    updated_at = now()
  WHERE id = v_user_id;
  v_deleted_count := v_deleted_count + 1;

  -- 2. Anonymize DM messages
  BEGIN
    UPDATE public.dm_messages SET content = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 3. Anonymize legacy messages
  BEGIN
    UPDATE public.messages SET content = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 4. Anonymize group posts
  BEGIN
    UPDATE public.group_posts SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 5. Anonymize group comments
  BEGIN
    UPDATE public.group_comments SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 6. Anonymize news comments
  BEGIN
    UPDATE public.news_comments SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 7. Anonymize job applications (cover letters, resume URLs)
  BEGIN
    UPDATE public.job_applications
    SET cover_letter = NULL, resume_url = NULL, updated_at = now()
    WHERE applicant_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 8. Anonymize mentorship requests (messages)
  BEGIN
    UPDATE public.mentorship_requests
    SET request_message = NULL, response_message = NULL, session_notes = NULL
    WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 9. Anonymize mentorship feedback
  BEGIN
    UPDATE public.mentorship_feedback SET comments = '[deleted]' WHERE submitted_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 10. Anonymize session feedback
  BEGIN
    UPDATE public.mentorship_session_feedback SET comments = '[deleted]' WHERE submitted_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 11. Anonymize sessions history (notes, feedback)
  BEGIN
    UPDATE public.sessions_history
    SET session_notes = NULL, mentor_feedback = NULL, mentee_feedback = NULL,
        mentor_feedback_topics = NULL, mentee_feedback_topics = NULL
    WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 12. Anonymize mentorship messages
  BEGIN
    UPDATE public.mentorship_messages SET message = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 13. Anonymize support tickets
  BEGIN
    UPDATE public.support_tickets
    SET description = '[deleted]', metadata = NULL
    WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 14. Delete connections (hard delete — no PII value in keeping)
  BEGIN
    DELETE FROM public.connections WHERE requester_id = v_user_id OR recipient_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 15. Delete group memberships
  BEGIN
    DELETE FROM public.group_members WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 16. Delete event attendees
  BEGIN
    DELETE FROM public.event_attendees WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 17. Delete notifications
  BEGIN
    DELETE FROM public.notifications WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 18. Anonymize alumni giving contributions (keep financial records, remove PII)
  BEGIN
    UPDATE public.alumni_giving_contributions
    SET contributor_note = NULL, proof_reference = NULL, proof_upload_url = NULL
    WHERE contributor_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 19. Delete privacy consents (user withdrew all consent)
  BEGIN
    DELETE FROM public.privacy_consents WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 20. Delete cookie consent logs
  BEGIN
    DELETE FROM public.cookie_consent_logs WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 21. Anonymize activity events
  BEGIN
    DELETE FROM public.activity_events WHERE actor_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 22. Anonymize mentorship goals notes
  BEGIN
    UPDATE public.mentorship_goals SET notes = NULL WHERE created_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 23. Anonymize mentorship progress notes
  BEGIN
    UPDATE public.mentorship_progress SET notes = NULL WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- Mark request completed
  UPDATE public.account_deletion_requests
  SET status = 'completed', completed_at = now(), updated_at = now(), admin_id = v_admin_id
  WHERE id = p_request_id;

  -- Audit log
  BEGIN
    INSERT INTO public.audit_logs (actor_id, target_id, action, entity_type, details)
    VALUES (v_admin_id, v_user_id, 'account_deleted', 'profile',
            jsonb_build_object('request_id', p_request_id, 'method', 'gdpr_art_17', 'tables_anonymized', v_deleted_count));
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Account anonymized successfully',
    'tables_anonymized', v_deleted_count,
    'method', 'GDPR Article 17 + DPDP Section 12'
  );
END;
$function$;

COMMIT;
