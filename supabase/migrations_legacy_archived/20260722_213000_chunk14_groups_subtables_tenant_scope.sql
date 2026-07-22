-- ============================================================================
-- Chunk 14: Groups sub-tables tenant isolation
-- Date: 2026-07-22
-- Tables: group_invitations, group_polls, group_poll_options, group_poll_votes,
--         group_documents, group_resources, group_membership_audit,
--         group_document_pins, group_post_reactions, group_post_reports_archived,
--         group_rate_limits
-- ============================================================================

-- Part 1: Add tenant_id column, backfill, set NOT NULL + default + indexes

ALTER TABLE public.group_invitations ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_polls ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_poll_options ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_poll_votes ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_documents ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_resources ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_membership_audit ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_document_pins ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_post_reactions ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_post_reports_archived ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_rate_limits ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from parent tables
UPDATE public.group_invitations gi SET tenant_id = g.tenant_id FROM public.groups g WHERE gi.group_id = g.id AND gi.tenant_id IS NULL;
UPDATE public.group_polls gp SET tenant_id = g.tenant_id FROM public.groups g WHERE gp.group_id = g.id AND gp.tenant_id IS NULL;
UPDATE public.group_documents gd SET tenant_id = g.tenant_id FROM public.groups g WHERE gd.group_id = g.id AND gd.tenant_id IS NULL;
UPDATE public.group_resources gr SET tenant_id = g.tenant_id FROM public.groups g WHERE gr.group_id = g.id AND gr.tenant_id IS NULL;
UPDATE public.group_membership_audit gma SET tenant_id = g.tenant_id FROM public.groups g WHERE gma.group_id = g.id AND gma.tenant_id IS NULL;
UPDATE public.group_document_pins gdp SET tenant_id = g.tenant_id FROM public.groups g WHERE gdp.group_id = g.id AND gdp.tenant_id IS NULL;
UPDATE public.group_poll_options gpo SET tenant_id = g.tenant_id FROM public.group_polls gp JOIN public.groups g ON g.id = gp.group_id WHERE gpo.poll_id = gp.id AND gpo.tenant_id IS NULL;
UPDATE public.group_poll_votes gpv SET tenant_id = g.tenant_id FROM public.group_polls gp JOIN public.groups g ON g.id = gp.group_id WHERE gpv.poll_id = gp.id AND gpv.tenant_id IS NULL;
UPDATE public.group_post_reactions gpr SET tenant_id = g.tenant_id FROM public.group_posts gpt JOIN public.groups g ON g.id = gpt.group_id WHERE gpr.post_id = gpt.id AND gpr.tenant_id IS NULL;
UPDATE public.group_post_reports_archived gpra SET tenant_id = g.tenant_id FROM public.group_posts gpt JOIN public.groups g ON g.id = gpt.group_id WHERE gpra.post_id = gpt.id AND gpra.tenant_id IS NULL;
UPDATE public.group_rate_limits grl SET tenant_id = p.tenant_id FROM public.profiles p WHERE grl.user_id = p.id AND grl.tenant_id IS NULL;

-- Set NOT NULL and default
ALTER TABLE public.group_invitations ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_invitations ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_polls ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_polls ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_poll_options ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_poll_options ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_poll_votes ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_poll_votes ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_documents ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_documents ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_resources ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_resources ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_membership_audit ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_membership_audit ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_document_pins ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_document_pins ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_post_reactions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_post_reactions ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_post_reports_archived ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_post_reports_archived ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_rate_limits ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_rate_limits ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Indexes
CREATE INDEX IF NOT EXISTS idx_group_invitations_tenant_id ON public.group_invitations (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_polls_tenant_id ON public.group_polls (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_poll_options_tenant_id ON public.group_poll_options (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_poll_votes_tenant_id ON public.group_poll_votes (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_documents_tenant_id ON public.group_documents (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_resources_tenant_id ON public.group_resources (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_membership_audit_tenant_id ON public.group_membership_audit (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_document_pins_tenant_id ON public.group_document_pins (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reactions_tenant_id ON public.group_post_reactions (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reports_archived_tenant_id ON public.group_post_reports_archived (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_rate_limits_tenant_id ON public.group_rate_limits (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 11 sub-tables

DROP POLICY IF EXISTS group_invitations_tenant_scope ON public.group_invitations;
CREATE POLICY group_invitations_tenant_scope ON public.group_invitations
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_polls_tenant_scope ON public.group_polls;
CREATE POLICY group_polls_tenant_scope ON public.group_polls
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_poll_options_tenant_scope ON public.group_poll_options;
CREATE POLICY group_poll_options_tenant_scope ON public.group_poll_options
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_poll_votes_tenant_scope ON public.group_poll_votes;
CREATE POLICY group_poll_votes_tenant_scope ON public.group_poll_votes
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_documents_tenant_scope ON public.group_documents;
CREATE POLICY group_documents_tenant_scope ON public.group_documents
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_resources_tenant_scope ON public.group_resources;
CREATE POLICY group_resources_tenant_scope ON public.group_resources
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_membership_audit_tenant_scope ON public.group_membership_audit;
CREATE POLICY group_membership_audit_tenant_scope ON public.group_membership_audit
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_document_pins_tenant_scope ON public.group_document_pins;
CREATE POLICY group_document_pins_tenant_scope ON public.group_document_pins
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_post_reactions_tenant_scope ON public.group_post_reactions;
CREATE POLICY group_post_reactions_tenant_scope ON public.group_post_reactions
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_post_reports_archived_tenant_scope ON public.group_post_reports_archived;
CREATE POLICY group_post_reports_archived_tenant_scope ON public.group_post_reports_archived
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_rate_limits_tenant_scope ON public.group_rate_limits;
CREATE POLICY group_rate_limits_tenant_scope ON public.group_rate_limits
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

-- Part 3: Make SECURITY DEFINER functions tenant-aware
-- (Full function bodies applied via MCP — see applied_migrations_log.sql for details)
-- Functions updated:
--   invite_member_by_email: set tenant_id on INSERT, verify tenant on lookups
--   cancel_group_invite: verify tenant on lookup and update
--   reject_group_invitation: verify tenant on lookup and update
--   reject_group_invite (both overloads): verify tenant on lookup and update
--   get_group_poll_option_counts: add tenant filter to poll query
--   check_group_rate_limit: set tenant_id on INSERT
--   increment_group_rate_limit: set tenant_id on INSERT, filter by tenant on lookup
