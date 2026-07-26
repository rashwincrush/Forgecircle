# Phase 0.2e — Functions and Procedures

*Generated: 2026-07-26T11:58:22.920056Z*

| Function | Invoker/SD | Arguments | Returns | Search Path | Execute Grants |
| --- | --- | --- | --- | --- | --- |
| auth.email | INVOKER |  | text |  |  |
| auth.jwt | INVOKER |  | jsonb |  |  |
| auth.role | INVOKER |  | text |  |  |
| auth.uid | INVOKER |  | uuid |  |  |
| cron.alter_job | INVOKER | job_id bigint, schedule text DEFAULT NULL::text, command text DEFAULT NULL::text, database text DEFAULT NULL::text, username text DEFAULT NULL::text, active boolean DEFAULT NULL::boolean | void |  |  |
| cron.job_cache_invalidate | INVOKER |  | trigger |  |  |
| cron.schedule | INVOKER | job_name text, schedule text, command text | bigint |  |  |
| cron.schedule | INVOKER | schedule text, command text | bigint |  |  |
| cron.schedule_in_database | INVOKER | job_name text, schedule text, command text, database text, username text DEFAULT NULL::text, active boolean DEFAULT true | bigint |  |  |
| cron.unschedule | INVOKER | job_name text | boolean |  |  |
| cron.unschedule | INVOKER | job_id bigint | boolean |  |  |
| extensions.algorithm_sign | INVOKER | signables text, secret text, algorithm text | text |  |  |
| extensions.armor | INVOKER | bytea, text[], text[] | text |  |  |
| extensions.armor | INVOKER | bytea | text |  |  |
| extensions.bytea_to_text | INVOKER | data bytea | text |  |  |
| extensions.crypt | INVOKER | text, text | text |  |  |
| extensions.dearmor | INVOKER | text | bytea |  |  |
| extensions.decrypt | INVOKER | bytea, bytea, text | bytea |  |  |
| extensions.decrypt_iv | INVOKER | bytea, bytea, bytea, text | bytea |  |  |
| extensions.digest | INVOKER | text, text | bytea |  |  |
| extensions.digest | INVOKER | bytea, text | bytea |  |  |
| extensions.encrypt | INVOKER | bytea, bytea, text | bytea |  |  |
| extensions.encrypt_iv | INVOKER | bytea, bytea, bytea, text | bytea |  |  |
| extensions.gen_random_bytes | INVOKER | integer | bytea |  |  |
| extensions.gen_random_uuid | INVOKER |  | uuid |  |  |
| extensions.gen_salt | INVOKER | text, integer | text |  |  |
| extensions.gen_salt | INVOKER | text | text |  |  |
| extensions.gin_extract_query_trgm | INVOKER | text, internal, smallint, internal, internal, internal, internal | internal |  |  |
| extensions.gin_extract_value_trgm | INVOKER | text, internal | internal |  |  |
| extensions.gin_trgm_consistent | INVOKER | internal, smallint, text, integer, internal, internal, internal, internal | boolean |  |  |
| extensions.gin_trgm_triconsistent | INVOKER | internal, smallint, text, integer, internal, internal, internal | "char" |  |  |
| extensions.grant_pg_cron_access | INVOKER |  | event_trigger |  |  |
| extensions.grant_pg_graphql_access | INVOKER |  | event_trigger |  |  |
| extensions.grant_pg_net_access | INVOKER |  | event_trigger | ALTER function net.http_get(url text, params jsonb, headers jsonb, timeout_milliseconds integer) SET search_path = net; |  |
| extensions.gtrgm_compress | INVOKER | internal | internal |  |  |
| extensions.gtrgm_consistent | INVOKER | internal, text, smallint, oid, internal | boolean |  |  |
| extensions.gtrgm_decompress | INVOKER | internal | internal |  |  |
| extensions.gtrgm_distance | INVOKER | internal, text, smallint, oid, internal | double precision |  |  |
| extensions.gtrgm_in | INVOKER | cstring | gtrgm |  |  |
| extensions.gtrgm_options | INVOKER | internal | void |  |  |
| extensions.gtrgm_out | INVOKER | gtrgm | cstring |  |  |
| extensions.gtrgm_penalty | INVOKER | internal, internal, internal | internal |  |  |
| extensions.gtrgm_picksplit | INVOKER | internal, internal | internal |  |  |
| extensions.gtrgm_same | INVOKER | gtrgm, gtrgm, internal | internal |  |  |
| extensions.gtrgm_union | INVOKER | internal, internal | gtrgm |  |  |
| extensions.hmac | INVOKER | bytea, bytea, text | bytea |  |  |
| extensions.hmac | INVOKER | text, text, text | bytea |  |  |
| extensions.http | INVOKER | request http_request | http_response |  |  |
| extensions.http_delete | INVOKER | uri character varying | http_response |  |  |
| extensions.http_delete | INVOKER | uri character varying, content character varying, content_type character varying | http_response |  |  |
| extensions.http_get | INVOKER | uri character varying | http_response |  |  |
| extensions.http_get | INVOKER | uri character varying, data jsonb | http_response |  |  |
| extensions.http_head | INVOKER | uri character varying | http_response |  |  |
| extensions.http_header | INVOKER | field character varying, value character varying | http_header |  |  |
| extensions.http_list_curlopt | INVOKER |  | TABLE(curlopt text, value text) |  |  |
| extensions.http_patch | INVOKER | uri character varying, content character varying, content_type character varying | http_response |  |  |
| extensions.http_post | INVOKER | uri character varying, data jsonb | http_response |  |  |
| extensions.http_post | INVOKER | uri character varying, content character varying, content_type character varying | http_response |  |  |
| extensions.http_put | INVOKER | uri character varying, content character varying, content_type character varying | http_response |  |  |
| extensions.http_reset_curlopt | INVOKER |  | boolean |  |  |
| extensions.http_set_curlopt | INVOKER | curlopt character varying, value character varying | boolean |  |  |
| extensions.moddatetime | INVOKER |  | trigger |  |  |
| extensions.pg_stat_statements | INVOKER | showtext boolean, OUT userid oid, OUT dbid oid, OUT toplevel boolean, OUT queryid bigint, OUT query text, OUT plans bigint, OUT total_plan_time double precision, OUT min_plan_time double precision, OUT max_plan_time double precision, OUT mean_plan_time double precision, OUT stddev_plan_time double precision, OUT calls bigint, OUT total_exec_time double precision, OUT min_exec_time double precision, OUT max_exec_time double precision, OUT mean_exec_time double precision, OUT stddev_exec_time doub | SETOF record |  |  |
| extensions.pg_stat_statements_info | INVOKER | OUT dealloc bigint, OUT stats_reset timestamp with time zone | record |  |  |
| extensions.pg_stat_statements_reset | INVOKER | userid oid DEFAULT 0, dbid oid DEFAULT 0, queryid bigint DEFAULT 0, minmax_only boolean DEFAULT false | timestamp with time zone |  |  |
| extensions.pgp_armor_headers | INVOKER | text, OUT key text, OUT value text | SETOF record |  |  |
| extensions.pgp_key_id | INVOKER | bytea | text |  |  |
| extensions.pgp_pub_decrypt | INVOKER | bytea, bytea, text, text | text |  |  |
| extensions.pgp_pub_decrypt | INVOKER | bytea, bytea | text |  |  |
| extensions.pgp_pub_decrypt | INVOKER | bytea, bytea, text | text |  |  |
| extensions.pgp_pub_decrypt_bytea | INVOKER | bytea, bytea, text | bytea |  |  |
| extensions.pgp_pub_decrypt_bytea | INVOKER | bytea, bytea | bytea |  |  |
| extensions.pgp_pub_decrypt_bytea | INVOKER | bytea, bytea, text, text | bytea |  |  |
| extensions.pgp_pub_encrypt | INVOKER | text, bytea, text | bytea |  |  |
| extensions.pgp_pub_encrypt | INVOKER | text, bytea | bytea |  |  |
| extensions.pgp_pub_encrypt_bytea | INVOKER | bytea, bytea, text | bytea |  |  |
| extensions.pgp_pub_encrypt_bytea | INVOKER | bytea, bytea | bytea |  |  |
| extensions.pgp_sym_decrypt | INVOKER | bytea, text, text | text |  |  |
| extensions.pgp_sym_decrypt | INVOKER | bytea, text | text |  |  |
| extensions.pgp_sym_decrypt_bytea | INVOKER | bytea, text | bytea |  |  |
| extensions.pgp_sym_decrypt_bytea | INVOKER | bytea, text, text | bytea |  |  |
| extensions.pgp_sym_encrypt | INVOKER | text, text | bytea |  |  |
| extensions.pgp_sym_encrypt | INVOKER | text, text, text | bytea |  |  |
| extensions.pgp_sym_encrypt_bytea | INVOKER | bytea, text | bytea |  |  |
| extensions.pgp_sym_encrypt_bytea | INVOKER | bytea, text, text | bytea |  |  |
| extensions.pgrst_ddl_watch | INVOKER |  | event_trigger |  |  |
| extensions.pgrst_drop_watch | INVOKER |  | event_trigger |  |  |
| extensions.set_graphql_placeholder | INVOKER |  | event_trigger |  |  |
| extensions.set_limit | INVOKER | real | real |  |  |
| extensions.show_limit | INVOKER |  | real |  |  |
| extensions.show_trgm | INVOKER | text | text[] |  |  |
| extensions.sign | INVOKER | payload json, secret text, algorithm text DEFAULT 'HS256'::text | text |  |  |
| extensions.similarity | INVOKER | text, text | real |  |  |
| extensions.similarity_dist | INVOKER | text, text | real |  |  |
| extensions.similarity_op | INVOKER | text, text | boolean |  |  |
| extensions.strict_word_similarity | INVOKER | text, text | real |  |  |
| extensions.strict_word_similarity_commutator_op | INVOKER | text, text | boolean |  |  |
| extensions.strict_word_similarity_dist_commutator_op | INVOKER | text, text | real |  |  |
| extensions.strict_word_similarity_dist_op | INVOKER | text, text | real |  |  |
| extensions.strict_word_similarity_op | INVOKER | text, text | boolean |  |  |
| extensions.text_to_bytea | INVOKER | data text | bytea |  |  |
| extensions.try_cast_double | INVOKER | inp text | double precision |  |  |
| extensions.url_decode | INVOKER | data text | bytea |  |  |
| extensions.url_encode | INVOKER | data bytea | text |  |  |
| extensions.urlencode | INVOKER | data jsonb | text |  |  |
| extensions.urlencode | INVOKER | string bytea | text |  |  |
| extensions.urlencode | INVOKER | string character varying | text |  |  |
| extensions.uuid_generate_v1 | INVOKER |  | uuid |  |  |
| extensions.uuid_generate_v1mc | INVOKER |  | uuid |  |  |
| extensions.uuid_generate_v3 | INVOKER | namespace uuid, name text | uuid |  |  |
| extensions.uuid_generate_v4 | INVOKER |  | uuid |  |  |
| extensions.uuid_generate_v5 | INVOKER | namespace uuid, name text | uuid |  |  |
| extensions.uuid_nil | INVOKER |  | uuid |  |  |
| extensions.uuid_ns_dns | INVOKER |  | uuid |  |  |
| extensions.uuid_ns_oid | INVOKER |  | uuid |  |  |
| extensions.uuid_ns_url | INVOKER |  | uuid |  |  |
| extensions.uuid_ns_x500 | INVOKER |  | uuid |  |  |
| extensions.verify | INVOKER | token text, secret text, algorithm text DEFAULT 'HS256'::text | TABLE(header json, payload json, valid boolean) |  |  |
| extensions.word_similarity | INVOKER | text, text | real |  |  |
| extensions.word_similarity_commutator_op | INVOKER | text, text | boolean |  |  |
| extensions.word_similarity_dist_commutator_op | INVOKER | text, text | real |  |  |
| extensions.word_similarity_dist_op | INVOKER | text, text | real |  |  |
| extensions.word_similarity_op | INVOKER | text, text | boolean |  |  |
| forge._is_networking_group_member | SD | p_networking_group_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge._profile_tenant_id | SD | p_profile_id uuid | uuid | SET search_path TO 'forge', 'pg_temp' |  |
| forge.can_access_feature | SD | p_tenant_id uuid, p_feature_key text, p_action text DEFAULT 'access'::text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.can_assign_tenant_role | SD | p_tenant_id uuid, p_target_role text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.can_manage_platform_role | SD | p_target_role text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.current_tenant_id | SD |  | uuid | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_has_active_support_access | SD | p_tenant_id uuid, p_required_sensitivity text DEFAULT 'metadata'::text, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_conversation_admin | SD | p_conversation_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_conversation_participant | SD | p_conversation_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_dm_participant | SD | p_dm_thread_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_mentee_profile_owner | SD | p_profile_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_mentor_profile_owner | SD | p_profile_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_mentorship_participant | SD | p_mentorship_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_placement_staff | SD | p_tenant_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_relationship_participant | SD | p_relationship_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_is_tenant_member | SD | p_tenant_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_mentorship_request_user | SD | p_request_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_support_can_read_messages | SD | p_tenant_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_support_sensitivity_permits | SD | p_required text, p_granted text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_tenant_module_enabled | SD | p_tenant_id uuid, p_module_key text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.fc_tenant_visible | SD | p_tenant_id uuid | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.get_app_context | SD |  | jsonb | SET search_path TO 'forge', 'pg_temp' |  |
| forge.get_my_permissions | SD |  | TABLE(permission_name text) | SET search_path TO 'forge', 'pg_temp' |  |
| forge.get_table_columns | SD | table_name text | TABLE(column_name text, data_type text, is_nullable boolean, column_default text) | SET search_path TO 'forge', 'pg_temp' |  |
| forge.has_platform_permission | SD | p_permission_name text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.has_platform_permission_for_user | SD | p_user_id uuid, p_permission_name text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.has_tenant_permission | SD | p_tenant_id uuid, p_permission_name text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.has_tenant_permission_for_user | SD | p_user_id uuid, p_tenant_id uuid, p_permission_name text | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| forge.is_service_role | SD |  | boolean | SET search_path TO 'forge', 'pg_temp' |  |
| graphql_public.graphql | INVOKER | "operationName" text DEFAULT NULL::text, query text DEFAULT NULL::text, variables jsonb DEFAULT NULL::jsonb, extensions jsonb DEFAULT NULL::jsonb | jsonb |  |  |
| net._await_response | INVOKER | request_id bigint | boolean |  |  |
| net._encode_url_with_params_array | INVOKER | url text, params_array text[] | text |  |  |
| net._http_collect_response | INVOKER | request_id bigint, async boolean DEFAULT true | net.http_response_result |  |  |
| net._urlencode_string | INVOKER | string character varying | text |  |  |
| net.check_worker_is_up | INVOKER |  | void |  |  |
| net.http_collect_response | INVOKER | request_id bigint, async boolean DEFAULT true | net.http_response_result |  |  |
| net.http_delete | INVOKER | url text, params jsonb DEFAULT '{}'::jsonb, headers jsonb DEFAULT '{}'::jsonb, timeout_milliseconds integer DEFAULT 5000, body jsonb DEFAULT NULL::jsonb | bigint |  |  |
| net.http_get | SD | url text, params jsonb DEFAULT '{}'::jsonb, headers jsonb DEFAULT '{}'::jsonb, timeout_milliseconds integer DEFAULT 5000 | bigint | SET search_path TO 'net' |  |
| net.http_post | SD | url text, body jsonb DEFAULT '{}'::jsonb, params jsonb DEFAULT '{}'::jsonb, headers jsonb DEFAULT '{"Content-Type": "application/json"}'::jsonb, timeout_milliseconds integer DEFAULT 5000 | bigint | SET search_path TO 'net' |  |
| net.wait_until_running | INVOKER |  | void |  |  |
| net.wake | INVOKER |  | void |  |  |
| net.worker_restart | INVOKER |  | boolean |  |  |
| public._check_sq_rate_limit | SD | p_email text, p_ip_address text, p_attempt_type text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public._conn_max | INVOKER | a uuid, b uuid | uuid | SET search_path TO 'public', 'auth', 'extensions' |  |
| public._conn_min | INVOKER | a uuid, b uuid | uuid | SET search_path TO 'public', 'auth', 'extensions' |  |
| public._http_request_compat | INVOKER | _method text, _url text, _headers http_header[] DEFAULT NULL::http_header[], _content text DEFAULT NULL::text | http_response | SET search_path TO 'public', 'extensions' |  |
| public._is_admin | SD | uid uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public._ja_fill_resume_path | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public._record_sq_attempt | SD | p_email text, p_ip_address text, p_attempt_type text, p_success boolean | void | SET search_path TO 'public', 'pg_temp' |  |
| public._touch_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.accept_group_invitation | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.accept_group_invite | SD | p_invite_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.accept_group_invite | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.accept_job_offer | SD | p_application_id uuid | jsonb | SET search_path TO 'public' |  |
| public.accept_transition_suggestion | SD | p_suggestion_id uuid, p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.accumulate_notification_digest | SD | p_recipient_id uuid, p_category text, p_severity notification_severity DEFAULT 'P4_bulk'::notification_severity, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public' |  |
| public.add_company_team_member | SD | p_company_id uuid, p_user_email text, p_role text DEFAULT 'member'::text, p_permissions jsonb DEFAULT '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.add_creator_to_group_members | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.add_support_ticket_message | SD | p_ticket_id uuid, p_body text, p_attachment_paths text[] DEFAULT '{}'::text[], p_is_internal boolean DEFAULT false | support_ticket_messages | SET search_path TO 'public', 'pg_temp' |  |
| public.add_tenant_member | SD | p_tenant_id uuid, p_user_id uuid, p_role text DEFAULT 'member'::text | void | SET search_path TO 'public' |  |
| public.admin_approve_event | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_approve_user_with_notification | SD | p_user_id uuid, p_admin_id uuid, p_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_assign_support_ticket | SD | p_ticket_id uuid, p_assigned_to uuid DEFAULT NULL::uuid | support_tickets | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_block_user | SD | target_user_id uuid, reason text DEFAULT 'Policy violation'::text | jsonb | SET search_path TO 'public' |  |
| public.admin_bulk_resolve_message_reports | SD | p_report_ids uuid[], p_status text, p_notes text DEFAULT NULL::text | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_count_profiles_for_approval | SD | p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_create_invitation | SD | p_email text, p_role app_role_enum, p_first_name text DEFAULT NULL::text, p_last_name text DEFAULT NULL::text, p_department_id uuid DEFAULT NULL::uuid, p_metadata jsonb DEFAULT '{}'::jsonb, p_expires_days integer DEFAULT 7 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_delete_event | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_delete_group_post | SD | p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_delete_job | SD | p_job_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_delete_user_fallback | SD | target_user_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_delete_user_rpc | SD | target uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_export_message_reports | SD | p_status text DEFAULT NULL::text, p_search text DEFAULT NULL::text | TABLE(id uuid, reporter_email text, reporter_name text, reason text, details text, message_body text, message_sender_email text, status text, created_at timestamp with time zone, resolved_at timestamp with time zone, resolver_name text, resolution_notes text) | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_force_mentor_unavailable | SD | p_user_id uuid | void | SET search_path TO 'public' |  |
| public.admin_get_avatar | SD | p_user_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_get_event_feedback_csv | SD | p_event_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_get_event_volunteers | SD | p_event_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_get_profile_approval_audit | SD | p_profile_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | SETOF profile_approval_audit | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_get_validation_runs | SD | p_limit integer DEFAULT 10 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_list_invitations | SD | p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_list_profiles_for_approval | SD | p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | SETOF profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_list_reports | SD | p_status text DEFAULT NULL::text, p_source text DEFAULT NULL::text, p_group_id uuid DEFAULT NULL::uuid, p_target_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, reporter_id uuid, target_user_id uuid, reporter_name text, target_name text, dm_message_id uuid, group_post_id uuid, source text, group_id uuid, group_name text, reason text, details text, status text, resolution text, resolved_by uuid, resolution_notes text, resolved_at timestamp with time zone, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_list_support_tickets | SD | p_status text DEFAULT NULL::text, p_module text DEFAULT NULL::text, p_severity text DEFAULT NULL::text, p_assigned_to uuid DEFAULT NULL::uuid, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | SETOF support_tickets | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_list_users_with_last_login | SD | p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, email text, full_name text, role text, last_sign_in_at timestamp with time zone, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_message_report_stats | SD |  | TABLE(status text, count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_message_reports_paginated | SD | p_status text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, reporter_id uuid, reporter_name text, reporter_email text, message_id uuid, message_body text, message_sender_id uuid, message_created_at timestamp with time zone, thread_id uuid, reason text, details text, status text, resolved_by uuid, resolver_name text, resolution_notes text, created_at timestamp with time zone, resolved_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_moderate_group | SD | p_group_id uuid, p_action text, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_pending_counts | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_pending_feed | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_reject_event | SD | p_event_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_resend_invitation | SD | p_invitation_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_resolve_message_report | SD | p_report_id uuid, p_status text, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_resolve_report | SD | p_report_id uuid, p_resolution text, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_restore_user | SD | target uuid, p_reason text DEFAULT NULL::text | profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_review_group | SD | p_group_id uuid, p_action text, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_revoke_invitation | SD | p_invitation_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_run_validation | SD | p_scope text DEFAULT 'all'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_set_group_approval | SD | p_group_id uuid, p_status text, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_set_job_approval | SD | p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_set_job_approval | SD | p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_set_user_role_legacy | INVOKER | target uuid, new_role text, make_admin boolean | void | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.admin_soft_delete_user | SD | target uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public' |  |
| public.admin_toggle_active | SD | p_user_id uuid, p_is_active boolean, p_reason text DEFAULT NULL::text | profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_toggle_job_verification | SD | p_job_id uuid, p_verified boolean | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_total_profiles | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_unblock_user | SD | target_user_id uuid, unblock_note text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_mentee_status | SD | p_user_id uuid, p_status text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_mentor_status | SD | p_user_id uuid, p_status text, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_profile_approval | SD | p_profile_id uuid, p_decision text, p_notes text DEFAULT NULL::text | profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_profile_approval_temp | SD | p_profile_id uuid, p_decision text, p_notes text DEFAULT NULL::text | profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_profile_approval_temp | SD | p_user_id uuid, p_status text, p_admin_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_update_support_ticket_status | SD | p_ticket_id uuid, p_new_status text, p_reason text DEFAULT NULL::text | support_tickets | SET search_path TO 'public', 'pg_temp' |  |
| public.admin_warn_user | SD | p_target_user_id uuid, p_reason text, p_report_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.app_can_manage_job_applications | SD | p_job_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_is_admin | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_is_admin_of | SD | p_user uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_is_placement_officer_of | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_profile_is_approved | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_profile_is_deleted_or_inactive | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_profile_is_rejected | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.app_role_of | SD | p_user_id uuid DEFAULT auth.uid() | text | SET search_path TO 'public', 'pg_temp' |  |
| public.apply_default_link_to_upcoming_sessions | SD | p_mentor uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.apply_job_ratelimited | SD | p_job_id uuid, p_applicant_id uuid DEFAULT NULL::uuid, p_cover_letter text DEFAULT NULL::text, p_resume_path text DEFAULT NULL::text, p_full_name text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_current_company text DEFAULT NULL::text, p_current_title text DEFAULT NULL::text, p_years_experience integer DEFAULT NULL::integer, p_skills text[] DEFAULT NULL::text[], p_portfolio_url text DEFAULT NULL::text, p_linkedin_url text DEFAULT NULL::text, p_expected | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.apply_to_placement_drive_secure | SD | p_drive_id uuid, p_job_id uuid, p_applicant_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.approve_event | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.approve_export_request | SD | p_request_id uuid, p_approved boolean | jsonb | SET search_path TO 'public' |  |
| public.approve_group | SD | p_group_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.approve_group_member | SD | p_group_id uuid, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.approve_job | SD | p_job_id uuid, p_approved boolean | void | SET search_path TO 'public', 'pg_temp' |  |
| public.archive_group | SD | p_group_id uuid, p_archived boolean DEFAULT true | void | SET search_path TO 'public', 'pg_temp' |  |
| public.are_connected | INVOKER | a uuid, b uuid | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.are_users_connected | SD | p_user1_id uuid, p_user2_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.assert_no_bypass_rls_grants_anon | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.assign_role_bypass_rls | SD | profile_uuid uuid, role_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.assign_tenant_entitlement | SD | p_tenant_id uuid, p_package_key text, p_billing_cycle text DEFAULT 'monthly'::text, p_is_addon boolean DEFAULT false, p_period_start timestamp with time zone DEFAULT now(), p_period_end timestamp with time zone DEFAULT NULL::timestamp with time zone | uuid | SET search_path TO 'public' |  |
| public.assign_user_role | SD | profile_uuid uuid, role_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.attach_user_to_batch_group | SD | p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_assign_batch_group_for_profile | SD | p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_assign_batch_group_for_profile_trg | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.auto_close_expired_drives | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_confirm_email | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_conversation_on_match | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.auto_expire_invitations | INVOKER |  | void | SET search_path TO 'public' |  |
| public.auto_expire_offer_letters | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_expire_offers | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_provision_starter_entitlement | SD |  | trigger | SET search_path TO 'public' |  |
| public.auto_suggest_batch_chapter | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.auto_suppress_hard_bounce | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.backfill_legacy_event_payments | SD | dry_run boolean DEFAULT true | jsonb | SET search_path TO 'public' |  |
| public.backfill_legacy_group_campaigns | SD | dry_run boolean DEFAULT true | jsonb | SET search_path TO 'public' |  |
| public.backfill_profile_emails | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.block_applications_for_quick_link | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.block_direct_profile_delete | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.block_direct_role_updates | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.bulk_set_application_status | SD | p_application_ids uuid[], p_status text, p_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.bump_conversation_last_message | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.calculate_profile_completeness_score | SD | p_user_id uuid | jsonb | SET search_path TO 'public' |  |
| public.can_access_feature | SD | p_feature_key text, p_action text DEFAULT 'view'::text | boolean | SET search_path TO 'public' |  |
| public.can_comment_group | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_comment_on_post | INVOKER | p_post_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public' |  |
| public.can_employer_view_profile | SD | p_target_id uuid, p_user uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_manage_group | SD | p_group_id uuid, p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_post_group | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_read_group | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_read_post | INVOKER | p_post_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public' |  |
| public.can_read_resume | SD | p_path text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_submit_event_feedback | SD | p_event_id uuid, p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.can_submit_event_feedback | INVOKER | p_event_id uuid | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.can_view_applications | SD | p_job_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_view_group | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.can_view_profile_avatar | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.cancel_group_invite | SD | p_invite_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.cancel_group_join_request | SD | p_group_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.cancel_mentorship_session | SD | p_request_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.check_bookmark_limit | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.check_bookmarked_jobs_limit | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.check_dashboard_rate_limit | SD | p_rpc_name text, p_max_calls integer DEFAULT 60, p_window_minutes integer DEFAULT 1 | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_eligibility_on_profile_update | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.check_event_completed | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.check_group_rate_limit | SD | p_action_type text, p_max_per_hour integer DEFAULT 20 | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_ip_rate_limit | SD | p_endpoint text, p_max_req integer DEFAULT 100, p_window_min integer DEFAULT 15 | boolean | SET search_path TO 'public' |  |
| public.check_job_alert_rate_limit | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_job_deadlines | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.check_job_posting_rate_limit | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_mentor_capacity | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.check_message_attachment_size | SD | p_file_size_bytes bigint | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_news_comment_rate_limit | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public' |  |
| public.check_notification_rate_limit_v2 | SD | p_recipient_id uuid, p_notification_type text, p_channel text, p_severity notification_severity DEFAULT 'P2_medium'::notification_severity, p_max_per_hour integer DEFAULT 10, p_max_per_day integer DEFAULT 50 | boolean | SET search_path TO 'public' |  |
| public.check_payment_rate_limit | SD | p_user_id uuid, p_action_type text, p_max_requests integer DEFAULT 10, p_window_minutes integer DEFAULT 60 | boolean | SET search_path TO 'public' |  |
| public.check_phone_taken | SD | p_phone text, p_exclude_user_id uuid DEFAULT NULL::uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_rate_limit | SD | p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer DEFAULT 60 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.check_reunion_reminders | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.check_student_eligibility | SD | p_placement_drive_id uuid DEFAULT NULL::uuid, p_job_id uuid DEFAULT NULL::uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_student_eligibility_for_profile | SD | p_profile_id uuid, p_placement_drive_id uuid DEFAULT NULL::uuid, p_job_id uuid DEFAULT NULL::uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_user_permission_bypass_rls | SD | profile_uuid uuid, permission_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.check_user_role_bypass_rls | SD | profile_uuid uuid, role_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.claim_role | SD |  | text | SET search_path TO 'public', 'pg_temp' |  |
| public.cleanup_expired_data_exports | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.cleanup_expired_impersonation_sessions | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.cleanup_expired_reset_data | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.cleanup_expired_revoked_sessions | SD |  | integer | SET search_path TO 'public' |  |
| public.cleanup_expired_telegram_tokens | SD |  | void | SET search_path TO 'public' |  |
| public.cleanup_ip_rate_limits | SD |  | void | SET search_path TO 'public' |  |
| public.cleanup_old_digests | SD |  | integer | SET search_path TO 'public' |  |
| public.cleanup_old_notifications | SD |  | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.cleanup_old_rate_limit_buckets | SD |  | integer |  |  |
| public.cleanup_payment_rate_limits | SD | p_retention_days integer DEFAULT 7 | integer | SET search_path TO 'public' |  |
| public.coalesce_application_url | INVOKER | apply_url text, application_url text, external_url text | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.companies_set_created_by | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.confirm_alumni_giving_contribution | SD | p_contribution_id uuid | alumni_giving_contributions | SET search_path TO 'public' |  |
| public.confirm_campaign_contribution | SD | p_contribution_id uuid | campaign_contributions | SET search_path TO 'public' |  |
| public.confirm_event_payment | SD | p_payment_id uuid | event_payment_records | SET search_path TO 'public' |  |
| public.connection_accept | SD | p_connection_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.connections_enforce_status_transitions | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.connections_fill_defaults | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.connections_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.connections_prevent_new_if_blocked | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.count_matching_job_alerts | SD | p_job_id uuid, p_keywords text[], p_location text, p_experience_level text, p_job_type text | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.count_super_admins | SD |  | integer | SET search_path TO 'public' |  |
| public.create_alumni_giving_item | SD | p_title text, p_description text DEFAULT NULL::text, p_purpose_type text DEFAULT 'institution_general'::text, p_goal_amount numeric DEFAULT NULL::numeric, p_currency text DEFAULT 'INR'::text, p_payment_mode text DEFAULT 'manual'::text, p_manual_instructions text DEFAULT NULL::text, p_reference_label text DEFAULT 'Transaction Reference / UTR'::text, p_requires_proof boolean DEFAULT true, p_is_refundable boolean DEFAULT false, p_refund_policy text DEFAULT NULL::text, p_allow_anonymous boolean DEFA | alumni_giving_items | SET search_path TO 'public' |  |
| public.create_connection_notification | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.create_controlled_notification | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb, p_severity notification_severity DEFAULT 'P2_medium'::notification_severity | uuid | SET search_path TO 'public' |  |
| public.create_conversation_for_mentorship | INVOKER | mentor_uuid uuid, mentee_uuid uuid | uuid | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.create_e2e_test_profiles | SD | p_count integer DEFAULT 1 | TABLE(profile_id uuid, email text) | SET search_path TO 'public', 'pg_temp' |  |
| public.create_e2e_test_profiles | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.create_e2e_test_users | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.create_e2e_test_users | SD | p_count integer DEFAULT 1 | TABLE(user_id uuid, email text) | SET search_path TO 'public', 'pg_temp' |  |
| public.create_email_action_token | SD | p_action_type text, p_target_id uuid, p_recipient_email text, p_target_type text DEFAULT 'job'::text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.create_email_template | SD | p_template_key text, p_subject text, p_html_content text, p_text_content text DEFAULT NULL::text, p_from_email text DEFAULT 'noreply@forgecircle.com'::text, p_from_name text DEFAULT 'ForgeCircle Platform'::text, p_category text DEFAULT 'transactional'::text, p_is_active boolean DEFAULT true | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_event_safe | SD | p_event_data jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_event_with_agenda | SD | event_data jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_group_and_add_admin | SD | group_description text, group_is_private boolean, group_name text, group_tags text[] | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_group_notification | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid DEFAULT NULL::uuid, p_link text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_group_notification_once | SD | p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer DEFAULT NULL::integer | void | SET search_path TO 'public', 'pg_temp' |  |
| public.create_institution | SD | p_name text, p_slug text, p_domain text DEFAULT NULL::text, p_primary_color text DEFAULT '#2563EB'::text, p_logo_url text DEFAULT NULL::text, p_discipline text DEFAULT 'generic'::text | uuid | SET search_path TO 'public' |  |
| public.create_job_alert | SD | p_alert_name text, p_keywords text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT 'weekly'::text, p_is_active boolean DEFAULT true | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_job_alert_ratelimited | SD | p_alert_name text, p_keywords text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT 'weekly'::text, p_is_active boolean DEFAULT true | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_job_validated | SD | p_job_data jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_new_event | INVOKER | event_data jsonb | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.create_notification | SD | user_id uuid, notification_title text, notification_message text, notification_link text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_notification | SD | target_profile_id uuid, notif_title text, notif_message text, notif_link text, notif_type text DEFAULT 'system'::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_notification | SD | recipient_id uuid, sender_id uuid, event_id uuid, type text, message text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_notification | SD | p_recipient_id uuid, p_type text, p_title text, p_body text, p_link text, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_or_update_mentor_profile | SD | p_expertise text[] DEFAULT '{}'::text[], p_mentoring_statement text DEFAULT NULL::text, p_max_mentees integer DEFAULT NULL::integer, p_availability text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.create_placement_offer | SD | p_application_id uuid, p_file_path text DEFAULT NULL::text, p_file_name text DEFAULT NULL::text, p_notes text DEFAULT NULL::text, p_ctc numeric DEFAULT NULL::numeric, p_role text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_joining_date date DEFAULT NULL::date, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.create_relationship_on_accept | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.create_report | SD | p_source text, p_target_user_id uuid, p_reason text, p_details text DEFAULT NULL::text, p_dm_message_id uuid DEFAULT NULL::uuid, p_group_post_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid, p_screenshot_path text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_session_history_from_request | SD | p_mentorship_request_id uuid, p_session_status text DEFAULT 'completed'::text, p_completion_reason text DEFAULT NULL::text, p_actual_start_time timestamp with time zone DEFAULT NULL::timestamp with time zone, p_actual_end_time timestamp with time zone DEFAULT NULL::timestamp with time zone | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.create_support_ticket | SD | p_ticket_type text, p_subject text, p_description text, p_page text DEFAULT '/'::text, p_module text DEFAULT NULL::text, p_severity text DEFAULT 'medium'::text, p_screenshot_path text DEFAULT NULL::text, p_diagnostics jsonb DEFAULT '{}'::jsonb | support_tickets | SET search_path TO 'public', 'pg_temp' |  |
| public.create_tenant | SD | p_slug text, p_name text, p_plan text DEFAULT 'starter'::text, p_primary_color text DEFAULT '#2563EB'::text, p_domain text DEFAULT NULL::text, p_logo_url text DEFAULT NULL::text, p_settings jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public' |  |
| public.create_tenant_invitation | SD | p_tenant_id uuid, p_email text, p_role text DEFAULT 'member'::text | tenant_invitations | SET search_path TO 'public' |  |
| public.create_test_users | SD |  | void | SET search_path TO 'public' |  |
| public.cron_health_check | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.cron_health_check_with_alert | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.current_role_text | SD | p_user_id uuid DEFAULT auth.uid() | text | SET search_path TO 'public', 'pg_temp' |  |
| public.current_tenant_id | SD |  | uuid | SET search_path TO 'public' |  |
| public.debug_can_edit_job | SD | p_job_id uuid, p_user uuid | TABLE(flag text, result boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.decline_job_offer | SD | p_application_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.delete_email_template | SD | p_template_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_event_safe | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_expired_archived_groups | SD |  | TABLE(deleted_group_id uuid, group_name text, days_archived integer) | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_group_post | SD | p_post_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_group_secure | SD | p_group_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_job_alert | INVOKER | p_id uuid | void | SET search_path TO 'public' |  |
| public.delete_my_achievement | SD | p_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_my_degree | SD | p_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.delete_user_avatar | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.deny_employer_directory | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.deny_full_export_attempt | SD | p_module text, p_scope text, p_reason text, p_filters jsonb DEFAULT '{}'::jsonb | jsonb | SET search_path TO 'public' |  |
| public.derive_job_state | INVOKER | j jobs | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.derive_notification_link | INVOKER | p_type text, p_metadata jsonb, p_link text DEFAULT NULL::text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.detect_risky_job_actions | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.disable_job_secure | SD | p_job_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_export_user_data | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_get_or_create_thread | SD | u1 uuid, u2 uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_get_or_create_thread_with | SD | peer_id uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_mark_thread_read | SD | p_thread_id uuid, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_threads_insert_participants | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.dm_threads_touch_after_message | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.drop_all_policies | INVOKER | target_table text | void | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.echo_test | INVOKER | p_text text | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.end_impersonation | SD | p_session_token text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_admin_moderation_fields | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_at_least_one_admin | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_at_least_one_admin_deferred | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_avatar_upload_rate | SD | p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_drive_status_transitions | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.enforce_event_admin_only_fields | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_event_registration_deadline | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_feedback_after_end | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_group_pin_limit | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_group_poll_vote_option_match | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_job_admin_columns | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_job_admin_only_fields | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_job_posting_rate_limit | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_profile_admin_only_fields | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.enforce_profile_privilege_guard | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enforce_requester_guard | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.enqueue_notification_event | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb, p_idempotency_key text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.enqueue_notification_event | SD | p_event_type notification_type_enum, p_module notification_module, p_actor_profile_id uuid, p_entity_table text, p_entity_id uuid, p_metadata jsonb DEFAULT '{}'::jsonb, p_idempotency_key text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.enqueue_user_hard_delete | SD | target_user_id uuid, reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_admin | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_alumni_giving_item_for_event_payment | SD | p_event_id uuid | alumni_giving_items | SET search_path TO 'public' |  |
| public.ensure_alumni_giving_item_for_group_campaign | SD | p_campaign_id uuid | alumni_giving_items | SET search_path TO 'public' |  |
| public.ensure_connection_on_mentorship_accept | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_dm_thread_for_mentorship | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_dm_thread_with | SD | p_other uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_dm_thread_with | SD | p_other_user_id uuid, p_context_type text, p_context_id uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_employer_company | SD |  | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_jsonb_array_from_text | INVOKER | input text | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.ensure_not_last_admin | SD | p_group_id uuid, p_target_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_profile_for_new_user | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.ensure_thread_for_connection | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.event_changes_broadcast | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.events_set_owner | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.execute_account_deletion | SD | p_request_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.execute_approved_export | SD | p_request_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.expire_expired_offers | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.expire_stale_event_payments | SD | p_max_age_days integer DEFAULT 7 | integer | SET search_path TO 'public' |  |
| public.expire_stale_mentorship_requests | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.export_admin_metrics | SD | p_format text DEFAULT 'json'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.export_user_data | SD |  | jsonb | SET search_path TO 'public' |  |
| public.fc_assert_not_employer_for_directory | INVOKER |  | void | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.fc_has_applied_to_job | SD | p_job_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_admin | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_admin | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_employer | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_employer_approved | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.fc_is_fully_approved | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_admin | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_admin | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_officer | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_officer | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_staff | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_placement_staff | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_super_admin | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_is_super_admin | INVOKER | p_user_id uuid | boolean | SET search_path TO 'public' |  |
| public.fc_tenant_visible | SD | p_tenant_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.fc_user_approval_status | SD | p_user_id uuid DEFAULT auth.uid() | text | SET search_path TO 'public', 'pg_temp' |  |
| public.find_or_create_conversation | SD | other_user_id uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.fn_notifications_audit_insert | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.format_inr | INVOKER | val bigint | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.generate_support_ticket_number | SD |  | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_active_impersonation | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_active_smtp_settings | SD |  | TABLE(id uuid, provider_name text, smtp_host text, smtp_port integer, smtp_username text, from_email text, from_name text, reply_to_email text, daily_limit integer, rate_limit_per_second integer, is_active boolean) | SET search_path TO 'public' |  |
| public.get_activity_logs | SD | p_limit integer DEFAULT 100, p_offset integer DEFAULT 0, p_user_id uuid DEFAULT NULL::uuid, p_category text DEFAULT NULL::text, p_entity_type text DEFAULT NULL::text, p_action_code text DEFAULT NULL::text, p_from_date timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to_date timestamp with time zone DEFAULT NULL::timestamp with time zone, p_search text DEFAULT NULL::text | TABLE(id uuid, user_id uuid, category text, action text, action_label text, resource_type text, resource_id uuid, entity_name text, metadata jsonb, old_values jsonb, new_values jsonb, route text, source text, impact jsonb, created_at timestamp with time zone, log_source text, actor_display_name text, actor_email text, actor_avatar_url text, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_actor_role | SD | p_user_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_analytics_summary | SD | p_period text DEFAULT '30d'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_dashboard_metrics | SD |  | json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_dashboard_metrics | SD | p_admin_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_recipient_ids | SD |  | SETOF uuid | SET search_path TO 'public' |  |
| public.get_admin_registration_chart | SD | p_days integer DEFAULT 30 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_unread_count | SD |  | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_admin_users | SD |  | TABLE(id uuid, email text, last_sign_in_at timestamp with time zone, full_name text, role text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_alert_performance_stats | SD | p_user_id uuid | TABLE(alert_id uuid, total_jobs bigint, jobs_this_week bigint, avg_match_score numeric) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_all_profiles_count_by_role_admin | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_alumni_approved_count | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_alumni_at_company | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 5 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_alumni_engagement_scores | SD | p_academic_year text DEFAULT NULL::text, p_limit integer DEFAULT 50 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_alumni_giving_admin_queue | SD | p_status_filter text DEFAULT NULL::text | TABLE(contribution_id uuid, giving_item_id uuid, item_title text, contributor_id uuid, contributor_name text, contributor_email text, amount numeric, currency text, status alumni_giving_contribution_status, proof_reference text, proof_upload_url text, is_anonymous boolean, contributor_note text, submitted_at timestamp with time zone, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_alumni_giving_items_for_entity | SD | p_link_type text, p_linked_entity_id uuid | TABLE(id uuid, title text, description text, purpose_type alumni_giving_item_purpose_type, goal_amount numeric, currency text, payment_mode alumni_giving_payment_mode, manual_instructions text, reference_label text, requires_proof boolean, is_refundable boolean, allow_anonymous boolean, allow_students boolean, allow_employers boolean, status alumni_giving_item_status, starts_at timestamp with time zone, ends_at timestamp with time zone, is_primary boolean, display_context text, total_raised nume | SET search_path TO 'public' |  |
| public.get_applicants_needing_ranking | SD | p_job_id uuid | TABLE(application_id uuid, applicant_id uuid, full_name text, degree text, field_of_study text, skills text[], years_of_experience integer, work_experience text, graduation_year integer) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_application_count | SD | p_job_id uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_application_insights | SD | p_user_id uuid | TABLE(insight_id uuid, application_id uuid, job_title text, company_name text, gap_analysis text, next_steps text[], similar_roles text[], created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_application_with_feedback | SD | p_application_id uuid | TABLE(id uuid, job_id uuid, applicant_id uuid, status text, rejection_reason text, created_at timestamp with time zone, updated_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_applications_for_job | SD | p_job_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(application_id uuid, applicant_id uuid, resume_url text, cover_letter text, status text, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_applications_for_job_v2 | SD | p_job_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, applicant_id uuid, job_id uuid, status text, created_at timestamp with time zone, applicant_name text, applicant_email text, resume_url text, rejection_reason text, employer_internal_notes text, total_count bigint, placement_status text, placement_drive_id uuid) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_avg_session_rating | SD |  | numeric | SET search_path TO 'public' |  |
| public.get_avg_time_to_fill | SD | p_days integer DEFAULT 90 | numeric | SET search_path TO 'public' |  |
| public.get_batch_placement_report | INVOKER | p_drive_id uuid | TABLE(batch text, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_bell_unread_count | SD |  | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_career_trajectory_jobs | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 5 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_cohort_tracking | SD | p_graduation_year integer DEFAULT NULL::integer | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_company_hiring_report | INVOKER | p_drive_id uuid | TABLE(company_name text, total_jobs bigint, total_applications bigint, total_offered bigint, total_hired bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_company_jobs_with_bookmarks | SD | p_company_id uuid, p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0 | SETOF json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_company_team_members | SD | p_company_id uuid DEFAULT NULL::uuid | TABLE(id uuid, user_id uuid, email text, full_name text, role text, permissions jsonb, is_active boolean, joined_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_connection_peers | SD |  | TABLE(peer_id uuid, status text, direction text, first_name text, last_name text, avatar_url text, degree_program text, department text, graduation_year integer, company_name text, current_job_title text, location text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_connection_status | SD | user_1_id uuid, user_2_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_connections_count | SD | p_user_id uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_current_user_flags | SD |  | TABLE(id uuid, role text, approval_status text, is_fully_approved boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_dashboard_stats | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_dashboard_summary_for_user | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_data_subject_requests_for_admin | SD |  | TABLE(id uuid, user_id uuid, request_type text, status text, details text, admin_notes text, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_department_placement_report | INVOKER | p_drive_id uuid | TABLE(department text, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_department_placement_summary | SD | p_academic_year text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_cards | SD | p_search text, p_limit integer, p_offset integer | TABLE(id uuid, full_name text, graduation_year integer, degree_program text, department text, current_title text, company_name text, location text, avatar_url text, role app_role_enum, is_employer boolean, connection_status text, connection_pending_side text, is_available_for_mentorship boolean, mentor_status text, mentor_expertise text[], mentor_preferences jsonb) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_plan_features | SD |  | TABLE(feature_key text, enabled boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profile | SD | p_id uuid | TABLE(id uuid, first_name text, last_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, avatar_url text, is_employer boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles | SD |  | SETOF directory_profiles_base | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles | SD | p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | SETOF directory_profiles_base | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles_advanced | SD | p_search text, p_graduation_year integer DEFAULT NULL::integer, p_department text DEFAULT NULL::text, p_degree_program text DEFAULT NULL::text, p_current_job_title text DEFAULT NULL::text, p_company_name text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_skills text[] DEFAULT NULL::text[], p_industry text DEFAULT NULL::text, p_limit integer DEFAULT 24, p_offset integer DEFAULT 0, p_sort_field text DEFAULT 'name'::text, p_sort_dir text DEFAULT 'asc'::text | TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, skills text[], industry text, total_count bigint) | SET search_path TO 'public' |  |
| public.get_directory_profiles_advanced | SD | p_search text DEFAULT NULL::text, p_graduation_year integer DEFAULT NULL::integer, p_department text DEFAULT NULL::text, p_degree_program text DEFAULT NULL::text, p_company text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_is_mentor boolean DEFAULT NULL::boolean, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, achievements jsonb, is_mentor boolean, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles_search | SD | p_search text, p_limit integer, p_offset integer | SETOF directory_profiles_base | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles_secure | SD | p_search text, p_limit integer, p_offset integer | TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_directory_profiles_secure | SD | p_search text, p_limit integer, p_offset integer, p_sort_field text, p_sort_dir text | TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint) | SET search_path TO 'public' |  |
| public.get_directory_profiles_secure_count | INVOKER | p_search text | bigint | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_directory_role_counts | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_drive_applicants | SD | p_drive_id uuid | TABLE(application_id uuid, job_id uuid, job_title text, applicant_id uuid, applicant_email text, applicant_name text, applicant_department text, applicant_batch text, cgpa numeric, backlog_status text, placement_status text, placement_notes text, shortlisted_at timestamp with time zone, interview_scheduled_at timestamp with time zone, interview_round integer, interview_feedback jsonb, is_eligible boolean, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_drive_applicants | SD | p_drive_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(application_id uuid, job_id uuid, job_title text, applicant_id uuid, applicant_email text, applicant_name text, applicant_department text, applicant_batch text, cgpa numeric, backlog_status text, placement_status text, placement_notes text, shortlisted_at timestamp with time zone, interview_scheduled_at timestamp with time zone, interview_round integer, interview_feedback jsonb, is_eligible boolean, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_drives_matching_profile | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_eligible_students_for_drive | SD | p_drive_id uuid, p_job_id uuid DEFAULT NULL::uuid | TABLE(profile_id uuid, email text, full_name text, department text, batch text, cgpa numeric, backlog_status text, is_eligible boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_email_delivery_health | SD |  | jsonb | SET search_path TO 'public' |  |
| public.get_email_template | SD | p_template_key text | TABLE(subject text, html_body text, text_body text, from_email text, from_name text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_email_template_by_id | SD | p_template_id uuid | email_templates | SET search_path TO 'public', 'pg_temp' |  |
| public.get_email_template_versions | SD | p_template_id uuid, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | TABLE(id uuid, template_id uuid, template_key text, subject text, html_body text, text_body text, version integer, change_reason text, changed_by uuid, changed_by_name text, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_email_templates | SD | p_template_key text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(id uuid, template_key text, subject text, html_content text, text_content text, from_email text, from_name text, category text, is_active boolean, created_at timestamp with time zone, updated_at timestamp with time zone, version_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_entitled_features | SD |  | jsonb | SET search_path TO 'public' |  |
| public.get_event_analytics | SD | p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date | jsonb | SET search_path TO 'public' |  |
| public.get_event_attendance_counts | SD | p_event_ids uuid[] | TABLE(event_id uuid, total_attendees integer) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_event_feedback_details | SD | p_event_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_event_feedback_summary | SD | p_event_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_event_payment_info | SD | p_event_id uuid | event_payment_settings | SET search_path TO 'public' |  |
| public.get_event_satisfaction | SD |  | numeric | SET search_path TO 'public' |  |
| public.get_expired_jobs_admin | SD | p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text | TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, location text, job_type text, experience_level text, department text, application_deadline timestamp with time zone, deadline timestamp with time zone, expires_at timestamp with time zone, status text, is_active boolean, is_approved boolean, posted_by uuid, created_by uuid, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_export_audit_logs | SD |  | TABLE(id uuid, actor_id uuid, actor_role text, action text, module text, export_scope text, filters jsonb, estimated_row_count integer, reason text, approval_status text, approved_by uuid, approved_at timestamp with time zone, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_export_requests_for_approval | SD |  | TABLE(id uuid, requester_id uuid, requester_role text, module text, scope text, reason text, filters jsonb, estimated_row_count integer, sensitive_fields_included text[], status text, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_feature_flags | SD |  | TABLE(key text, enabled boolean) | SET search_path TO 'public' |  |
| public.get_group_analytics | SD | p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date | jsonb | SET search_path TO 'public' |  |
| public.get_group_details_secure | SD | p_group_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_group_engagement_summary | SD | p_academic_year text DEFAULT NULL::text, p_limit integer DEFAULT 50 | jsonb | SET search_path TO 'public' |  |
| public.get_group_poll_option_counts | SD | p_group_id uuid | TABLE(poll_id uuid, option_id uuid, vote_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_insight_for_application | SD | p_application_id uuid, p_user_id uuid | TABLE(id uuid, gap_analysis text, next_steps text[], similar_roles text[], created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_analytics | SD | p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date | jsonb | SET search_path TO 'public' |  |
| public.get_job_application_resume_path_for_viewer | SD | p_application_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_application_timeline_for_candidate | SD | p_application_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(status text, changed_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_applications_for_owner | INVOKER | p_job_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | TABLE(application_id uuid, applicant_id uuid, applicant_name text, applicant_email text, resume_url text, status text, applied_at timestamp with time zone, total_count bigint) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_job_deadline_alerts | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_details | SD | p_id uuid | TABLE(id uuid, title text, description text, company_name text, company_logo_url text, logo_url text, location text, job_type text, department text, experience_level text, industry text, status text, is_active boolean, is_approved boolean, is_rejected boolean, deadline timestamp with time zone, application_deadline timestamp with time zone, expires_at timestamp with time zone, posted_by uuid, created_by uuid, user_id uuid, company_id uuid, salary_min integer, salary_max integer, salary_range tex | SET search_path TO 'public' |  |
| public.get_job_for_edit | SD | p_job_id uuid | jobs | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_funnel_chart | SD | p_job_id uuid | jsonb | SET search_path TO 'public' |  |
| public.get_job_posting_funnel | SD | p_job_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_job_success_rate | SD | p_days integer DEFAULT 90 | TABLE(total_applications bigint, hired_count bigint, success_rate numeric) | SET search_path TO 'public' |  |
| public.get_jobs_admin_v1 | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_status text DEFAULT 'all'::text, p_approval text DEFAULT 'all'::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_salary_min numeric DEFAULT NULL::numeric, p_salary_max numeric DEFAULT NULL::numeric, p_posted_since_days integer DEFAULT NULL::integer, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_jobs_feed | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_department text DEFAULT NULL::text | json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_jobs_public_v5 | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_department text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_industry text DEFAULT NULL::text, p_salary_min integer DEFAULT NULL::integer, p_salary_max integer DEFAULT NULL::integer, p_posted_since_days integer DEFAULT NULL::i | TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, logo_url text, application_url text, external_url text, apply_url text, source_type text, application_deadline timestamp with time zone, deadline timestamp with time zone, status text, department text, job_type text, experience_level text, industry text, location text, salary_min integer, salary_max integer, skills text[], is_active boolean, is_approved boolean, created_at timestamp with time  | SET search_path TO 'public' |  |
| public.get_jobs_public_v5 | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_department text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_industry text DEFAULT NULL::text, p_salary_min integer DEFAULT NULL::integer, p_salary_max integer DEFAULT NULL::integer, p_posted_since_days integer DEFAULT NULL::i | TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, logo_url text, application_url text, external_url text, apply_url text, source_type text, application_deadline timestamp with time zone, deadline timestamp with time zone, status text, department text, job_type text, experience_level text, industry text, location text, salary_min integer, salary_max integer, skills text[], is_active boolean, is_approved boolean, created_at timestamp with time  | SET search_path TO 'public' |  |
| public.get_jobs_public_v5_ratelimited | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_industry text DEFAULT NULL::text, p_salary_min integer DEFAULT NULL::integer, p_salary_max integer DEFAULT NULL::integer, p_posted_since_days integer DEFAULT NULL::integer | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_jobs_with_bookmark_flag | SD |  | TABLE(id uuid, title text, company_name text, location text, status text, open_at timestamp with time zone, close_at timestamp with time zone, required_skills jsonb, is_bookmarked boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_jobs_with_bookmarks | SD | p_search_query text DEFAULT ''::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0 | SETOF json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_jobs_with_bookmarks_v2 | SD | p_search_query text DEFAULT ''::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_latest_message | SD | p_conversation_id uuid | TABLE(message_id uuid, content text, sender_id uuid, sender_name text, created_at timestamp with time zone, message_type character varying, attachment_url text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_membership_map | INVOKER | p_user uuid, p_group_ids uuid[] | TABLE(group_id uuid, is_member boolean, is_admin boolean) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_mentor_contact | SD | mentor_uuid uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_mentors_for_current_mentee | SD | p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | SETOF v_mentors_public | SET search_path TO 'public', 'pg_temp' |  |
| public.get_mentorship_analytics | SD | p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date | jsonb | SET search_path TO 'public' |  |
| public.get_mentorship_effectiveness_report | SD | p_academic_year text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_mentorship_program_metrics | SD | p_academic_year text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.get_mentorship_progress | SD | p_relationship_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_mentorship_requests_this_month | SD |  | bigint | SET search_path TO 'public' |  |
| public.get_mentorship_success_rate | SD | p_days integer DEFAULT 90 | numeric | SET search_path TO 'public' |  |
| public.get_message_attachment_signed_url | SD | p_object_name text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_achievements | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_alumni_giving_contributions | SD |  | TABLE(contribution_id uuid, giving_item_id uuid, item_title text, item_purpose_type alumni_giving_item_purpose_type, amount numeric, currency text, status alumni_giving_contribution_status, is_anonymous boolean, proof_reference text, submitted_at timestamp with time zone, verified_at timestamp with time zone, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_my_cookie_consent_history | SD |  | TABLE(id uuid, consent_version text, policy_version text, categories_accepted text[], categories_rejected text[], source_page text, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_my_data_subject_requests | SD |  | TABLE(id uuid, request_type text, status text, details text, admin_notes text, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_my_degrees | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_event_feedback | SD | p_event_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_expired_jobs | SD | p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text | TABLE(id uuid, title text, company_name text, location text, job_type text, deadline timestamp with time zone, is_approved boolean, is_active boolean, created_at timestamp with time zone, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_export_download_url | SD | p_export_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_export_requests | SD |  | TABLE(id uuid, module text, scope text, reason text, status text, created_at timestamp with time zone) | SET search_path TO 'public' |  |
| public.get_my_posted_jobs | SD |  | SETOF jobs | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_posted_jobs | INVOKER | user_id uuid | TABLE(id uuid, title text, company_name text, location text, job_type text, salary_range text, description text, posted_by uuid, company_id uuid, created_at timestamp with time zone, is_active boolean, is_approved boolean, external_url text, contact_email text) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_my_posted_jobs | SD | p_status text DEFAULT NULL::text, p_offset integer DEFAULT 0, p_limit integer DEFAULT 50 | SETOF jobs | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_posted_jobs | INVOKER | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | TABLE(id uuid, title text, company_name text, company_logo_url text, location text, job_type text, experience_level text, salary_min bigint, salary_max bigint, application_deadline timestamp with time zone, is_active boolean, is_approved boolean, created_at timestamp with time zone, application_url text, source_type text, applicant_count bigint, is_bookmarked boolean, total_count bigint) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_my_posted_jobs_for | SD | p_user_id uuid, p_status text DEFAULT NULL::text, p_offset integer DEFAULT 0, p_limit integer DEFAULT 50 | SETOF jobs | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_posted_jobs_paged | SD | p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | TABLE(id uuid, title text, company_id uuid, company_name text, company_logo_url text, is_approved boolean, is_active boolean, created_at timestamp with time zone, updated_at timestamp with time zone, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_posted_jobs_v2 | SD | p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_dir text DEFAULT 'desc'::text | TABLE(id uuid, title text, company_name text, deadline timestamp with time zone, is_approved boolean, is_active boolean, created_at timestamp with time zone, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_posted_jobs_v2 | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | TABLE(id uuid, title text, company_id uuid, company_name text, company_logo_url text, created_at timestamp with time zone, updated_at timestamp with time zone, is_active boolean, is_approved boolean, application_url text, source_type text, total_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_profile_full | SD |  | SETOF profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_referral_impact | SD |  | TABLE(total_referrals bigint, converted_to_application bigint, converted_to_offer bigint, hired bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_role | SD |  | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_my_security_question | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_naac_alumni_outcome_report | SD | p_academic_year text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_news_admin_stats | SD |  | TABLE(status text, count bigint) | SET search_path TO 'public' |  |
| public.get_news_category_stats | SD |  | TABLE(category_name text, article_count bigint, total_views bigint) | SET search_path TO 'public' |  |
| public.get_news_views_over_time | SD | p_days integer DEFAULT 30 | TABLE(view_date date, view_count bigint) | SET search_path TO 'public' |  |
| public.get_nirf_placement_report | SD | p_academic_year text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_notification_analytics | SD | p_days integer DEFAULT 30 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_notifications_paginated | SD | p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_is_read boolean DEFAULT NULL::boolean | SETOF bell_notifications | SET search_path TO 'public', 'pg_temp' |  |
| public.get_offer_letter_for_applicant | SD | p_application_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_offer_letter_signed_url | SD | p_file_path text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_or_create_conversation | SD | user_1_id uuid, user_2_id uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.get_or_create_conversation | SD | target_user_id uuid | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_or_create_conversation_id | SD | target_user_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_or_create_dm_thread | SD | p_user1 uuid, p_user2 uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.get_outcome_leadership_summary | SD |  | json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_outcome_leadership_summary_filtered | SD | p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date | json | SET search_path TO 'public', 'pg_temp' |  |
| public.get_pending_admin_actions | SD |  | jsonb | SET search_path TO 'public' |  |
| public.get_pending_admin_actions | SD | p_admin_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_pending_approvals | SD | content_type text DEFAULT 'all'::text, limit_count integer DEFAULT 50 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_pending_connections_count | SD |  | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_pending_content | SD |  | TABLE(data jsonb) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_pending_transition_suggestions | SD | p_user_id uuid | TABLE(suggestion_id uuid, alert_id uuid, alert_name text, current_keywords text[], suggested_keywords text[], current_experience_level text, suggested_experience_level text, current_min_salary numeric, current_max_salary numeric, suggested_min_salary numeric, suggested_max_salary numeric, reasoning text, created_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_people_you_may_know | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 5 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_placement_drive_summary | SD | p_placement_drive_id uuid | TABLE(total_jobs bigint, total_applications bigint, total_shortlisted bigint, total_offers bigint, total_hired bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_placement_funnel | SD | p_academic_year text DEFAULT NULL::text, p_drive_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_placement_funnel_summary | SD | p_academic_year text DEFAULT NULL::text, p_drive_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public' |  |
| public.get_placement_outcome_summary | SD | p_academic_year text DEFAULT NULL::text, p_department text DEFAULT NULL::text, p_batch text DEFAULT NULL::text | TABLE(total_students integer, placed_students integer, unplaced_students integer, placement_rate numeric, total_offers integer, accepted_offers integer, pending_offers integer, total_companies_visited integer, average_package numeric, highest_package numeric, department_breakdown jsonb, batch_breakdown jsonb) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_placement_prediction | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public' |  |
| public.get_popular_news | SD | p_limit integer DEFAULT 10, p_days integer DEFAULT 30 | TABLE(id uuid, title text, slug text, view_count bigint, total_views bigint) | SET search_path TO 'public' |  |
| public.get_profile_achievements | SD | p_profile_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_profile_bookmarks | SD | p_limit integer DEFAULT 50, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public' |  |
| public.get_profile_by_id_admin | SD | p_user_id uuid | SETOF profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.get_profile_contact_details | SD | target_user_id uuid | TABLE(profile_id uuid, email text, phone_number text, has_private_email boolean, has_private_phone boolean) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_profile_for_employer | SD | p_target_id uuid, p_user uuid DEFAULT auth.uid() | TABLE(id uuid, full_name text, headline text, current_company text, current_title text, avatar_url text, city text, country text, linkedin_url text, email text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_profile_view_stats | SD | p_profile_id uuid | TABLE(total_views bigint, unique_viewers bigint, views_this_week bigint, views_this_month bigint, top_sources jsonb) | SET search_path TO 'public' |  |
| public.get_recent_activity | SD | p_limit integer DEFAULT 5 | TABLE(activity_type text, title text, ref_id uuid, url text, created_at timestamp with time zone, meta jsonb) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_role_by_name | SD | role_name text | TABLE(id uuid, name text, description text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_role_counts_for_user | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_role_id_by_name | SD | role_name text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.get_roles | SD |  | TABLE(id uuid, name text, description text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_rsvp_rate | SD |  | numeric | SET search_path TO 'public' |  |
| public.get_security_question_for_email | SD | p_email text, p_ip_address text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_signed_avatar_url | SD | p_user_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_signed_avatar_urls | SD | p_user_ids uuid[] | TABLE(user_id uuid, avatar_url text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_support_ticket_detail | SD | p_ticket_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_table_columns | SD | table_name text | TABLE(column_name text, data_type text, is_nullable boolean, column_default text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_tenant_customization | SD | p_type text, p_key text, p_default jsonb DEFAULT NULL::jsonb | jsonb | SET search_path TO 'public' |  |
| public.get_tenant_feature_flags | SD | p_tenant_id uuid | jsonb | SET search_path TO 'public' |  |
| public.get_total_alumni | SD | include_nonpublic boolean DEFAULT false | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_total_attendees | SD |  | bigint | SET search_path TO 'public' |  |
| public.get_types | INVOKER | tname text | TABLE(column_name text, data_type text) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_unplaced_students | INVOKER | p_drive_id uuid | TABLE(profile_id uuid, full_name text, email text, department text, batch text, cgpa numeric) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_message_count | SD | conv_id uuid, user_id uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_message_count | SD | p_user_id uuid DEFAULT NULL::uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_notification_count | SD |  | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_notifications_count | SD | profile_uuid uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_notifications_count | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_notifications_count_by_type | SD |  | TABLE(type text, unread_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_unread_notifications_count_by_type | SD | type_filter text | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_analytics | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_analytics_old_109720 | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_conversations | INVOKER |  | TABLE(conversation_id uuid, last_updated timestamp with time zone, participants jsonb, last_message_content text, last_message_created_at timestamp with time zone) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.get_user_conversations_v2 | SD | p_user_id uuid | TABLE(conversation_id uuid, last_message_at timestamp with time zone, created_at timestamp with time zone, participant_id uuid, participant_name text, participant_avatar text, is_online boolean, unread_count bigint) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_permissions | SD | profile_uuid uuid | TABLE(permission_name text, permission_description text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_role | SD |  | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_role | SD | p_user_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.get_user_role_safe | SD | p_user_id uuid | text | SET search_path TO 'public' |  |
| public.get_user_roles_bypass_rls | SD | profile_uuid uuid | TABLE(role_name text, role_description text) | SET search_path TO 'public', 'pg_temp' |  |
| public.get_view_columns | INVOKER | view_name text | TABLE(column_name text, data_type text) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.group_admin_risk_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.group_admin_set_membership | SD | p_group_id uuid, p_user_id uuid, p_status text, p_role text DEFAULT 'member'::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.group_membership_notify_pending | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.groups_sync_visibility | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.guard_groups_moderation_columns | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.guard_job_approval_fields | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.guard_jobs_protected_columns | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.guard_news_insert_by_feature_flag | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.handle_jobs_defaults | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.handle_mentor_rejection | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.handle_new_user_tenant_membership | SD |  | trigger | SET search_path TO 'public' |  |
| public.handle_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.hard_delete_group_post | SD | p_post_id uuid, p_reason text DEFAULT 'Moderation'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.hard_delete_profile | SD | p_user_id uuid | boolean | SET search_path TO 'public' |  |
| public.hard_delete_user | SD | uid uuid | void | SET search_path TO 'public' |  |
| public.has_application_insight | SD | p_application_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.has_permission | SD | user_id uuid, permission_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.health_check | SD |  | jsonb | SET search_path TO 'public' |  |
| public.in_app_applicant_count | SD | p_job_id uuid, p_source text | bigint | SET search_path TO 'public', 'pg_temp' |  |
| public.increment_group_rate_limit | SD | p_action_type text, p_max_per_window integer, p_window_interval interval DEFAULT '1 day'::interval | void | SET search_path TO 'public', 'pg_temp' |  |
| public.increment_job_view_count | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.increment_rate_limit | SD | p_bucket_key text, p_feature text, p_user_id text, p_window_start timestamp with time zone | integer |  |  |
| public.increment_version | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.init_my_notification_prefs | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.inventory_legacy_alumni_giving_data | SD |  | jsonb | SET search_path TO 'public' |  |
| public.invite_member_by_email | SD | p_group_id uuid, p_email text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.is_active_approved_user | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public' |  |
| public.is_admin | INVOKER | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_admin_like | INVOKER | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_admin_like | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_admin_or_event_owner | SD | p_event_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_admin_or_super_admin_or_service | INVOKER |  | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_bell_worthy | INVOKER | p_role text, p_type text, p_metadata jsonb DEFAULT '{}'::jsonb | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_connected | INVOKER | a uuid, b uuid | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_conversation_participant | SD | p_conversation_id uuid, p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_employer | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_employer_user | SD | p_user_id uuid | boolean | SET search_path TO 'public' |  |
| public.is_feature_enabled | SD | p_key text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_admin | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_eligible_user | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_manager | SD | p_group_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_member | SD | p_group_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_member | SD | p_user_id uuid, p_group_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_group_moderator | SD | p_group_id uuid, p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_internal_feature_flag | INVOKER | p_key text | boolean | SET search_path TO 'public' |  |
| public.is_member_of_group | SD | p_group_id uuid, p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_mentee_below_program_limit | SD | p_mentee_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_mentor_selectable | SD | p_mentor_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_mock_payment_allowed | SD |  | boolean | SET search_path TO 'public' |  |
| public.is_offer_letter_applicant | SD | file_path text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_offer_letter_employer | SD | file_path text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_platform_admin | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_profile_bookmarked | SD | p_profile_id uuid | boolean | SET search_path TO 'public' |  |
| public.is_profile_verified | INVOKER | uid uuid | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_safe_url | INVOKER | url text | boolean | SET search_path TO 'public' |  |
| public.is_session_revoked | SD | p_session_id uuid | boolean | SET search_path TO 'public' |  |
| public.is_site_admin | SD | p_user_id uuid | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_site_admin | SD |  | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_super_admin | SD | uid uuid | boolean | SET search_path TO 'public' |  |
| public.is_super_admin | SD |  | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_tenant_admin | SD |  | boolean | SET search_path TO 'public' |  |
| public.is_user_admin | SD | p_user_id uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_user_blocked | SD | uid uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_user_warned | SD | uid uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_valid_application_status | INVOKER | p_status text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.is_valid_application_target | INVOKER | t text | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.is_valid_drive_status_transition | INVOKER | p_old_status text, p_new_status text | boolean |  |  |
| public.is_valid_status_transition | INVOKER | p_old_status text, p_new_status text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.job_apply | SD | p_job_id uuid, p_resume_path text, p_cover_letter text DEFAULT NULL::text | job_applications | SET search_path TO 'public', 'pg_temp' |  |
| public.job_is_owned_by_me | SD | p_job_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.job_is_owned_by_user | INVOKER | p_job_id uuid, p_user uuid DEFAULT auth.uid() | boolean | SET search_path TO 'public' |  |
| public.job_portal_health_check | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.job_source_type | INVOKER | apply_url text, application_url text, external_url text | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_before_insert | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_before_insert_company | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.jobs_normalize_external_targets | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_set_creator | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_set_logo_url | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_set_owner | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_set_salary_range | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.jobs_sync_flags_from_status | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.join_group | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.join_group_v2 | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.leave_group | SD | p_group_id uuid, p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.leave_group | SD | p_group_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.list_active_alumni_giving_items_with_stats | SD |  | TABLE(id uuid, title text, description text, purpose_type alumni_giving_item_purpose_type, goal_amount numeric, currency text, payment_mode alumni_giving_payment_mode, manual_instructions text, reference_label text, requires_proof boolean, is_refundable boolean, allow_anonymous boolean, allow_students boolean, allow_employers boolean, compliance_disclaimer text, status alumni_giving_item_status, starts_at timestamp with time zone, ends_at timestamp with time zone, created_at timestamp with time  | SET search_path TO 'public' |  |
| public.list_admin_and_po_profiles | SD |  | SETOF profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.list_all_alumni_giving_items_with_stats | SD |  | TABLE(id uuid, title text, description text, purpose_type alumni_giving_item_purpose_type, goal_amount numeric, currency text, payment_mode alumni_giving_payment_mode, status alumni_giving_item_status, starts_at timestamp with time zone, ends_at timestamp with time zone, created_at timestamp with time zone, created_by uuid, total_raised numeric, verified_contributor_count bigint, link_count bigint) | SET search_path TO 'public' |  |
| public.list_group_members | SD | p_group_id uuid | TABLE(user_id uuid, full_name text, avatar_url text, headline text, role text, joined_at timestamp with time zone) | SET search_path TO 'public', 'pg_temp' |  |
| public.list_groups_for_current_user | INVOKER |  | TABLE(id uuid, name text, description text, is_private boolean, is_admin_only_posts boolean, is_approved boolean, approval_status approval_status, is_rejected boolean, is_archived boolean, alumni_only boolean, created_by uuid, group_avatar_url text, tags text[], created_at timestamp with time zone, updated_at timestamp with time zone, is_member boolean, is_admin boolean) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.list_groups_for_current_user_paged | INVOKER | p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | TABLE(id uuid, name text, description text, is_private boolean, is_admin_only_posts boolean, is_approved boolean, approval_status approval_status, is_rejected boolean, is_archived boolean, alumni_only boolean, created_by uuid, group_avatar_url text, tags text[], created_at timestamp with time zone, updated_at timestamp with time zone, is_member boolean, is_admin boolean) | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.list_my_support_tickets | SD | p_status text DEFAULT NULL::text, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0 | SETOF support_tickets | SET search_path TO 'public', 'pg_temp' |  |
| public.list_pending_members | SD | p_group_id uuid | TABLE(user_id uuid, requested_at timestamp with time zone, full_name text, avatar_url text) | SET search_path TO 'public', 'pg_temp' |  |
| public.list_tables | SD |  | TABLE(table_name text) | SET search_path TO 'public', 'pg_temp' |  |
| public.log_calendar_consent_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_connection_change | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_connection_changes_activity | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_cookie_consent | SD | p_anonymous_session_id text, p_consent_version text, p_policy_version text, p_categories_accepted text[], p_categories_rejected text[], p_source_page text, p_ip_address_hash text, p_user_agent_hash text | jsonb | SET search_path TO 'public' |  |
| public.log_directory_action | SD | p_action text, p_target_profile_id uuid DEFAULT NULL::uuid, p_meta jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public' |  |
| public.log_event_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_event_rsvp_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_group_action | SD | p_group_id uuid, p_action text, p_details jsonb DEFAULT '{}'::jsonb | void | SET search_path TO 'public', 'pg_temp' |  |
| public.log_group_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_group_leave | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.log_group_membership_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_high_value_payment_alert | SD | p_payment_id uuid, p_event_id uuid, p_user_id uuid, p_amount numeric, p_verifier_id uuid | void | SET search_path TO 'public' |  |
| public.log_job_alert_delete | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_job_application_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_job_application_delete | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_job_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_mentorship_audit | SD | p_actor_id uuid, p_actor_role text, p_entity_type text, p_entity_id uuid, p_action text, p_old_status text DEFAULT NULL::text, p_new_status text DEFAULT NULL::text, p_reason text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.log_mentorship_request_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_mentorship_schedule_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_placement_profile_update | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_profile_approval_change | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.log_profile_approval_changes | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.log_profile_changes | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.log_profile_view | SD | p_viewed_id uuid, p_source text DEFAULT 'directory'::text | void | SET search_path TO 'public' |  |
| public.lookup_profiles_by_email | SD | p_emails text[] | TABLE(id uuid, full_name text, role text) | SET search_path TO 'public', 'pg_temp' |  |
| public.manual_eligibility_override | SD | p_application_id uuid, p_eligible boolean, p_reason text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.map_legacy_notification_type | INVOKER | p_type text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.map_notification_type_to_category | INVOKER | p_type text | notification_category | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_all_my_notifications_as_read | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_all_notifications_read | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_conversation_as_read | SD | p_conversation_id uuid, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_invitation_accepted | SD | p_token text, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_messages_summary_as_read | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_notification_as_read | SD | notification_uuid uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_notification_read | SD | p_notification_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mark_notification_unread | SD | p_notification_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.match_job_to_alerts | SD | p_job_id uuid | jsonb | SET search_path TO 'public' |  |
| public.mentor_block_status_update | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.mentors_enforce_status_admin_only | SD |  | trigger | SET search_path TO 'public' |  |
| public.mentors_upsert_current | SD | p_expertise text[], p_mentoring_experience_years integer, p_max_mentees integer, p_mentoring_capacity_hours_per_month integer, p_mentoring_preferences jsonb, p_mentoring_statement text, p_mentoring_experience_description text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_end_all_between | SD | p_other_user_id uuid, p_reason text DEFAULT NULL::text | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_full_disconnect | SD | p_other_user_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_mark_user_unavailable | SD | p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_on_mentor_status_change | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_open_chat | SD | p_relationship_id uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_relationship_end | SD | p_relationship_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_request_cancel | SD | p_request_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_request_create | SD | p_mentor_id uuid, p_message text, p_goals text | uuid | SET search_path TO 'public' |  |
| public.mentorship_request_create_ratelimited | SD | p_mentor_id uuid, p_message text DEFAULT NULL::text, p_goals text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_request_respond | SD | p_request_id uuid, p_new_status text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_request_respond_safe | SD | p_request_id uuid, p_action text, p_message text DEFAULT NULL::text | json | SET search_path TO 'public' |  |
| public.mentorship_request_respond_v2 | SD | p_request_id uuid, p_action mentorship_request_status, p_reason text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_request_update_status | SD | p_request_id uuid, p_new_status text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_soft_delete_request | SD | p_request_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.mentorship_toggle_availability | SD | p_next boolean | profiles | SET search_path TO 'public', 'pg_temp' |  |
| public.moderate_content | SD | content_table text, content_id uuid, is_approved boolean, rejection_reason text DEFAULT ''::text, content_type text DEFAULT 'content'::text | json | SET search_path TO 'public', 'pg_temp' |  |
| public.moderate_content | SD | p_content_id uuid, p_content_type text, p_action text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.normalize_experience_level | INVOKER | input text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.normalize_group_name | INVOKER | p text | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.normalize_job_fields | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.normalize_job_type | INVOKER | input text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.normalize_social_link | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notifications_ensure_recipient | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notify | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admin | SD | p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_severity text DEFAULT 'info'::text, p_entity_type text DEFAULT NULL::text, p_entity_id uuid DEFAULT NULL::uuid, p_action_required boolean DEFAULT false, p_extra_metadata jsonb DEFAULT '{}'::jsonb, p_include_placement_officer boolean DEFAULT false | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admin_new_mentor_request | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admin_on_event_create | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notify_admins_new_job | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admins_new_mentor | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admins_new_user_pending | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admins_on_event | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admins_on_event_created | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_admins_on_group_post_report | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_applicant_status_change | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_chat_message | SD | p_recipient uuid, p_thread uuid, p_preview text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_connection_approved | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.notify_connection_request | SD | p_recipient uuid, p_requester uuid, p_edge uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_dm_participants | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_drive_linked_job_deactivation | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_employer_job_application | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_employer_of_application | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_event | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_event_approved_broadcast | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_event_reminders_24h | SD | p_event_id uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_event_rsvp | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_events_due_in_24h | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_interview_invite | SD | p_application_id uuid, p_when timestamp with time zone, p_link text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_job_application | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_job_application_submitted | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_job_applied | SD | p_job_id uuid, p_applicant uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_job_approved | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_job_rejected | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_mentee_response | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_mentor_request | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_mentorship_request | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_mentorship_sessions_due_in_2h | SD |  | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_new_connection_request | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notify_new_job_application | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_new_message | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_on_job_application | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notify_on_request_update | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_profile_verification | INVOKER |  | void | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.notify_referral_conversion | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_request_status_change | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_requests_on_rejection | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_unread_messages_summary | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_user | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.notify_validated | SD | p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.on_job_deadline_passed | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.on_mentorship_request_status | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.policy_exists | INVOKER | _schemaname text, _tablename text, _policyname text | boolean | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.populate_alumni_referral_on_apply | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.predict_placement_outcome | SD | p_user_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_activity_logs_mutation | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_audit_modification | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_early_event_feedback | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.prevent_export_audit_log_mutation | SD |  | trigger | SET search_path TO 'public' |  |
| public.prevent_job_invalidate_with_active_apps | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_last_admin | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.prevent_last_admin_removal | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_no_admins | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.prevent_student_mentor | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.prevent_withdraw_after_offer | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.process_email_action | SD | p_token text, p_admin_id uuid DEFAULT NULL::uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.process_email_queue | SD | p_queue_id uuid DEFAULT NULL::uuid | TABLE(queue_id uuid, recipient text, template_key text, sent boolean, error text) | SET search_path TO 'public', 'pg_temp' |  |
| public.process_event_reminders | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.process_notification_digests | SD |  | integer | SET search_path TO 'public' |  |
| public.process_notification_digests | SD | p_max_batch_size integer DEFAULT 100 | TABLE(digests_processed integer, emails_sent integer) | SET search_path TO 'public' |  |
| public.process_notification_event_mentorship_v1 | SD | p_event_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.process_test_emails | SD |  | TABLE(email text, status text, message text) | SET search_path TO 'public' |  |
| public.profiles_after_update_avatar | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.profiles_normalize_names | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.profiles_set_full_name | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.promote_waitlist_on_cancel | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.protect_admin_only_profile_fields | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.protect_jobs_admin_columns | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.protect_mentors_admin_columns | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.protect_profile_admin_columns | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.public_directory_count | INVOKER |  | integer | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.publish_scheduled_news | SD |  | integer | SET search_path TO 'public' |  |
| public.purge_expired_job_data | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.purge_expired_job_data_monitored | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.purge_notifications_admin | SD | p_user_id uuid DEFAULT NULL::uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.purge_old_logs | INVOKER | p_keep_days integer DEFAULT 365 | void | SET search_path TO 'public', 'pg_catalog' |  |
| public.purge_user_data | SD | uid uuid | void | SET search_path TO 'public' |  |
| public.queue_email | SD | p_to_email text, p_template_key text, p_template_data jsonb DEFAULT '{}'::jsonb, p_from_email text DEFAULT 'noreply@forgecircle.com'::text, p_from_name text DEFAULT 'ForgeCircle Platform'::text, p_category text DEFAULT 'transactional'::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.recommend_events_for_user | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.recommend_jobs_for_user | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.recommend_mentors_for_user | SD | p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0 | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.record_interview_feedback | SD | p_application_id uuid, p_feedback text, p_outcome text, p_round integer DEFAULT NULL::integer | void | SET search_path TO 'public', 'pg_temp' |  |
| public.record_support_search | SD | p_query text, p_page text DEFAULT NULL::text, p_module text DEFAULT NULL::text, p_results_count integer DEFAULT 0, p_clicked_article_id uuid DEFAULT NULL::uuid | support_search_logs | SET search_path TO 'public', 'pg_temp' |  |
| public.registration_check_identity | SD | p_email text, p_phone text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_group | SD | p_group_id uuid, p_reason text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_group_invitation | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_group_invite | SD | p_group_id uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_group_invite | SD | p_invite_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid | text | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_group_member | SD | p_group_id uuid, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.reject_transition_suggestion | SD | p_suggestion_id uuid, p_user_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_connection | SD | p_connection_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_connection | SD | p_user uuid, p_other uuid | integer | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_member | SD | p_group_id uuid, p_user_id uuid | void | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_package_feature_mapping | SD | p_package_key text, p_feature_key text | void | SET search_path TO 'public' |  |
| public.remove_role_bypass_rls | SD | profile_uuid uuid, role_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_team_member | SD | p_member_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_tenant_member | SD | p_tenant_id uuid, p_user_id uuid | void | SET search_path TO 'public' |  |
| public.remove_user_group_reactions | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.remove_user_role | SD | profile_uuid uuid, role_name text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.reqskills_to_jsonb | INVOKER | sk text | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.reqskills_to_jsonb | INVOKER | sk text[] | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.reqskills_to_jsonb | INVOKER | sk jsonb | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.request_account_deletion | SD | p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.request_connection | SD | p_recipient uuid | connections | SET search_path TO 'public', 'pg_temp' |  |
| public.request_connection_for_job | SD | p_job_id uuid | TABLE(connection_id uuid, status text) | SET search_path TO 'public', 'pg_temp' |  |
| public.request_connection_to_user | SD | p_recipient_id uuid | TABLE(connection_id uuid, status text) | SET search_path TO 'public', 'pg_temp' |  |
| public.request_export | SD | p_module text, p_scope text, p_filters jsonb DEFAULT NULL::jsonb, p_reason text DEFAULT NULL::text, p_format text DEFAULT 'csv'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.request_job_delete | SD | p_job_id uuid, p_reason text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.request_module_export | SD | p_module text, p_scope text, p_reason text, p_filters jsonb DEFAULT '{}'::jsonb | jsonb | SET search_path TO 'public' |  |
| public.request_my_data_export | SD |  | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.require_feature_flag | SD | p_key text | void | SET search_path TO 'public' |  |
| public.require_plan_tier | SD | p_user_id uuid, p_required_tiers text[] | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.require_super_admin | SD |  | void | SET search_path TO 'public' |  |
| public.reset_password_with_security_token | SD | p_token text, p_new_password text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.resolve_sso_provider | SD | p_email text | jsonb | SET search_path TO 'public' |  |
| public.respond_connection | SD | p_connection_id uuid, p_action text | TABLE(connection_id uuid, status text) | SET search_path TO 'public', 'pg_temp' |  |
| public.respond_to_offer | SD | p_offer_id uuid, p_response text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.respond_to_placement_offer | SD | p_offer_id uuid, p_response text, p_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.review_campaign | SD | p_campaign_id uuid, p_decision text, p_notes text DEFAULT NULL::text | group_campaigns | SET search_path TO 'public' |  |
| public.review_job_application | SD | p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.revoke_my_session | SD | p_session_id uuid, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone | void | SET search_path TO 'public' |  |
| public.revoke_tenant_entitlement | SD | p_entitlement_id uuid | void | SET search_path TO 'public' |  |
| public.rls_auto_enable | SD |  | event_trigger | SET search_path TO 'pg_catalog' |  |
| public.rollback_email_template_version | SD | p_template_id uuid, p_version_number integer | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.rsvp_to_event | INVOKER | p_event_id uuid, p_attendee_id uuid, p_attendance_status_text text | void | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.rsvp_to_event | SD | event_id uuid, response text DEFAULT 'going'::text | json | SET search_path TO 'public', 'pg_temp' |  |
| public.run_phase5a2_rpc_checks | INVOKER |  | TABLE(check_name text, passed boolean, detail text) | SET search_path TO 'public', 'pg_temp' |  |
| public.safe_admin_delete_user | SD | p_target_user_id uuid | jsonb | SET search_path TO 'public' |  |
| public.safe_to_jsonb | INVOKER | _txt text | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.sanitize_activity_description | SD | p_description text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.sanitize_job_text_fields | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.sanitize_job_urls | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.sanitize_profile_role | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.save_employer_pipeline_stages | SD | p_company_id uuid, p_stages jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.save_mentor_profile | SD | p_mentoring_capacity_hours_per_month integer, p_expertise text[], p_mentoring_preferences jsonb, p_mentoring_experience_years integer, p_mentoring_statement text, p_max_mentees integer, p_mentoring_experience_description text | mentors | SET search_path TO 'public', 'pg_temp' |  |
| public.schedule_interview | SD | p_application_id uuid, p_scheduled_at timestamp with time zone, p_round integer DEFAULT 1, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.schedule_mentorship_video_session | SD | p_mentorship_request_id uuid, p_scheduled_start_time timestamp with time zone, p_scheduled_end_time timestamp with time zone, p_timezone text DEFAULT 'Asia/Kolkata'::text, p_meeting_url text DEFAULT NULL::text, p_session_notes text DEFAULT NULL::text, p_duration_minutes integer DEFAULT 30 | jsonb | SET search_path TO 'public' |  |
| public.search_events | INVOKER | p_query text, p_status text DEFAULT NULL::text, p_type text DEFAULT NULL::text | SETOF events | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.search_events | INVOKER | q text | SETOF events | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.search_jobs_with_education | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_salary_min bigint DEFAULT NULL::bigint, p_salary_max bigint DEFAULT NULL::bigint, p_posted_since_days integer DEFAULT NULL::integer, p_match_my_education boolean DEFAULT true | jsonb | SET search_path TO 'public' |  |
| public.search_jobs_with_education | SD | p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_salary_min bigint DEFAULT NULL::bigint, p_salary_max bigint DEFAULT NULL::bigint, p_posted_since_days integer DEFAULT NULL::integer, p_match_my_education boolean DEFAULT true, p_source_filter text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.search_support_articles | SD | p_query text, p_module text DEFAULT NULL::text, p_limit integer DEFAULT 10 | TABLE(id uuid, slug text, title text, module text, snippet text, rank real) | SET search_path TO 'public', 'pg_temp' |  |
| public.self_delete_profile | SD | p_confirmation text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.send_archive_expiry_warnings | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.send_cron_failure_alert | SD | p_job_name text, p_error_message text, p_sqlstate text DEFAULT NULL::text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.send_dm_message | SD | p_thread_id uuid, p_content text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.send_dm_message | SD | p_thread_id uuid, p_body text, p_client_id text DEFAULT NULL::text, p_meta jsonb DEFAULT '{}'::jsonb | dm_messages | SET search_path TO 'public', 'pg_temp' |  |
| public.send_drive_bulk_message | SD | p_drive_id uuid, p_subject text, p_message text, p_recipient_filter text DEFAULT 'all'::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.send_event_reminders | SD |  | void | SET search_path TO 'public', 'pg_temp' |  |
| public.send_external_notification | SD | p_user_id uuid, p_category text, p_severity notification_severity DEFAULT 'P2_medium'::notification_severity, p_channels text[] DEFAULT ARRAY['in_app'::text], p_template_key text DEFAULT NULL::text, p_context jsonb DEFAULT '{}'::jsonb, p_idempotency_key text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.send_group_invite | SD | p_group_id uuid, p_invitee_email text DEFAULT NULL::text, p_invitee_id uuid DEFAULT NULL::uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.send_message_to_applicant | SD | p_application_id uuid, p_message_content text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.send_offer_letter | SD | p_application_id uuid, p_file_path text, p_file_name text, p_notes text DEFAULT NULL::text, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.send_offer_letter | SD | p_application_id uuid, p_file_path text, p_file_name text, p_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.set_application_status | SD | p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.set_application_status_basic | SD | p_application_id uuid, p_status text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.set_comment_author_and_guard | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_company_logo_from_poster | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_company_on_job_insert | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_dashboard_preferences_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_grievance_deadline | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_group_admin_only_posts | INVOKER | p_group_id uuid, p_on boolean | void | SET search_path TO 'public' |  |
| public.set_group_alumni_only | INVOKER | p_group_id uuid, p_on boolean | void | SET search_path TO 'public' |  |
| public.set_group_creator_as_admin | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_group_member_user_id | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_job_alerts_user_id | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.set_job_owner | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_job_owner_default | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.set_member_role | SD | p_group_id uuid, p_user_id uuid, p_role text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.set_my_security_question | SD | p_question text, p_answer_plaintext text | jsonb | SET search_path TO 'public', 'extensions', 'pg_temp' |  |
| public.set_own_role | SD | p_new_role text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.set_support_updated_at | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.set_timestamps | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.set_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.should_deliver_in_app | INVOKER | p_user_id uuid, p_type text | boolean | SET search_path TO 'public' |  |
| public.should_notify_telegram | SD | p_user_id uuid, p_type text | boolean | SET search_path TO 'public' |  |
| public.should_notify_user | SD | p_user_id uuid, p_channel text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.should_send_notification | SD | p_user_id uuid, p_type text | boolean | SET search_path TO 'public' |  |
| public.should_send_via_channel_v2 | SD | p_recipient_id uuid, p_notification_type text, p_channel text, p_severity notification_severity DEFAULT 'P2_medium'::notification_severity | boolean | SET search_path TO 'public' |  |
| public.start_impersonation | SD | p_target_user_id uuid, p_ip_address text DEFAULT NULL::text, p_user_agent text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.start_or_get_conversation | SD | other_user uuid | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.submit_alumni_giving_contribution | SD | p_giving_item_id uuid, p_amount numeric, p_proof_reference text, p_is_anonymous boolean DEFAULT false, p_contributor_note text DEFAULT NULL::text, p_proof_upload_url text DEFAULT NULL::text | alumni_giving_contributions | SET search_path TO 'public' |  |
| public.submit_data_subject_request | SD | p_request_type text, p_details text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.submit_event_feedback | SD | p_event_id uuid, p_overall_rating smallint, p_content_rating smallint DEFAULT NULL::smallint, p_speakers_rating smallint DEFAULT NULL::smallint, p_logistics_rating smallint DEFAULT NULL::smallint, p_venue_rating smallint DEFAULT NULL::smallint, p_communication_rating smallint DEFAULT NULL::smallint, p_worked_well text DEFAULT NULL::text, p_could_improve text DEFAULT NULL::text, p_interest_level text DEFAULT NULL::text, p_future_suggestions text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.submit_event_payment | SD | p_event_id uuid, p_proof_reference text, p_proof_notes text DEFAULT NULL::text, p_proof_upload_url text DEFAULT NULL::text | event_payment_records | SET search_path TO 'public' |  |
| public.submit_mentorship_feedback | SD | p_relationship_id uuid, p_feedback text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_company_logo_from_avatar | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_company_logo_from_profile | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_event_is_approved | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.sync_is_approved_from_status | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.sync_is_approved_with_approval_status | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_job_deadlines | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_membership_to_members | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_offer_status_to_application | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_primary_degree_to_profile | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.sync_resume_profile_to_job_alert | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.test123 | INVOKER |  | integer |  |  |
| public.test_dummy2 | INVOKER |  | integer |  |  |
| public.test_dummy_wrapper | INVOKER |  | integer |  |  |
| public.test_email_configuration | SD | p_test_email text | jsonb | SET search_path TO 'public' |  |
| public.test_resend_email | SD | test_email text, test_subject text DEFAULT 'Test from Forgecircle'::text | text | SET search_path TO 'public', 'pg_temp' |  |
| public.test_send_email_template | SD | p_template_key text, p_test_email text, p_template_data jsonb DEFAULT '{}'::jsonb | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.tg_connections_timestamps | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.tg_set_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.toggle_goal_achieved | SD | p_relationship_id uuid, p_goal_id text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.toggle_job_bookmark | SD | p_job_id uuid | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.toggle_job_visibility | SD | p_job_id uuid, p_is_active boolean | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.toggle_profile_bookmark | SD | p_profile_id uuid, p_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.touch_sso_config_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_attach_user_to_batch_group | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_block_alumni_giving_contribution_when_disabled | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_block_dm_message_when_disabled | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_block_dm_thread_when_disabled | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_block_event_rsvp_when_disabled | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_block_group_comment_when_disabled | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_block_group_post_when_disabled | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_check_connection_before_message | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_check_feedback_window | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_connection_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_contact_submissions_updated_at | INVOKER |  | trigger |  |  |
| public.trg_ensure_default_membership | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_event_attendee_cancel_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_event_attendee_invite_or_rsvp_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_event_feedback_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_event_owner_admin_notify | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_events_update_broadcast | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_feature_catalog_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_fn_notify_admins_new_event | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_fn_notify_admins_new_job | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_fn_notify_mentor_new_request | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_group_join_request_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_groups_add_owner_membership | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.trg_groups_set_created_by | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_groups_set_name_norm | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.trg_groups_stamp_approval | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.trg_job_applications_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_jobs_lifecycle_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_jobs_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_mentorship_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_mentorship_relationships_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_mentorship_requests_notifications | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_news_audit | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.trg_news_comment_audit | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.trg_news_comments_touch | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_news_count_views | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.trg_packages_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_process_notification_event_mentorship | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_profiles_set_tenant_id | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_protect_feedback_columns | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_send_telegram_notification | SD |  | trigger | SET search_path TO 'public' |  |
| public.trg_support_ticket_status_history | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_sync_approval_columns | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_tenant_customizations_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trg_tenant_entitlements_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.trigger_send_email | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_alumni_giving_item_status | SD | p_item_id uuid, p_new_status text | alumni_giving_items | SET search_path TO 'public' |  |
| public.update_alumni_referral_outcome | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_application_pipeline_status | SD | p_application_id uuid, p_new_status text, p_notes text DEFAULT NULL::text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.update_application_status | SD | p_application_id uuid, p_new_status text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text, p_interview_scheduled_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_interview_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_calendar_consent | SD | p_calendar_sync_enabled boolean, p_calendar_sync_provider text DEFAULT 'none'::text, p_consent_ip text DEFAULT NULL::text, p_consent_user_agent text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_connection_status | SD | p_connection_id uuid, p_new_status text | void | SET search_path TO 'public' |  |
| public.update_conversation_last_message | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_conversation_last_message_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_conversation_last_message_timestamp | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_conversation_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_data_subject_request | SD | p_request_id uuid, p_status text, p_admin_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.update_email_template | SD | p_template_id uuid, p_subject text DEFAULT NULL::text, p_html_content text DEFAULT NULL::text, p_text_content text DEFAULT NULL::text, p_from_email text DEFAULT NULL::text, p_from_name text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean, p_change_notes text DEFAULT NULL::text | uuid | SET search_path TO 'public', 'pg_temp' |  |
| public.update_event_published_status | SD | event_id uuid, status_value text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_event_safe | SD | p_event_id uuid, p_event_data jsonb | void | SET search_path TO 'public', 'pg_temp' |  |
| public.update_event_status_rpc | INVOKER | event_id uuid, new_status text | jsonb | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_full_name | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_group_avatar | INVOKER | p_group_id uuid, p_url text | void | SET search_path TO 'public' |  |
| public.update_institution_branding | SD | p_tenant_id uuid DEFAULT NULL::uuid, p_name text DEFAULT NULL::text, p_domain text DEFAULT NULL::text, p_primary_color text DEFAULT NULL::text, p_logo_url text DEFAULT NULL::text, p_sidebar_background text DEFAULT NULL::text, p_discipline text DEFAULT NULL::text | tenants | SET search_path TO 'public' |  |
| public.update_job_alert | INVOKER | p_id uuid, p_alert_name text DEFAULT NULL::text, p_keywords text[] DEFAULT NULL::text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean | SETOF job_alerts | SET search_path TO 'public' |  |
| public.update_job_application_status | SD | p_application_id uuid, p_new_status text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text, p_interview_scheduled_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_interview_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_job_validated | SD | p_job_id uuid, p_job_data jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_mentorship_goals | SD | p_relationship_id uuid, p_goals jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_mentorship_google_meet_details | SD | p_mentorship_request_id uuid, p_google_meet_link text, p_google_calendar_event_id text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_mentorship_meeting_link | SD | p_mentorship_request_id uuid, p_meeting_url text, p_session_notes text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_offer_letters_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_package_feature_mapping | SD | p_package_key text, p_feature_key text, p_is_included boolean DEFAULT true, p_is_addon boolean DEFAULT false | void | SET search_path TO 'public' |  |
| public.update_placement_drive_status | SD | p_drive_id uuid, p_new_status text | void | SET search_path TO 'public' |  |
| public.update_profile_timestamp_on_avatar_change | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_security_questions_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_session_feedback | SD | p_session_history_id uuid, p_mentor_feedback text DEFAULT NULL::text, p_mentor_rating integer DEFAULT NULL::integer, p_mentor_feedback_topics text[] DEFAULT NULL::text[], p_mentee_feedback text DEFAULT NULL::text, p_mentee_rating integer DEFAULT NULL::integer, p_mentee_feedback_topics text[] DEFAULT NULL::text[] | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_support_article_search_vector | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_team_member_role | SD | p_member_id uuid, p_new_role text, p_new_permissions jsonb DEFAULT NULL::jsonb | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.update_tenant | SD | p_tenant_id uuid, p_name text DEFAULT NULL::text, p_plan text DEFAULT NULL::text, p_primary_color text DEFAULT NULL::text, p_domain text DEFAULT NULL::text, p_logo_url text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean, p_settings jsonb DEFAULT NULL::jsonb | void | SET search_path TO 'public' |  |
| public.update_timestamp | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.update_updated_at | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_updated_at_column | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.update_user_avatar | SD | p_file_path text | void | SET search_path TO 'public', 'pg_temp' |  |
| public.update_user_invitations_updated_at | INVOKER |  | trigger | SET search_path TO 'public' |  |
| public.update_user_role | SD | user_id uuid, new_role text | json | SET search_path TO 'public', 'pg_temp' |  |
| public.upsert_degree_by_code | INVOKER | p_code text, p_label text DEFAULT NULL::text | text | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.upsert_department | INVOKER | IN p_degree_code text, IN p_dept text, IN p_degree_label text DEFAULT NULL::text |  | SET search_path TO 'public', 'pg_temp' |  |
| public.upsert_my_achievement | SD | p_id uuid DEFAULT NULL::uuid, p_category text DEFAULT NULL::text, p_title text DEFAULT NULL::text, p_issuer text DEFAULT NULL::text, p_date_awarded date DEFAULT NULL::date, p_url text DEFAULT NULL::text, p_description text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.upsert_my_degree | SD | p_id uuid DEFAULT NULL::uuid, p_degree_code text DEFAULT NULL::text, p_institution_name text DEFAULT NULL::text, p_graduation_year integer DEFAULT NULL::integer, p_is_primary boolean DEFAULT false | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.upsert_notification_digest | SD | p_recipient_id uuid, p_digest_type text, p_item jsonb, p_batch_interval_minutes integer DEFAULT 15 | uuid | SET search_path TO 'public' |  |
| public.upsert_smtp_settings | SD | p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer | uuid | SET search_path TO 'public' |  |
| public.user_activity_logs_sync | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.user_block | SD | p_other_user_id uuid, p_reason text DEFAULT NULL::text | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.validate_backfill_status | SD |  | jsonb | SET search_path TO 'public' |  |
| public.validate_impersonation_token | SD | p_session_token text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.validate_invitation_token | SD | p_token text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.validate_job_deadlines | SD |  | trigger | SET search_path TO 'public', 'pg_temp' |  |
| public.validate_notification_metadata | INVOKER | p_type text, p_metadata jsonb | boolean | SET search_path TO 'public', 'pg_temp' |  |
| public.validate_profile_fields | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.validate_social_links | INVOKER |  | trigger | SET search_path TO 'public', 'auth', 'extensions' |  |
| public.verify_alumni_giving_contribution | SD | p_contribution_id uuid, p_decision text, p_notes text DEFAULT NULL::text | alumni_giving_contributions | SET search_path TO 'public' |  |
| public.verify_campaign_contribution | SD | p_contribution_id uuid, p_decision text, p_notes text DEFAULT NULL::text | campaign_contributions | SET search_path TO 'public' |  |
| public.verify_event_payment | SD | p_payment_id uuid, p_decision text, p_notes text DEFAULT NULL::text | event_payment_records | SET search_path TO 'public' |  |
| public.verify_my_security_answer | SD | p_answer_plaintext text | boolean | SET search_path TO 'public', 'extensions', 'pg_temp' |  |
| public.verify_security_answer_for_reset | SD | p_email text, p_answer text, p_ip_address text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'extensions', 'pg_temp' |  |
| public.withdraw_application | SD | p_application_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.withdraw_job_application | SD | p_application_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public' |  |
| public.withdraw_offer | SD | p_offer_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.withdraw_offer_letter | SD | p_offer_id uuid, p_reason text DEFAULT NULL::text | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| public.withdraw_placement_offer | SD | p_offer_id uuid | jsonb | SET search_path TO 'public', 'pg_temp' |  |
| realtime.apply_rls | INVOKER | wal jsonb, max_record_bytes integer DEFAULT (1024 * 1024) | SETOF realtime.wal_rls |  |  |
| realtime.broadcast_changes | INVOKER | topic_name text, event_name text, operation text, table_name text, table_schema text, new record, old record, level text DEFAULT 'ROW'::text | void |  |  |
| realtime.build_prepared_statement_sql | INVOKER | prepared_statement_name text, entity regclass, columns realtime.wal_column[] | text |  |  |
| realtime.cast | INVOKER | val text, type_ regtype | jsonb |  |  |
| realtime.check_equality_op | INVOKER | op realtime.equality_op, type_ regtype, val_1 text, val_2 text | boolean |  |  |
| realtime.is_visible_through_filters | INVOKER | columns realtime.wal_column[], filters realtime.user_defined_filter[] | boolean |  |  |
| realtime.list_changes | INVOKER | publication name, slot_name name, max_changes integer, max_record_bytes integer | TABLE(wal jsonb, is_rls_enabled boolean, subscription_ids uuid[], errors text[], slot_changes_count bigint) |  |  |
| realtime.quote_wal2json | INVOKER | entity regclass | text |  |  |
| realtime.send | INVOKER | payload jsonb, event text, topic text, private boolean DEFAULT true | void |  |  |
| realtime.send_binary | INVOKER | payload bytea, event text, topic text, private boolean DEFAULT true | void |  |  |
| realtime.subscription_check_filters | INVOKER |  | trigger |  |  |
| realtime.to_regrole | INVOKER | role_name text | regrole |  |  |
| realtime.topic | INVOKER |  | text |  |  |
| realtime.wal2json_escape_identifier | INVOKER | name text | text |  |  |
| storage.allow_any_operation | INVOKER | expected_operations text[] | boolean |  |  |
| storage.allow_only_operation | INVOKER | expected_operation text | boolean |  |  |
| storage.can_insert_object | INVOKER | bucketid text, name text, owner uuid, metadata jsonb | void |  |  |
| storage.enforce_bucket_name_length | INVOKER |  | trigger |  |  |
| storage.extension | INVOKER | name text | text |  |  |
| storage.filename | INVOKER | name text | text |  |  |
| storage.foldername | INVOKER | name text | text[] |  |  |
| storage.get_common_prefix | INVOKER | p_key text, p_prefix text, p_delimiter text | text |  |  |
| storage.get_size_by_bucket | INVOKER |  | TABLE(size bigint, bucket_id text) |  |  |
| storage.list_multipart_uploads_with_delimiter | INVOKER | bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, next_key_token text DEFAULT ''::text, next_upload_token text DEFAULT ''::text | TABLE(key text, id text, created_at timestamp with time zone) |  |  |
| storage.list_objects_with_delimiter | INVOKER | _bucket_id text, prefix_param text, delimiter_param text, max_keys integer DEFAULT 100, start_after text DEFAULT ''::text, next_token text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text | TABLE(name text, id uuid, metadata jsonb, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone) |  |  |
| storage.operation | INVOKER |  | text |  |  |
| storage.protect_delete | INVOKER |  | trigger |  |  |
| storage.search | INVOKER | prefix text, bucketname text, limits integer DEFAULT 100, levels integer DEFAULT 1, offsets integer DEFAULT 0, search text DEFAULT ''::text, sortcolumn text DEFAULT 'name'::text, sortorder text DEFAULT 'asc'::text | TABLE(name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb) |  |  |
| storage.search_by_timestamp | INVOKER | p_prefix text, p_bucket_id text, p_limit integer, p_level integer, p_start_after text, p_sort_order text, p_sort_column text, p_sort_column_after text | TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb) |  |  |
| storage.search_v2 | INVOKER | prefix text, bucket_name text, limits integer DEFAULT 100, levels integer DEFAULT 1, start_after text DEFAULT ''::text, sort_order text DEFAULT 'asc'::text, sort_column text DEFAULT 'name'::text, sort_column_after text DEFAULT ''::text | TABLE(key text, name text, id uuid, updated_at timestamp with time zone, created_at timestamp with time zone, last_accessed_at timestamp with time zone, metadata jsonb) |  |  |
| storage.update_updated_at_column | INVOKER |  | trigger |  |  |
| supabase_functions.http_request | SD |  | trigger | SET search_path TO 'supabase_functions' |  |
| vault._crypto_aead_det_decrypt | INVOKER | message bytea, additional bytea, key_id bigint, context bytea DEFAULT '\x7067736f6469756d'::bytea, nonce bytea DEFAULT NULL::bytea | bytea |  |  |
| vault._crypto_aead_det_encrypt | INVOKER | message bytea, additional bytea, key_id bigint, context bytea DEFAULT '\x7067736f6469756d'::bytea, nonce bytea DEFAULT NULL::bytea | bytea |  |  |
| vault._crypto_aead_det_noncegen | INVOKER |  | bytea |  |  |
| vault.create_secret | SD | new_secret text, new_name text DEFAULT NULL::text, new_description text DEFAULT ''::text, new_key_id uuid DEFAULT NULL::uuid | uuid | SET search_path TO '' |  |
| vault.update_secret | SD | secret_id uuid, new_secret text DEFAULT NULL::text, new_name text DEFAULT NULL::text, new_description text DEFAULT NULL::text, new_key_id uuid DEFAULT NULL::uuid | void | SET search_path TO '' |  |

