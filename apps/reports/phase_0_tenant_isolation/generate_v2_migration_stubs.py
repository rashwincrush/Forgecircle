#!/usr/bin/env python3
"""
Stage 6 generator: V2 data migration SQL stubs.

Reads from the isolated source (`forgecircle_live`) and target (`postgres`)
Supabase local databases and writes idempotent INSERT ... SELECT stubs under
supabase/schema_blueprints/forgecircle_v2/migration_stubs/.

Scope:
- Read only from V2_DATA_MIGRATION_MAP.md, main_schema.sql, schema_blueprints.
- Do not apply SQL, mutate production, or drop/archive anything.
- If tenant_id cannot be safely derived, table/column is logged to UNRESOLVED_MAPPING_DECISIONS.md.
"""

import os
import re
import psycopg2
from collections import defaultdict
from datetime import datetime, timezone

LIVE_DB = "postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live"
V2_DB = "postgresql://postgres:postgres@127.0.0.1:54322/postgres"

STUB_DIR = "/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/schema_blueprints/forgecircle_v2/migration_stubs"
REPORT_DIR = "/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/phase_0_tenant_isolation"

OS = os.name

def connect(url):
    return psycopg2.connect(url)


def get_columns(cur, table, schema="public"):
    cur.execute(
        """
        SELECT column_name, data_type, udt_name, is_nullable, column_default
        FROM information_schema.columns
        WHERE table_schema = %s AND table_name = %s
        ORDER BY ordinal_position;
        """,
        (schema, table),
    )
    cols = {}
    for name, dtype, udt, nullable, default in cur.fetchall():
        if dtype == "ARRAY":
            dtype = f"{udt}[]"
        elif udt and udt != "_" + dtype and udt != dtype:
            # user-defined / enum / custom type
            dtype = f"{dtype}({udt})"
        cols[name] = {"type": dtype, "nullable": nullable, "default": default}
    return cols


def table_exists(cur, table, schema="public"):
    cur.execute(
        "SELECT 1 FROM information_schema.tables WHERE table_schema=%s AND table_name=%s;",
        (schema, table),
    )
    return cur.fetchone() is not None


def is_uuid_type(t):
    return t in ("uuid", "uuid()", "uuid(gen_random_uuid)")


def is_textish(t):
    return t in ("text", "character varying") or t.startswith("text(") or t.startswith("character varying(")


def is_enum(t):
    return "USER-DEFINED" in t or "(" in t and not t.endswith("[]")


def is_array(t):
    return t.endswith("[]")


def needs_cast(src_type, tgt_type):
    """Heuristic: do we need a cast?"""
    if src_type == tgt_type:
        return False
    # timestamps
    if "timestamp with time zone" in src_type and "timestamp with time zone" in tgt_type:
        return False
    # uuid <-> uuid
    if "uuid" in src_type and "uuid" in tgt_type:
        return False
    # text-ish <-> text-ish
    if is_textish(src_type) and is_textish(tgt_type):
        return False
    # jsonb <-> jsonb
    if "jsonb" in src_type and "jsonb" in tgt_type:
        return False
    # integer <-> integer
    if "integer" in src_type and "integer" in tgt_type:
        return False
    # boolean <-> boolean
    if "boolean" in src_type and "boolean" in tgt_type:
        return False
    return True


def cast_expression(col, src_type, tgt_type):
    expr = f"s.{col}"
    if needs_cast(src_type, tgt_type):
        # determine a reasonable cast target
        if is_enum(tgt_type):
            enum_name = tgt_type.split("(")[-1].rstrip(")") if "(" in tgt_type else None
            if enum_name:
                return f"{expr}::{enum_name}"
        if is_array(tgt_type) and not is_array(src_type):
            return f"ARRAY[{expr}]::text[]"
        if "text" in tgt_type:
            return f"{expr}::text"
        if "boolean" in tgt_type and "text" in src_type:
            return f"({expr}::boolean)"
        if "uuid" in tgt_type:
            return f"{expr}::uuid"
        if "jsonb" in tgt_type:
            return f"{expr}::jsonb"
        if "integer" in tgt_type:
            return f"{expr}::integer"
        if "timestamp with time zone" in tgt_type:
            return f"{expr}::timestamptz"
        # generic
        return f"{expr}::text"
    return expr


