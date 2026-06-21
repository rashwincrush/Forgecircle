-- Phase 3C: Add missing offered_at column to job_applications
-- Required by create_placement_offer RPC (Phase 3B)

ALTER TABLE public.job_applications
  ADD COLUMN IF NOT EXISTS offered_at timestamp with time zone;
