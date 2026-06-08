-- ============================================================================
-- SECURITY FIX: Add auth.uid() check to accept_transition_suggestion
-- Description: Critical security fix - add authentication validation to 
--              accept_transition_suggestion SECURITY DEFINER function
-- Risk: HIGH - Privilege escalation without auth checks
-- Date: 2026-06-03
-- ============================================================================

-- Drop and recreate accept_transition_suggestion with auth check
DROP FUNCTION IF EXISTS public.accept_transition_suggestion(uuid, uuid);

CREATE OR REPLACE FUNCTION public.accept_transition_suggestion(p_suggestion_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_suggestion RECORD;
  v_caller_id uuid := auth.uid();
BEGIN
  -- Validate authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  -- Ensure caller can only accept their own suggestions
  IF v_caller_id != p_user_id THEN
    RAISE EXCEPTION 'Unauthorized: can only accept your own suggestions' USING ERRCODE = '42501';
  END IF;

  -- Get the suggestion
  SELECT * INTO v_suggestion
  FROM alert_transition_suggestions
  WHERE id = p_suggestion_id 
    AND user_id = p_user_id 
    AND status = 'pending';
  
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;
  
  -- Update the job alert with suggested values
  UPDATE job_alerts
  SET 
    keywords = v_suggestion.suggested_keywords,
    experience_level = v_suggestion.suggested_experience_level,
    min_salary = v_suggestion.suggested_min_salary,
    max_salary = v_suggestion.suggested_max_salary,
    updated_at = NOW()
  WHERE id = v_suggestion.alert_id
    AND user_id = p_user_id;
  
  -- Mark suggestion as accepted
  UPDATE alert_transition_suggestions
  SET 
    status = 'accepted',
    responded_at = NOW()
  WHERE id = p_suggestion_id;
  
  RETURN TRUE;
END;
$$;

-- Re-grant execute to authenticated
GRANT ALL ON FUNCTION public.accept_transition_suggestion(uuid, uuid) TO authenticated;