def derive_tenant_id(target_table, target_cols, source_cols, source_table):
    """Return (expression, unresolved_note) for the target tenant_id column."""
    # Direct source tenant column
    if "tenant_id" in source_cols:
        return "s.tenant_id", None
    if "organization_id" in source_cols:
        return "s.organization_id", None
    # Common FK-based derivations
    if "company_id" in source_cols:
        return f"(SELECT c.tenant_id FROM companies c WHERE c.id = s.company_id LIMIT 1)", f"TODO: verify companies.tenant_id is populated before migrating {target_table}"
    if "group_id" in source_cols or "networking_group_id" in source_cols:
        fk = "group_id" if "group_id" in source_cols else "networking_group_id"
        return f"(SELECT g.tenant_id FROM groups g WHERE g.id = s.{fk} LIMIT 1)", f"TODO: verify groups.tenant_id is populated before migrating {target_table}"
    if "conversation_id" in source_cols:
        return f"(SELECT c.tenant_id FROM conversations c WHERE c.id = s.conversation_id LIMIT 1)", f"TODO: verify conversations.tenant_id is populated before migrating {target_table}"
    if "thread_id" in source_cols:
        return f"(SELECT t.tenant_id FROM dm_threads t WHERE t.id = s.thread_id LIMIT 1)", f"TODO: verify dm_threads.tenant_id is populated before migrating {target_table}"
    if "event_id" in source_cols:
        return f"(SELECT e.tenant_id FROM events e WHERE e.id = s.event_id LIMIT 1)", f"TODO: verify events.tenant_id is populated before migrating {target_table}"
    if "job_id" in source_cols:
        return f"(SELECT j.tenant_id FROM jobs j WHERE j.id = s.job_id LIMIT 1)", f"TODO: verify jobs.tenant_id is populated before migrating {target_table}"
    if "placement_drive_id" in source_cols:
        return f"(SELECT d.tenant_id FROM placement_drives d WHERE d.id = s.placement_drive_id LIMIT 1)", f"TODO: verify placement_drives.tenant_id is populated before migrating {target_table}"
    if "ticket_id" in source_cols:
        return f"(SELECT t.tenant_id FROM support_tickets t WHERE t.id = s.ticket_id LIMIT 1)", f"TODO: verify support_tickets.tenant_id is populated before migrating {target_table}"
    if "created_by" in source_cols or "sender_id" in source_cols or "actor_id" in source_cols:
        actor = next(c for c in ["created_by","sender_id","actor_id","user_id","admin_id"] if c in source_cols)
        return f"(SELECT p.tenant_id FROM profiles p WHERE p.id = s.{actor} LIMIT 1)", f"TODO: {target_table}.tenant_id derived from actor profile.tenant_id; may be the platform default for all rows"
    return None, f"{target_table}.tenant_id cannot be derived from {source_table}; no tenant_id, company_id, group_id, event_id, job_id, or actor FK found"


# -----------------------------------------------------------------------------
# SPEC: which source table to use for each V2 target and any hand-crafted
# column expressions.  `source` of None means "no safe source; seed/unresolved".
# -----------------------------------------------------------------------------

