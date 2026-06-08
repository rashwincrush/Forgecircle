-- Migration: Drop applicant rankings table and RPCs (AI Feature Surgery)
-- Removes: groq_applicant_rankings table and all related RPC functions

begin;

-- Drop RPC functions
DROP FUNCTION IF EXISTS public.get_applicant_rankings_for_job(UUID);
DROP FUNCTION IF EXISTS public.upsert_applicant_ranking(UUID, UUID, UUID, INTEGER, TEXT);
DROP FUNCTION IF EXISTS public.clear_applicant_rankings(UUID);

-- Drop table
DROP TABLE IF EXISTS public.groq_applicant_rankings CASCADE;

commit;
