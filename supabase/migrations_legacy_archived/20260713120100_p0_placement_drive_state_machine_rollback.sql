-- Rollback: Remove placement drive state machine
DROP TRIGGER IF EXISTS trg_drive_status_transitions ON public.placement_drives;
DROP FUNCTION IF EXISTS public.update_placement_drive_status(uuid, text);
DROP FUNCTION IF EXISTS public.enforce_drive_status_transitions();
DROP FUNCTION IF EXISTS public.is_valid_drive_status_transition(text, text);