SPEC = {
    "identity_core.sql": {
        "order": 0,
        "tables": [
            {
                "target": "tenants",
                "source": "tenants",
                "conflict": "ON CONFLICT (id) DO UPDATE SET legal_name=EXCLUDED.legal_name, display_name=EXCLUDED.display_name, status=EXCLUDED.status, updated_at=now()",
                "overrides": {
                    "legal_name": "s.name::text",
                    "display_name": "s.name::text",
                    "primary_domain": "s.domain::text",
                    "status": "CASE WHEN s.is_active THEN 'active'::tenant_status_enum ELSE 'discovery'::tenant_status_enum END",
                    "country_code": "'IN'::text",
                    "timezone": "'Asia/Kolkata'::text",
                },
                "unresolved": ["settings JSON dropped; logo_url and primary_color have no V2 tenants columns"],
            },
            {
                "target": "profiles",
                "source": "profiles",
                "conflict": "ON CONFLICT (id) DO UPDATE SET full_name=EXCLUDED.full_name, lifecycle_status=EXCLUDED.lifecycle_status, updated_at=now()",
                "overrides": {
                    "tenant_id": "s.tenant_id",
                    "default_tenant_id": "s.tenant_id",
                    "full_name": "COALESCE(NULLIF(TRIM(s.full_name),''), NULLIF(TRIM(CONCAT(s.first_name,' ',s.last_name)),''))::text",
                    "lifecycle_status": "CASE WHEN s.is_deleted THEN 'deleted' WHEN s.is_active THEN 'active' ELSE 'inactive' END::text",
                    "is_deleted": "s.is_deleted",
                    "created_at": "COALESCE(s.created_at, now())",
                    "updated_at": "COALESCE(s.updated_at, now())",
                },
                "unresolved": ["profiles.tenant_id / default_tenant_id currently mapped from source tenant_id; if all rows share the platform default tenant, multi-tenant assignment must come from tenant_memberships or a manual mapping"],
            },
            {
                "target": "platform_memberships",
                "source": "profiles",
                "where": "s.is_admin = true OR s.role IN ('super_admin','platform_admin','admin')",
                "conflict": "ON CONFLICT (user_id, role) DO UPDATE SET is_active=EXCLUDED.is_active, granted_at=EXCLUDED.granted_at, updated_at=now()",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "user_id": "s.id",
                    "role": "CASE WHEN s.is_admin THEN 'platform_admin'::platform_role_enum ELSE 'platform_admin'::platform_role_enum END",
                    "is_active": "COALESCE(s.is_active, true)",
                    "granted_at": "COALESCE(s.created_at, now())",
                },
                "unresolved": ["platform_memberships has no direct source; deriving platform role from profiles.is_admin/role is a guess. True platform role must come from a platform-role audit."],
            },
            {
                "target": "tenant_memberships",
                "source": "tenant_memberships",
                "conflict": "ON CONFLICT (id) DO UPDATE SET role=EXCLUDED.role, is_active=EXCLUDED.is_active, revoked_at=EXCLUDED.revoked_at, updated_at=now()",
                "overrides": {
                    "granted_at": "COALESCE(s.created_at, now())",
                    "revoked_at": "CASE WHEN s.is_active = false THEN COALESCE(s.updated_at, now()) END",
                    "role": "COALESCE(s.role::tenant_role_enum, 'member'::tenant_role_enum)",
                },
                "unresolved": ["tenant_memberships.role text values may not match tenant_role_enum labels exactly; verify before cast."],
            },
            {
                "target": "tenant_customizations",
                "source": "tenant_customizations",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "catalog_table": "s.customization_type::text",
                    "catalog_record_id": "gen_random_uuid()",
                    "override_data": "jsonb_build_object('key', s.key, 'value', s.value, 'metadata', s.metadata)",
                    "is_active": "COALESCE(s.is_active, true)",
                    "created_by": "NULL::uuid",
                },
                "unresolved": ["tenant_customizations shape differs: live is key/value per tenant; V2 is catalog_record override. catalog_record_id is synthetic and must be reconciled with the real catalog tables."],
            },
            {
                "target": "tenant_module_entitlements",
                "source": None,
                "conflict": "ON CONFLICT (tenant_id, module_key) DO NOTHING",
                "unresolved": ["tenant_module_entitlements has no live source; seed from module_catalog + live packages/package_features or create defaults after tenant migration."],
            },
        ],
    },
    "global_catalogs.sql": {
        "order": 1,
        "tables": [
            {
                "target": "feature_catalog",
                "source": "feature_catalog",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now()",
                "overrides": {
                    "name": "COALESCE(NULLIF(TRIM(s.display_name),''), s.feature_key)::text",
                    "category": "s.module::text",
                    "is_active": "COALESCE(s.readiness_status = 'ready', true)",
                },
            },
            {
                "target": "packages",
                "source": "packages",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_public=EXCLUDED.is_public, updated_at=now()",
                "overrides": {
                    "name": "COALESCE(NULLIF(TRIM(s.display_name),''), s.name)::text",
                    "code": "COALESCE(s.package_key, s.name)::text",
                    "is_public": "false",
                },
                "unresolved": ["packages currency/pricing columns removed in V2; pricing moved to package_features or billing tables"],
            },
            {
                "target": "package_features",
                "source": "package_features",
                "conflict": "ON CONFLICT (package_id, feature_id) DO UPDATE SET is_active=EXCLUDED.is_active, is_included=EXCLUDED.is_included, updated_at=now()",
                "overrides": {
                    "feature_id": "(SELECT f.id FROM feature_catalog f WHERE f.feature_key = s.feature_key LIMIT 1)",
                    "is_active": "s.is_included",
                    "updated_at": "COALESCE(s.created_at, now())",
                },
                "unresolved": ["package_features.feature_id mapped via feature_catalog.feature_key lookup; run after feature_catalog is loaded."],
            },
            {
                "target": "module_catalog",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["module_catalog is a new V2 catalog; seed static module rows (identity, alumni_directory, groups_community, events, jobs, mentorship, messaging, notifications, imports)."],
            },
            {
                "target": "template_packs",
                "source": "template_packs",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_public=EXCLUDED.is_public, updated_at=now()",
                "overrides": {
                    "code": "s.pack_key::text",
                    "name": "COALESCE(NULLIF(TRIM(s.display_name),''), s.name)::text",
                    "is_public": "false",
                },
            },
            {
                "target": "degrees",
                "source": "degrees",
                "conflict": "ON CONFLICT (code) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now()",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "name": "COALESCE(s.label, s.code)::text",
                    "level": "'undergraduate'::text",
                    "is_active": "true",
                    "created_at": "now()",
                    "updated_at": "now()",
                },
                "unresolved": ["Source degrees table has only code/label and no UUID id. V2 id is synthetic; degree_programs.degree_id must be looked up by degrees.code."],
            },
            {
                "target": "degree_programs",
                "source": "degree_programs",
                "conflict": "ON CONFLICT (degree_id, code) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now()",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "name": "COALESCE(s.label, s.code)::text",
                    "degree_id": "(SELECT d.id FROM degrees d WHERE d.code = s.code LIMIT 1)",
                    "code": "s.code::text",
                    "is_active": "true",
                    "created_at": "now()",
                    "updated_at": "now()",
                },
                "unresolved": ["degree_programs.degree_id is guessed by matching source code to degrees.code; verify domain semantics."],
            },
        ],
    },
    "alumni_directory.sql": {
        "order": 2,
        "tables": [
            {
                "target": "alumni_profiles",
                "source": "profiles",
                "conflict": "ON CONFLICT (tenant_id, profile_id) DO UPDATE SET current_company=EXCLUDED.current_company, current_job_title=EXCLUDED.current_job_title, updated_at=now()",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "tenant_id": "s.tenant_id",
                    "profile_id": "s.id",
                    "graduation_year": "s.graduation_year::integer",
                    "degree": "COALESCE(s.degree, s.degree_code)::text",
                    "current_company": "s.current_company::text",
                    "current_job_title": "s.current_job_title::text",
                    "location": "COALESCE(s.location, s.current_location, s.location_city)::text",
                    "is_public": "COALESCE(s.show_in_directory, false)",
                },
                "unresolved": ["alumni_profiles is new; built from live profiles. The split between alumni_profiles, student_placement_profiles, and resume_profiles needs domain confirmation."],
            },
            {
                "target": "student_placement_profiles",
                "source": "student_placement_profiles",
                "conflict": "ON CONFLICT (tenant_id, user_id) DO UPDATE SET cgpa=EXCLUDED.cgpa, is_active=EXCLUDED.is_active, updated_at=now()",
                "overrides": {
                    "id": "s.id",
                    "user_id": "s.profile_id",
                    "tenant_id": "(SELECT p.tenant_id FROM profiles p WHERE p.id = s.profile_id LIMIT 1)",
                    "is_active": "COALESCE(s.placement_profile_complete, true)",
                    "cgpa": "s.cgpa",
                },
                "unresolved": ["student_placement_profiles.tenant_id derived from profiles.tenant_id. branch/course/graduation_year/resume_url not in source and left NULL."],
            },
            {
                "target": "resume_profiles",
                "source": "user_resumes",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "user_id": "s.user_id",
                    "resume_id": "s.id",
                    "profile_summary": "s.parsed_text",
                    "skills": "'[]'::jsonb",
                    "experience": "'[]'::jsonb",
                    "education": "'[]'::jsonb",
                    "created_at": "s.uploaded_at",
                    "updated_at": "s.uploaded_at",
                    "visibility": "'tenant'::text",
                },
                "unresolved": ["resume_profiles is a parsed-content table, but source user_resumes is a file table. profile_summary = parsed_text is a heuristic; skills/experience/education are defaulted to empty arrays. created_at/updated_at use uploaded_at."],
            },
            {
                "target": "profile_achievements",
                "source": "profile_achievements",
                "conflict": "ON CONFLICT (id) DO UPDATE SET title=EXCLUDED.title, date_achieved=EXCLUDED.date_achieved, updated_at=now()",
                "overrides": {
                    "profile_id": "s.profile_id",
                    "title": "COALESCE(s.title, s.category::text, 'Achievement')::text",
                    "issuer": "s.organization",
                    "date_achieved": "CASE WHEN s.year IS NOT NULL THEN make_date(s.year, 1, 1) END",
                    "description": "COALESCE(s.description, s.category::text)::text",
                    "url": "s.url",
                    "visibility": "'tenant'::text",
                },
                "unresolved": ["profile_achievements.date_achieved maps year -> Jan 1 of that year; date precision is lost. category enum cast to text may need label mapping."],
            },
        ],
    },
    "community_events_jobs.sql": {
        "order": 3,
        "tables": [
            {
                "target": "groups",
                "source": "networking_groups",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, visibility=EXCLUDED.visibility, updated_at=now()",
                "overrides": {
                    "tenant_id": "s.tenant_id",
                    "visibility": "COALESCE(s.visibility, 'tenant')::text",
                    "created_by": "s.created_by",
                },
            },
            {
                "target": "group_members",
                "source": "networking_group_members",
                "conflict": "ON CONFLICT (id) DO UPDATE SET role=EXCLUDED.role, updated_at=now()",
                "overrides": {
                    "group_id": "s.networking_group_id",
                    "joined_at": "COALESCE(s.created_at, now())",
                    "role": "COALESCE(s.role, 'member')::text",
                    "updated_at": "COALESCE(s.updated_at, s.created_at, now())",
                },
            },
            {
                "target": "group_posts",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["No live source directly maps to V2 group_posts. Candidates: group_polls, group_resources, group_documents, group_comments. Domain owner must decide content merge rules."],
            },
            {
                "target": "events",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["No live events table found. activity_events is an audit log, not events. If events were stored elsewhere (e.g. groups, networking_groups metadata), provide source."],
            },
            {
                "target": "event_attendees",
                "source": "event_attendees",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, attended_at=EXCLUDED.attended_at, updated_at=now()",
                "overrides": {
                    "tenant_id": "(SELECT e.tenant_id FROM events e WHERE e.id = s.event_id LIMIT 1)",
                    "attended_at": "s.attended_at",
                    "checked_in_by": "s.checked_in_by",
                },
                "unresolved": ["event_attendees depends on events table being populated first; currently events has no source."],
            },
            {
                "target": "event_rsvps",
                "source": "event_rsvps",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, updated_at=now()",
                "overrides": {
                    "tenant_id": "(SELECT e.tenant_id FROM events e WHERE e.id = s.event_id LIMIT 1)",
                },
                "unresolved": ["event_rsvps depends on events table being populated first; currently events has no source."],
            },
            {
                "target": "companies",
                "source": "companies",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, status=EXCLUDED.status, updated_at=now()",
                "overrides": {
                    "tenant_id": "s.tenant_id",
                    "status": "CASE WHEN s.is_deleted THEN 'archived'::text WHEN s.verification_status = 'verified' THEN 'verified'::text ELSE 'pending'::text END",
                    "is_featured": "false",
                    "description": "COALESCE(s.description, s.notes)::text",
                    "website": "s.website",
                    "logo_url": "s.logo_url",
                    "created_by": "s.created_by",
                },
                "unresolved": ["companies.status mapping from verification_status/is_deleted is a heuristic."],
            },
            {
                "target": "jobs",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["No live jobs table. Job data may be inside placement_drives, job_portal_config, or job_bookmarks. Domain owner must identify source."],
            },
            {
                "target": "job_applications",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["No live job_applications table. May be nested in job_offer_responses or other tables."],
            },
            {
                "target": "placement_drives",
                "source": "placement_drives",
                "conflict": "ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, status=EXCLUDED.status, updated_at=now()",
                "overrides": {
                    "name": "s.title::text",
                    "starts_at": "s.open_at",
                    "ends_at": "s.close_at",
                    "status": "COALESCE(s.status, 'draft')::text",
                    "created_by": "s.created_by",
                },
                "unresolved": ["placement_drives mapping uses title->name and open_at/close_at->starts_at/ends_at. company_id and academic_year/season are dropped; consider metadata or V2 extension."],
            },
        ],
    },
    "messaging_notifications_imports.sql": {
        "order": 4,
        "tables": [
            {
                "target": "conversations",
                "source": "dm_threads",
                "conflict": "ON CONFLICT (id) DO UPDATE SET updated_at=now()",
                "overrides": {
                    "created_by": "s.user_a",
                    "title": "COALESCE(s.context_type, 'direct')::text",
                    "description": "s.last_message_excerpt::text",
                    "type": "'direct'::text",
                    "is_public": "false",
                    "tenant_id": "s.tenant_id",
                },
                "unresolved": ["conversations source candidate is dm_threads. created_by=user_a is a guess; live conversations table has participant_1/participant_2 and mentorship_relationship_id. Decide authoritative source."],
            },
            {
                "target": "conversation_participants",
                "source": "dm_participants",
                "conflict": "ON CONFLICT (conversation_id, user_id) DO UPDATE SET last_read_at=EXCLUDED.last_read_at, is_muted=EXCLUDED.is_muted, updated_at=now()",
                "overrides": {
                    "id": "gen_random_uuid()",
                    "conversation_id": "s.thread_id",
                    "last_read_at": "s.joined_at",
                    "is_muted": "false",
                    "created_at": "s.joined_at",
                    "updated_at": "s.joined_at",
                },
                "unresolved": ["conversation_participants mapped from dm_participants. is_muted defaults to false. live conversation_participants has conversation_id; choose authoritative source."],
            },
            {
                "target": "messages",
                "source": "dm_messages",
                "conflict": "ON CONFLICT (id) DO UPDATE SET content=EXCLUDED.content, sent_at=EXCLUDED.sent_at, updated_at=now()",
                "from_alias": ["dm_messages m", "dm_threads t"],
                "where": "m.thread_id = t.id",
                "overrides": {
                    "id": "m.id",
                    "conversation_id": "m.thread_id",
                    "sender_id": "m.sender_id",
                    "content": "m.body::text",
                    "sent_at": "m.created_at",
                    "created_at": "m.created_at",
                },
                "unresolved": ["messages mapped from dm_messages joined to dm_threads. live messages table has conversation_id/content/created_at; choose authoritative source."],
            },
            {
                "target": "notifications",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["No live notifications table. notification_events is an event log (actor_profile_id/entity_table) and does not map to V2 user notifications (user_id/title/body). Domain owner must identify source."],
            },
            {
                "target": "notification_preferences",
                "source": "notification_preferences",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "channel": "'email'::notification_channel_enum",
                    "is_enabled": "s.email_enabled",
                    "notification_type": "s.notification_type::text",
                    "tenant_id": "s.tenant_id",
                    "user_id": "s.user_id",
                    "quiet_hours_start": "s.quiet_hours_start",
                    "quiet_hours_end": "s.quiet_hours_end",
                },
                "unresolved": ["notification_preferences needs a pivot: one row per channel (email/push/in_app/telegram/digest). Stub only maps email; remaining channels require additional INSERTs or JSON normalization."],
            },
            {
                "target": "import_batches",
                "source": "import_batches",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, metadata=EXCLUDED.metadata, updated_at=now()",
                "overrides": {
                    "module_key": "COALESCE(s.summary->>'module_key', 'unknown')::text",
                    "source": "COALESCE(s.summary->>'source', s.csv_import_history_id::text)::text",
                    "original_filename": "COALESCE(s.summary->>'filename', 'unknown')::text",
                    "file_url": "s.summary->>'file_url'::text",
                    "row_count": "COALESCE((s.summary->>'row_count')::integer, 0)",
                    "processed_count": "0",
                    "success_count": "0",
                    "error_count": "0",
                    "status": "s.status::import_status_enum",
                    "metadata": "s.summary",
                    "initiated_by": "s.created_by",
                    "started_at": "now()",
                    "completed_at": "CASE WHEN s.status IN ('completed','done') THEN COALESCE(s.updated_at, now()) END",
                },
                "unresolved": ["import_batches mapping is lossy: live summary jsonb keys are unknown. module_key/source/filename/file_url/row_count are guessed from summary JSON."],
            },
            {
                "target": "import_batch_rows",
                "source": "import_batch_rows",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, error_messages=EXCLUDED.error_messages, updated_at=now()",
                "overrides": {
                    "import_batch_id": "s.batch_id",
                    "row_number": "s.source_row_index",
                    "normalized_data": "jsonb_build_object('target_table', s.target_table, 'target_id', s.target_id)",
                    "status": "s.status::import_status_enum",
                    "error_messages": "CASE WHEN s.error_message IS NOT NULL THEN ARRAY[s.error_message] ELSE ARRAY[]::text[] END",
                    "created_at": "s.created_at",
                    "updated_at": "COALESCE(s.created_at, now())",
                },
                "unresolved": ["import_batch_rows.status needs cast to import_status_enum. normalized_data is synthetic from target_table/target_id."],
            },
            {
                "target": "csv_import_history",
                "source": "csv_import_history",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, row_count=EXCLUDED.row_count, updated_at=now()",
                "overrides": {
                    "file_name": "s.filename::text",
                    "row_count": "s.record_count",
                    "import_batch_id": "s.batch_id",
                    "status": "s.status::import_status_enum",
                },
                "unresolved": ["csv_import_history.file_size_bytes missing in source; default null."],
            },
        ],
    },
    "audit_support_merge.sql": {
        "order": 5,
        "tables": [
            {
                "target": "audit_events",
                "source": "admin_actions",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "scope_type": "COALESCE(s.scope_type, 'tenant')::audit_scope_type_enum",
                    "tenant_id": "s.tenant_id",
                    "actor_id": "s.admin_id",
                    "actor_platform_role": "'platform_admin'::platform_role_enum",
                    "action_code": "s.action_type::text",
                    "entity_type": "COALESCE(s.target_type, 'unknown')::text",
                    "entity_id": "s.target_id",
                    "metadata": "COALESCE(s.metadata, '{}'::jsonb)",
                    "before_data": "NULL",
                    "after_data": "NULL",
                    "created_at": "COALESCE(s.created_at, now())",
                },
                "unresolved": ["audit_events merge from admin_actions is lossy: actor_tenant_role unknown, before/after data missing."],
            },
            {
                "target": "audit_events",
                "source": "activity_events",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "scope_type": "COALESCE(s.scope_type, 'tenant')::audit_scope_type_enum",
                    "tenant_id": "s.tenant_id",
                    "actor_id": "s.actor_id",
                    "actor_tenant_role": "COALESCE(s.actor_role::tenant_role_enum, 'member'::tenant_role_enum)",
                    "action_code": "s.action_code::text",
                    "entity_type": "COALESCE(s.entity_type::text, 'unknown')::text",
                    "entity_id": "s.entity_id",
                    "before_data": "s.old_values",
                    "after_data": "s.new_values",
                    "metadata": "jsonb_build_object('action_label', s.action_label, 'entity_name', s.entity_name, 'route', s.route, 'source', s.source, 'impact', s.impact, 'idempotency_key', s.idempotency_key)",
                    "request_id": "s.idempotency_key::text",
                    "created_at": "s.created_at",
                },
                "unresolved": ["audit_events merge from activity_events casts user-defined enums to text; verify enum label compatibility."],
            },
            {
                "target": "audit_events",
                "source": "activity_log",
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "overrides": {
                    "scope_type": "'tenant'::audit_scope_type_enum",
                    "tenant_id": "s.tenant_id",
                    "actor_id": "s.user_id",
                    "action_code": "s.activity_type::text",
                    "entity_type": "'unknown'::text",
                    "entity_id": "s.user_id",
                    "metadata": "COALESCE(s.metadata, '{}'::jsonb)",
                    "before_data": "NULL",
                    "after_data": "NULL",
                    "created_at": "s.created_at",
                },
                "unresolved": ["activity_log has no entity FK; entity_id falls back to user_id and entity_type is 'unknown'."],
            },
            {
                "target": "support_tickets",
                "source": "support_tickets",
                "conflict": "ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, assignee_id=EXCLUDED.assignee_id, closed_at=EXCLUDED.closed_at, updated_at=now()",
                "overrides": {
                    "tenant_id": "s.tenant_id",
                    "requester_id": "s.user_id",
                    "assignee_id": "s.assigned_to",
                    "status": "COALESCE(s.status::support_ticket_status_enum, 'open'::support_ticket_status_enum)",
                    "priority": "COALESCE(s.severity::support_ticket_priority_enum, 'medium'::support_ticket_priority_enum)",
                    "subject": "s.subject::text",
                    "description": "s.description::text",
                    "category": "s.category::text",
                    "source": "s.source::text",
                    "resolved_at": "s.resolved_at",
                    "closed_at": "COALESCE(s.resolved_at, s.updated_at)",
                },
                "unresolved": ["support_tickets status/priority need cast to V2 enums; values must be verified. ticket_number, legacy_feedback_id, diagnostics, admin_notes, resolution_reason are dropped or could move to metadata."],
            },
            {
                "target": "support_ticket_messages",
                "source": "support_ticket_messages",
                "conflict": "ON CONFLICT (id) DO UPDATE SET body=EXCLUDED.body, updated_at=now()",
                "overrides": {
                    "support_ticket_id": "s.ticket_id",
                    "author_id": "s.sender_id",
                    "is_internal": "s.is_internal",
                    "body": "s.body::text",
                    "created_at": "s.created_at",
                    "updated_at": "COALESCE(s.created_at, now())",
                },
            },
            {
                "target": "support_access_sessions",
                "source": None,
                "conflict": "ON CONFLICT (id) DO NOTHING",
                "unresolved": ["support_access_sessions has no live source. Seed after migration with approved support sessions as needed."],
            },
        ],
    },
}


