-- Migration: create_missing_public_views_and_sequence_in_target
-- Date: 2026-07-27
-- Purpose: Wrap the public views/sequence still referenced by forgecircle_ssot
--   functions so those references can be unqualified to the target schema.
--   This is a bridge step: the wrapped objects live in forgecircle_ssot until
--   their definitions can be fully re-created with target-native types.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DROP VIEW IF EXISTS forgecircle_ssot.admin_bell_notifications;
DROP VIEW IF EXISTS forgecircle_ssot.alumni_directory_public;
DROP VIEW IF EXISTS forgecircle_ssot.bell_notifications;
DROP VIEW IF EXISTS forgecircle_ssot.directory_profiles_base;
DROP VIEW IF EXISTS forgecircle_ssot.directory_profiles_public;
DROP VIEW IF EXISTS forgecircle_ssot.mentors_directory;
DROP VIEW IF EXISTS forgecircle_ssot.placement_funnel_mv;
DROP VIEW IF EXISTS forgecircle_ssot.public_profiles_view_v2;
DROP VIEW IF EXISTS forgecircle_ssot.v_directory_connection_states;
DROP VIEW IF EXISTS forgecircle_ssot.v_mentors_public;
DROP VIEW IF EXISTS forgecircle_ssot.v_profiles_directory_card;

CREATE VIEW forgecircle_ssot.admin_bell_notifications AS SELECT * FROM public.admin_bell_notifications;
CREATE VIEW forgecircle_ssot.alumni_directory_public AS SELECT * FROM public.alumni_directory_public;
CREATE VIEW forgecircle_ssot.bell_notifications AS SELECT * FROM public.bell_notifications;
CREATE VIEW forgecircle_ssot.directory_profiles_base AS SELECT * FROM public.directory_profiles_base;
CREATE VIEW forgecircle_ssot.directory_profiles_public AS SELECT * FROM public.directory_profiles_public;
CREATE VIEW forgecircle_ssot.mentors_directory AS SELECT * FROM public.mentors_directory;
CREATE VIEW forgecircle_ssot.placement_funnel_mv AS SELECT * FROM public.placement_funnel_mv;
CREATE VIEW forgecircle_ssot.public_profiles_view_v2 AS SELECT * FROM public.public_profiles_view_v2;
CREATE VIEW forgecircle_ssot.v_directory_connection_states AS SELECT * FROM public.v_directory_connection_states;
CREATE VIEW forgecircle_ssot.v_mentors_public AS SELECT * FROM public.v_mentors_public;
CREATE VIEW forgecircle_ssot.v_profiles_directory_card AS SELECT * FROM public.v_profiles_directory_card;

DROP SEQUENCE IF EXISTS forgecircle_ssot.support_ticket_number_seq;
CREATE SEQUENCE forgecircle_ssot.support_ticket_number_seq START 1 INCREMENT 1;
