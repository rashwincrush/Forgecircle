-- Migration: add_tenant_memberships_unique_constraint
-- Date: 2026-07-27
-- Purpose: Add the missing UNIQUE (tenant_id, user_id) constraint on
--   forgecircle_ssot.tenant_memberships so add_tenant_member can use
--   ON CONFLICT (tenant_id, user_id) for upserts.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

ALTER TABLE forgecircle_ssot.tenant_memberships
  ADD CONSTRAINT tenant_memberships_tenant_id_user_id_key
  UNIQUE (tenant_id, user_id);