def build_stub(cur_live, cur_v2, table_spec, unresolved_list):
    target = table_spec["target"]
    source = table_spec.get("source")
    overrides = table_spec.get("overrides", {})
    unresolved = table_spec.get("unresolved", [])
    conflict = table_spec.get("conflict", "ON CONFLICT (id) DO NOTHING")
    where = table_spec.get("where")
    from_alias = table_spec.get("from_alias")

    # always surface unresolved notes
    unresolved_list.extend([f"{target}: {u}" for u in unresolved])

    if source is None:
        return None

    if not table_exists(cur_live, source):
        unresolved_list.append(f"{target}: source table '{source}' does not exist in live schema")
        return None

    if not table_exists(cur_v2, target):
        unresolved_list.append(f"{target}: target table '{target}' does not exist in V2 schema")
        return None

    t_cols = get_columns(cur_v2, target)
    s_cols = get_columns(cur_live, source)

    # build column mapping
    selected = []
    target_col_list = []
    notes = []
    for col, t_info in t_cols.items():
        if col in overrides:
            selected.append(overrides[col])
            target_col_list.append(col)
            continue
        if col == "tenant_id" and "tenant_id" in t_cols:
            expr, note = derive_tenant_id(target, t_cols, s_cols, source)
            if expr:
                selected.append(expr)
                target_col_list.append(col)
            if note:
                notes.append(note)
            continue
        if col == "id":
            if "id" in s_cols:
                if s_cols["id"]["type"].startswith("uuid") and t_cols["id"]["type"].startswith("uuid"):
                    selected.append("s.id")
                    target_col_list.append("id")
                else:
                    notes.append(f"{target}.id type mismatch: source {s_cols['id']['type']} -> target {t_cols['id']['type']}; synthetic UUID used")
                    selected.append("gen_random_uuid()")
                    target_col_list.append("id")
            else:
                notes.append(f"{target}.id has no source; using gen_random_uuid()")
                selected.append("gen_random_uuid()")
                target_col_list.append("id")
            continue
        # fallback column matching
        if col in s_cols:
            expr = cast_expression(col, s_cols[col]["type"], t_info["type"])
            selected.append(expr)
            target_col_list.append(col)
        elif t_info.get("default") is not None or t_info["nullable"] == "YES":
            # omit, let DB use default or null
            notes.append(f"{target}.{col} omitted; uses target default or NULL")
        else:
            # required column, no source, no default
            notes.append(f"{target}.{col} required but not in source; using TODO sentinel")
            selected.append("NULL /* TODO: provide value */ ")
            target_col_list.append(col)

    # if we omitted a column but it has a default, ensure we don't include it in target list
    # Actually we can't skip a column in INSERT target list; omitting it uses default.
    # So we only append to target_col_list when we have a selected expression.
    # We already only append when matched. Notes are for omitted columns.

    # Build FROM clause
    if from_alias:
        from_clause = ", ".join(from_alias)
        if where:
            from_clause += f" WHERE {where}"
    else:
        from_clause = f"{source} s"
        if where:
            from_clause += f" WHERE {where}"

    lines = []
    lines.append(f"-- Migration stub: {target}")
    lines.append(f"-- Source: {source} (live)  ->  Target: {target} (V2)")
    lines.append("--")
    lines.append("-- Notes:")
    for note in notes + unresolved:
        lines.append(f"--   {note}")
    lines.append("")

    if target_col_list and selected:
        lines.append(f"INSERT INTO public.{target} (")
        lines.append(",\n".join([f"  {c}" for c in target_col_list]))
        lines.append(")")
        lines.append("SELECT")
        lines.append(",\n".join([f"  {e}" for e in selected]))
        lines.append(f"FROM {from_clause}")
        lines.append(f"{conflict};")
    else:
        lines.append("-- No safe column mapping generated; requires manual SQL.")

    # validation
    lines.append("")
    lines.append("-- Validation: compare migrated row counts")
    lines.append(f"SELECT 'live.{source}' AS source, COUNT(*) AS source_rows FROM public.{source};")
    lines.append(f"SELECT 'v2.{target}' AS target, COUNT(*) AS target_rows FROM public.{target};")
    lines.append("")

    lines.append("-- RLS / load note:")
    lines.append("-- Run this migration as service_role or with RLS disabled on the target DB.")
    lines.append("-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.")
    lines.append("")

    return "\n".join(lines)


def main():
    os.makedirs(STUB_DIR, exist_ok=True)

    live_conn = connect(LIVE_DB)
    v2_conn = connect(V2_DB)
    cur_live = live_conn.cursor()
    cur_v2 = v2_conn.cursor()

    unresolved_list = []
    index = []

    for file_name, file_spec in sorted(SPEC.items(), key=lambda kv: kv[1]["order"]):
        stub_path = os.path.join(STUB_DIR, file_name)
        sections = []
        sections.append(f"-- {file_name}")
        sections.append(f"-- Generated: {datetime.now(timezone.utc).isoformat()}Z")
        sections.append(f"-- Source DB: {LIVE_DB}")
        sections.append(f"-- Target DB: {V2_DB}")
        sections.append("--")
        sections.append("-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.")
        sections.append("-- DO NOT run directly against production until reviewed, tested, and approved.")
        sections.append("")

        for table_spec in file_spec["tables"]:
            stub_body = build_stub(cur_live, cur_v2, table_spec, unresolved_list)
            if stub_body:
                sections.append(stub_body)

        with open(stub_path, "w", encoding="utf-8") as f:
            f.write("\n".join(sections))

        index.append({
            "file": file_name,
            "tables": [t["target"] for t in file_spec["tables"]],
            "unresolved_count": sum(1 for u in unresolved_list if u.startswith(tuple(t["target"] + ":" for t in file_spec["tables"]))),
        })

    live_conn.close()
    v2_conn.close()

    # MIGRATION_STUB_INDEX.md
    index_lines = ["# V2 Migration Stub Index", ""]
    index_lines.append(f"**Generated:** {datetime.now(timezone.utc).isoformat()}Z")
    index_lines.append(f"**Source:** `{LIVE_DB}`")
    index_lines.append(f"**Target:** `{V2_DB}`")
    index_lines.append("")
    index_lines.append("| Order | File | Tables Covered | Unresolved Items |")
    index_lines.append("|-------|------|----------------|------------------|")
    for i, entry in enumerate(index, 1):
        tables = ", ".join(f"`{t}`" for t in entry["tables"])
        index_lines.append(f"| {i} | `{entry['file']}` | {tables} | {entry['unresolved_count']} |")
    index_lines.append("")
    index_lines.append("## Load Order")
    index_lines.append("")
    index_lines.append("Run the stubs in the order listed above. Each stub is idempotent via `ON CONFLICT` clauses.")
    index_lines.append("")
    index_lines.append("## Safety Rules")
    index_lines.append("- Execute only in an isolated V2 rehearsal/clone environment.")
    index_lines.append("- Use `service_role` or disable RLS during load.")
    index_lines.append("- Re-enable RLS and run `db_health_check.sql` + `two_tenant_tests.sql` after data load.")
    index_lines.append("- Resolve every item in `UNRESOLVED_MAPPING_DECISIONS.md` before cutover.")
    index_lines.append("")

    with open(os.path.join(REPORT_DIR, "MIGRATION_STUB_INDEX.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(index_lines))

    # UNRESOLVED_MAPPING_DECISIONS.md
    unresolved_lines = ["# Unresolved Mapping Decisions", ""]
    unresolved_lines.append(f"**Generated:** {datetime.now(timezone.utc).isoformat()}Z")
    unresolved_lines.append("")
    unresolved_lines.append("The following tables/columns cannot be safely derived from the live schema snapshot. "
                            "Resolve each before generating final migration SQL.")
    unresolved_lines.append("")
    for u in unresolved_list:
        unresolved_lines.append(f"- {u}")
    unresolved_lines.append("")

    with open(os.path.join(REPORT_DIR, "UNRESOLVED_MAPPING_DECISIONS.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(unresolved_lines))

    print(f"Wrote {len(SPEC)} stub files to {STUB_DIR}")
    print(f"Wrote MIGRATION_STUB_INDEX.md and UNRESOLVED_MAPPING_DECISIONS.md to {REPORT_DIR}")
    print(f"Unresolved items: {len(unresolved_list)}")


if __name__ == "__main__":
    main()
